# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# javax.imageio is Java desktop only — referenced by jai-imageio but not used at runtime on Android
-dontwarn javax.imageio.**
-dontwarn com.github.jaiimageio.**
-dontwarn java.awt.**
-dontwarn javax.swing.**

# Gson / model classes
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.** { *; }

# Keep crash-relevant info
-keepattributes SourceFile,LineNumberTable

# Suppress missing rules warnings from third-party libs
-ignorewarnings
