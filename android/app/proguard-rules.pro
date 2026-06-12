# Flutter / plugins
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**

# Play Core (Flutter deferred components参照。未使用のため警告抑制)
-dontwarn com.google.android.play.core.**

# sqflite
-keep class com.tekartik.** { *; }

# flutter_local_notifications
-keep class com.dexterous.** { *; }
-dontwarn com.dexterous.**
