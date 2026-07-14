# Xence Tracker release shrinking rules.

# flutter_local_notifications keeps scheduled notification payloads via Gson
# reflection — keep its models and the generic type metadata Gson relies on.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.reflect.TypeToken
-keep class * extends com.google.gson.reflect.TypeToken

# The Flutter engine references Play Core classes for deferred components,
# which this app does not use.
-dontwarn com.google.android.play.core.**
