# Release builds shrink Android code with R8. Some plugins are called from
# Dart through JNI, which R8 cannot see, so it strips their methods and the
# release app fails at run time (e.g. NoSuchMethodError in
# SharedPreferencesApiRegistrar.getAll, which logged users out on restart).
# Keep those plugins whole.

# shared_preferences (Android side uses JNI / jnigen)
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# flutter_secure_storage (saved login and tokens)
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# package:jni runtime used by JNI-based plugins
-keep class com.github.dart_lang.jni.** { *; }
-keep class dev.flutter.jni.** { *; }
