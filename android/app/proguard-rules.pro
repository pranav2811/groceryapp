# Razorpay checkout
-keepattributes *Annotation*, JavascriptInterface
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keep class com.razorpay.** { *; }
-dontwarn com.razorpay.**
-dontwarn proguard.annotation.**

# Optional dependency of the image cropper
-dontwarn okhttp3.**
-dontwarn okio.**
