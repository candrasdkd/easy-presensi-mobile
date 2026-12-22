# ML Kit menemukan komponennya lewat refleksi (ComponentDiscovery memanggil
# constructor tanpa argumen). Tanpa aturan ini R8 membuang constructor itu di
# build release dan deteksi wajah gagal (InputImageConverterError).
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_face.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_face_bundled.** { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }
-dontwarn com.google.mlkit.**

# Runtime TFLite (flutter_litert) dipanggil lewat JNI/FFI.
-keep class org.tensorflow.lite.** { *; }
-dontwarn org.tensorflow.lite.**
