# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Play Core (optional dependency for Flutter deferred components — not used in this app)
-dontwarn com.google.android.play.core.**

# Agora RTC
-keep class io.agora.** { *; }
-dontwarn io.agora.**

# Keep native method names
-keepclasseswithmembernames class * {
    native <methods>;
}
