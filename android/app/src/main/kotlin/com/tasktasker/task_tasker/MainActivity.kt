package com.tasktasker.task_tasker

import android.app.KeyguardManager
import android.content.Context
import android.os.Build
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val lockscreenChannel = "com.tasktasker.task_tasker/lockscreen"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, lockscreenChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setAlarmLockscreenMode" -> {
                        val enable = call.argument<Boolean>("enable") ?: false
                        applyLockscreenMode(enable)
                        result.success(true)
                    }
                    "requestDismissKeyguard" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
                            km?.requestDismissKeyguard(this, null)
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun applyLockscreenMode(enable: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(enable)
            setTurnScreenOn(enable)
        } else {
            @Suppress("DEPRECATION")
            val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (enable) {
                window.addFlags(flags)
            } else {
                window.clearFlags(flags)
            }
        }
    }
}
