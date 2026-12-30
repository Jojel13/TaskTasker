package com.tasktasker.calendar_bridge

import android.Manifest
import android.accounts.Account
import android.app.Activity
import android.content.ContentResolver
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.CalendarContract
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Ponte local estritamente somente-leitura (`READ_CALENDAR`) com o `CalendarContract` do Android.
 *
 * Registrada via `FlutterPlugin` no `GeneratedPluginRegistrant` para funcionar tanto na UI
 * (`MainActivity`) quanto em isolates headless de background (`WorkManager`).
 */
class CalendarBridgePlugin :
    FlutterPlugin,
    MethodCallHandler,
    ActivityAware,
    PluginRegistry.RequestPermissionsResultListener {

    companion object {
        private const val CHANNEL_NAME = "com.tasktasker.task_tasker/calendar_bridge"
        private const val REQ_READ_CALENDAR = 44120
    }

    private lateinit var channel: MethodChannel
    private var appContext: Context? = null
    private var activity: Activity? = null
    private var activityBinding: ActivityPluginBinding? = null
    private var pendingPermissionResult: Result? = null
    private var ioExecutor: ExecutorService? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        ioExecutor = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, CHANNEL_NAME)
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        pendingPermissionResult?.success(false)
        pendingPermissionResult = null
        ioExecutor?.shutdownNow()
        ioExecutor = null
        appContext = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        detachActivity(resolvePending = false)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        onAttachedToActivity(binding)
    }

    override fun onDetachedFromActivity() {
        detachActivity(resolvePending = true)
    }

    private fun detachActivity(resolvePending: Boolean) {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        activity = null
        if (resolvePending) {
            pendingPermissionResult?.success(false)
            pendingPermissionResult = null
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ): Boolean {
        if (requestCode != REQ_READ_CALENDAR) return false
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        pendingPermissionResult?.success(granted)
        pendingPermissionResult = null
        return true
    }

    private fun hasReadCalendarPermission(ctx: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            ctx.checkSelfPermission(Manifest.permission.READ_CALENDAR) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        val ctx = appContext
        if (ctx == null) {
            result.error("NO_CONTEXT", "ApplicationContext indisponível.", null)
            return
        }

        when (call.method) {
            "checkPermission" -> {
                result.success(hasReadCalendarPermission(ctx))
            }

            "requestPermission" -> {
                if (hasReadCalendarPermission(ctx)) {
                    result.success(true)
                    return
                }
                val act = activity
                if (act == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                    result.success(hasReadCalendarPermission(ctx))
                    return
                }
                if (pendingPermissionResult != null) {
                    result.error("ALREADY_REQUESTING", "Solicitação de permissão já em andamento.", null)
                    return
                }
                pendingPermissionResult = result
                act.requestPermissions(arrayOf(Manifest.permission.READ_CALENDAR), REQ_READ_CALENDAR)
            }

            "listCalendars" -> {
                if (!hasReadCalendarPermission(ctx)) {
                    result.error("PERMISSION_DENIED", "Permissão READ_CALENDAR não concedida.", null)
                    return
                }
                val exec = ioExecutor
                if (exec == null || exec.isShutdown) {
                    result.error("ENGINE_DETACHED", "Executor indisponível.", null)
                    return
                }
                exec.execute {
                    try {
                        val calendars = queryCalendars(ctx)
                        mainHandler.post { result.success(calendars) }
                    } catch (t: Throwable) {
                        mainHandler.post { result.error("QUERY_CALENDARS_ERROR", t.message, null) }
                    }
                }
            }

            "queryEvents" -> {
                if (!hasReadCalendarPermission(ctx)) {
                    result.error("PERMISSION_DENIED", "Permissão READ_CALENDAR não concedida.", null)
                    return
                }
                val calendarId = call.argument<String>("calendarId")?.trim()
                if (calendarId.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "calendarId é obrigatório.", null)
                    return
                }
                val windowStartMs = (call.argument<Number>("windowStartMs"))?.toLong()
                val windowEndMs = (call.argument<Number>("windowEndMs"))?.toLong()
                val includeCancelled = call.argument<Boolean>("includeCancelled") ?: false
                val exec = ioExecutor
                if (exec == null || exec.isShutdown) {
                    result.error("ENGINE_DETACHED", "Executor indisponível.", null)
                    return
                }
                exec.execute {
                    try {
                        val events = queryEventsForCalendar(
                            ctx = ctx,
                            calendarId = calendarId,
                            windowStartMs = windowStartMs,
                            windowEndMs = windowEndMs,
                            includeCancelled = includeCancelled
                        )
                        mainHandler.post { result.success(events) }
                    } catch (t: Throwable) {
                        mainHandler.post { result.error("QUERY_EVENTS_ERROR", t.message, null) }
                    }
                }
            }

            "requestAccountSync" -> {
                val accountName = call.argument<String>("accountName")?.trim()
                val accountType = call.argument<String>("accountType")?.trim().takeUnless { it.isNullOrEmpty() }
                    ?: "com.google"
                if (accountName.isNullOrEmpty()) {
                    result.success(false)
                    return
                }
                val exec = ioExecutor
                if (exec == null || exec.isShutdown) {
                    result.success(false)
                    return
                }
                exec.execute {
                    val ok = try {
                        val account = Account(accountName, accountType)
                        val extras = Bundle().apply {
                            putBoolean(ContentResolver.SYNC_EXTRAS_MANUAL, true)
                            putBoolean(ContentResolver.SYNC_EXTRAS_EXPEDITED, true)
                        }
                        ContentResolver.requestSync(account, CalendarContract.AUTHORITY, extras)
                        true
                    } catch (_: Throwable) {
                        false
                    }
                    mainHandler.post { result.success(ok) }
                }
            }

            else -> result.notImplemented()
        }
    }

    private fun queryCalendars(ctx: Context): List<Map<String, Any?>> {
        val projection = arrayOf(
            CalendarContract.Calendars._ID,
            CalendarContract.Calendars.CALENDAR_DISPLAY_NAME,
            CalendarContract.Calendars.NAME,
            CalendarContract.Calendars.ACCOUNT_NAME,
            CalendarContract.Calendars.ACCOUNT_TYPE,
            CalendarContract.Calendars.OWNER_ACCOUNT,
            CalendarContract.Calendars.IS_PRIMARY,
            CalendarContract.Calendars.SYNC_EVENTS,
            CalendarContract.Calendars.VISIBLE,
            CalendarContract.Calendars.CALENDAR_COLOR,
            CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL,
            CalendarContract.Calendars.DELETED
        )

        val selection = "${CalendarContract.Calendars.DELETED} = 0"
        val out = mutableListOf<Map<String, Any?>>()

        ctx.contentResolver.query(
            CalendarContract.Calendars.CONTENT_URI,
            projection,
            selection,
            null,
            "${CalendarContract.Calendars.CALENDAR_DISPLAY_NAME} ASC"
        )?.use { cursor ->
            val idxId = cursor.getColumnIndex(CalendarContract.Calendars._ID)
            val idxDisplay = cursor.getColumnIndex(CalendarContract.Calendars.CALENDAR_DISPLAY_NAME)
            val idxName = cursor.getColumnIndex(CalendarContract.Calendars.NAME)
            val idxAccName = cursor.getColumnIndex(CalendarContract.Calendars.ACCOUNT_NAME)
            val idxAccType = cursor.getColumnIndex(CalendarContract.Calendars.ACCOUNT_TYPE)
            val idxOwner = cursor.getColumnIndex(CalendarContract.Calendars.OWNER_ACCOUNT)
            val idxPrimary = cursor.getColumnIndex(CalendarContract.Calendars.IS_PRIMARY)
            val idxSync = cursor.getColumnIndex(CalendarContract.Calendars.SYNC_EVENTS)
            val idxVisible = cursor.getColumnIndex(CalendarContract.Calendars.VISIBLE)
            val idxColor = cursor.getColumnIndex(CalendarContract.Calendars.CALENDAR_COLOR)
            val idxAccess = cursor.getColumnIndex(CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL)

            while (cursor.moveToNext()) {
                val id = if (idxId >= 0) cursor.getLong(idxId).toString() else continue
                val displayName = if (idxDisplay >= 0 && !cursor.isNull(idxDisplay)) cursor.getString(idxDisplay) else ""
                val internalName = if (idxName >= 0 && !cursor.isNull(idxName)) cursor.getString(idxName) else ""
                val accountName = if (idxAccName >= 0 && !cursor.isNull(idxAccName)) cursor.getString(idxAccName) else ""
                val accountType = if (idxAccType >= 0 && !cursor.isNull(idxAccType)) cursor.getString(idxAccType) else ""
                val ownerAccount = if (idxOwner >= 0 && !cursor.isNull(idxOwner)) cursor.getString(idxOwner) else ""
                val primaryCol = if (idxPrimary >= 0 && !cursor.isNull(idxPrimary)) cursor.getInt(idxPrimary) == 1 else false
                val isPrimary = primaryCol ||
                    (accountName.isNotEmpty() && accountName.equals(ownerAccount, ignoreCase = true))
                val syncEvents = if (idxSync >= 0 && !cursor.isNull(idxSync)) cursor.getInt(idxSync) == 1 else true
                val visible = if (idxVisible >= 0 && !cursor.isNull(idxVisible)) cursor.getInt(idxVisible) == 1 else true
                val color = if (idxColor >= 0 && !cursor.isNull(idxColor)) cursor.getInt(idxColor) else null
                val accessLevel = if (idxAccess >= 0 && !cursor.isNull(idxAccess)) cursor.getInt(idxAccess) else 0

                out.add(
                    mapOf(
                        "id" to id,
                        "displayName" to displayName,
                        "internalName" to internalName,
                        "accountName" to accountName,
                        "accountType" to accountType,
                        "ownerAccount" to ownerAccount,
                        "isPrimary" to isPrimary,
                        "syncEnabled" to syncEvents,
                        "visible" to visible,
                        "calendarColor" to color,
                        "accessLevel" to accessLevel
                    )
                )
            }
        }
        return out
    }

    private fun queryEventsForCalendar(
        ctx: Context,
        calendarId: String,
        windowStartMs: Long?,
        windowEndMs: Long?,
        includeCancelled: Boolean
    ): List<Map<String, Any?>> {
        val projectionList = mutableListOf(
            CalendarContract.Events._ID,
            CalendarContract.Events.CALENDAR_ID,
            CalendarContract.Events._SYNC_ID,
            CalendarContract.Events.TITLE,
            CalendarContract.Events.DESCRIPTION,
            CalendarContract.Events.DTSTART,
            CalendarContract.Events.DTEND,
            CalendarContract.Events.DURATION,
            CalendarContract.Events.ALL_DAY,
            CalendarContract.Events.EVENT_TIMEZONE,
            CalendarContract.Events.RRULE,
            CalendarContract.Events.EVENT_COLOR_KEY,
            CalendarContract.Events.EVENT_COLOR,
            CalendarContract.Events.STATUS,
            CalendarContract.Events.DELETED,
            CalendarContract.Events.DIRTY,
            CalendarContract.Events.ORIGINAL_SYNC_ID
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            projectionList.add(CalendarContract.Events.UID_2445)
        }

        val whereParts = mutableListOf("${CalendarContract.Events.CALENDAR_ID} = ?")
        val args = mutableListOf(calendarId)

        if (!includeCancelled) {
            whereParts.add("${CalendarContract.Events.DELETED} = 0")
            whereParts.add(
                "(${CalendarContract.Events.STATUS} IS NULL OR ${CalendarContract.Events.STATUS} != ${CalendarContract.Events.STATUS_CANCELED})"
            )
        }

        if (windowStartMs != null) {
            // Séries recorrentes ativas permanecem elegíveis mesmo com DTSTART antigo,
            // mas séries já encerradas (LAST_DATE < windowStartMs) são descartadas.
            whereParts.add(
                "((${CalendarContract.Events.RRULE} IS NOT NULL AND ${CalendarContract.Events.RRULE} != '' " +
                    "AND (${CalendarContract.Events.LAST_DATE} IS NULL OR ${CalendarContract.Events.LAST_DATE} >= ?)) " +
                    "OR ${CalendarContract.Events.DTSTART} >= ?)"
            )
            args.add(windowStartMs.toString())
            args.add(windowStartMs.toString())
        }

        if (windowEndMs != null) {
            whereParts.add("${CalendarContract.Events.DTSTART} <= ?")
            args.add(windowEndMs.toString())
        }

        val out = mutableListOf<Map<String, Any?>>()

        ctx.contentResolver.query(
            CalendarContract.Events.CONTENT_URI,
            projectionList.toTypedArray(),
            whereParts.joinToString(" AND "),
            args.toTypedArray(),
            "${CalendarContract.Events.DTSTART} ASC"
        )?.use { cursor ->
            val idxId = cursor.getColumnIndex(CalendarContract.Events._ID)
            val idxCalId = cursor.getColumnIndex(CalendarContract.Events.CALENDAR_ID)
            val idxSyncId = cursor.getColumnIndex(CalendarContract.Events._SYNC_ID)
            val idxUid2445 = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                cursor.getColumnIndex(CalendarContract.Events.UID_2445)
            } else {
                -1
            }
            val idxTitle = cursor.getColumnIndex(CalendarContract.Events.TITLE)
            val idxDesc = cursor.getColumnIndex(CalendarContract.Events.DESCRIPTION)
            val idxStart = cursor.getColumnIndex(CalendarContract.Events.DTSTART)
            val idxEnd = cursor.getColumnIndex(CalendarContract.Events.DTEND)
            val idxDuration = cursor.getColumnIndex(CalendarContract.Events.DURATION)
            val idxAllDay = cursor.getColumnIndex(CalendarContract.Events.ALL_DAY)
            val idxTz = cursor.getColumnIndex(CalendarContract.Events.EVENT_TIMEZONE)
            val idxRrule = cursor.getColumnIndex(CalendarContract.Events.RRULE)
            val idxColorKey = cursor.getColumnIndex(CalendarContract.Events.EVENT_COLOR_KEY)
            val idxColor = cursor.getColumnIndex(CalendarContract.Events.EVENT_COLOR)
            val idxStatus = cursor.getColumnIndex(CalendarContract.Events.STATUS)
            val idxDeleted = cursor.getColumnIndex(CalendarContract.Events.DELETED)
            val idxDirty = cursor.getColumnIndex(CalendarContract.Events.DIRTY)
            val idxOrigSync = cursor.getColumnIndex(CalendarContract.Events.ORIGINAL_SYNC_ID)

            while (cursor.moveToNext()) {
                val localId = if (idxId >= 0) cursor.getLong(idxId).toString() else continue
                val rowCalId = if (idxCalId >= 0) cursor.getLong(idxCalId).toString() else calendarId
                val syncId = if (idxSyncId >= 0 && !cursor.isNull(idxSyncId)) cursor.getString(idxSyncId) else null
                val uid2445 = if (idxUid2445 >= 0 && !cursor.isNull(idxUid2445)) cursor.getString(idxUid2445) else null
                val title = if (idxTitle >= 0 && !cursor.isNull(idxTitle)) cursor.getString(idxTitle) else ""
                val description = if (idxDesc >= 0 && !cursor.isNull(idxDesc)) cursor.getString(idxDesc) else ""
                val dtStartMs = if (idxStart >= 0 && !cursor.isNull(idxStart)) cursor.getLong(idxStart) else null
                val dtEndMs = if (idxEnd >= 0 && !cursor.isNull(idxEnd)) cursor.getLong(idxEnd) else null
                val duration = if (idxDuration >= 0 && !cursor.isNull(idxDuration)) cursor.getString(idxDuration) else null
                val allDay = if (idxAllDay >= 0 && !cursor.isNull(idxAllDay)) cursor.getInt(idxAllDay) == 1 else false
                val tz = if (idxTz >= 0 && !cursor.isNull(idxTz)) cursor.getString(idxTz) else null
                val rrule = if (idxRrule >= 0 && !cursor.isNull(idxRrule)) cursor.getString(idxRrule) else null
                val colorKey = if (idxColorKey >= 0 && !cursor.isNull(idxColorKey)) cursor.getString(idxColorKey) else null
                val eventColor = if (idxColor >= 0 && !cursor.isNull(idxColor)) cursor.getInt(idxColor) else null
                val status = if (idxStatus >= 0 && !cursor.isNull(idxStatus)) cursor.getInt(idxStatus) else 0
                val deleted = if (idxDeleted >= 0 && !cursor.isNull(idxDeleted)) cursor.getInt(idxDeleted) == 1 else false
                val dirty = if (idxDirty >= 0 && !cursor.isNull(idxDirty)) cursor.getInt(idxDirty) else 0
                val origSyncId = if (idxOrigSync >= 0 && !cursor.isNull(idxOrigSync)) cursor.getString(idxOrigSync) else null

                out.add(
                    mapOf(
                        "localEventId" to localId,
                        "calendarId" to rowCalId,
                        "syncId" to syncId,
                        "uid2445" to uid2445,
                        "title" to title,
                        "description" to description,
                        "dtStartMs" to dtStartMs,
                        "dtEndMs" to dtEndMs,
                        "duration" to duration,
                        "allDay" to allDay,
                        "eventTimezone" to tz,
                        "rrule" to rrule,
                        "colorKey" to colorKey,
                        "eventColor" to eventColor,
                        "isCancelled" to (deleted || status == CalendarContract.Events.STATUS_CANCELED),
                        "dirty" to dirty,
                        "originalSyncId" to origSyncId
                    )
                )
            }
        }
        return out
    }
}
