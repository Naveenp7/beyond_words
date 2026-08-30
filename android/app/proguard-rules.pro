# Proguard / R8 rules for Beyond Words

# Suppress missing class warnings for optional Google ML Kit language modules
-dontwarn com.google.mlkit.vision.text.**
-dontwarn com.google.mlkit.vision.common.**
-dontwarn com.google.android.gms.internal.mlkit_vision_text_common.**

# Suppress missing class warnings for Flutter optional Play Store deferred components
-dontwarn com.google.android.play.core.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.tasks.**

# Keep models and native library bindings
-keep class com.google.mlkit.** { *; }
-keep interface com.google.mlkit.** { *; }

# TensorFlow Lite
-keep class org.tensorflow.lite.** { *; }
-dontwarn org.tensorflow.lite.**

# SQLite3 / Drift native libraries
-keep class org.sqlite.** { *; }
-dontwarn org.sqlite.**

# Flutter and Flutter plugin bindings
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
