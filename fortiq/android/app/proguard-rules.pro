# Keep Flutter embedding, JNI, and plugin classes referenced via reflection.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Dart/JNI bridges used by plugins (e.g., package_info_plus, sqflite, path_provider).
-keep class com.github.dart_lang.jni.** { *; }
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# Suppress harmless warnings from optional desktop/play-core classes pulled by Flutter.
-dontwarn com.google.android.play.core.**
-dontwarn java.lang.invoke.**
