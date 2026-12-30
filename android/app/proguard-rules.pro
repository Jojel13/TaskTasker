# TaskTasker R8 / ProGuard keep rules

# Flutter & JNI / Native plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Local CalendarBridgePlugin (UI + WorkManager headless isolate)
-keep class com.tasktasker.calendar_bridge.** { *; }
-keep class com.tasktasker.task_tasker.** { *; }

# flutter_local_notifications (Gson serialization & BroadcastReceivers)
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.gson.** { *; }
-keepattributes Signature, *Annotation*, EnclosingMethod, InnerClasses

# WorkManager & AndroidX background workers
-keep class dev.fluttercommunity.workmanager.** { *; }
-keep class androidx.work.** { *; }
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}

# Isar native JNI bindings
-keep class dev.isar.** { *; }

# Optional Flutter Play Store deferred components (não usados em APK standalone)
-dontwarn com.google.android.play.core.**
