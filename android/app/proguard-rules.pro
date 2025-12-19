# ==========================================
# CORE SETTINGS (PREVENTS CRASHES)
# ==========================================
# Forces R8 to continue even if it finds minor warnings
-ignorewarnings

# Keeps essential class attributes (Generic types, Annotations, Line numbers)
# preventing "Class not found" errors at runtime.
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses
-keepattributes Exceptions

# Prevent R8 from removing native entry points
-keepnames class * {
    native <methods>;
}

# ==========================================
# FLUTTER & ENGINE
# ==========================================
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# ==========================================
# PLUGINS & DEPENDENCIES
# ==========================================

# Flutter Background Service
-keep class id.flutter.flutter_background_service.** { *; }
-keep public class id.flutter.flutter_background_service.BackgroundService { *; }
-keep public class id.flutter.flutter_background_service.BootReceiver { *; }
-dontwarn id.flutter.flutter_background_service.**

# Notification Listener
-keep class notification.listener.service.** { *; }
-dontwarn notification.listener.service.**

# Local Notifications
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn com.dexterous.flutterlocalnotifications.**

# Telephony / SMS
-keep class com.shounakmulay.telephony.** { *; }
-dontwarn com.shounakmulay.telephony.**

# Shared Preferences
-keep class io.flutter.plugins.sharedpreferences.** { *; }
-keep class io.flutter.view.FlutterCallbackInformation { *; }
# TFLite (TensorFlow Lite)
# These are CRITICAL. TFLite often causes R8 failures without them.
-keep class com.tflite.flutter.** { *; }
-keep class org.tensorflow.lite.** { *; }
-dontwarn org.tensorflow.lite.**
-dontwarn com.tflite.flutter.**

# Google & Android Commons (Prevents generic dependency warnings)
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**
-keep class androidx.** { *; }
-dontwarn androidx.**