# ProGuard rules for Flutter release build

# Keep Flutter app
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep local notifications (+ Gson generics used for scheduled notifications)
-keep class com.dexterous.** { *; }
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keepattributes Signature

# Home-screen widgets
-keep class com.ai4edutech.al_masbah_pro.** { *; }

# Keep Vibration
-keep class com.phan_tech.** { *; }

# Keep audio players
-keep class xyz.luan.audioplayers.** { *; }

# General Android rules
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses

# Prevent crashes on release
-dontwarn io.flutter.embedding.**
-dontwarn com.google.android.play.core.**
