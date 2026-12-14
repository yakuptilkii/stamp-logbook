# Google ML Kit - Text Recognition
# Uygulama sadece gömülü Latin modelini kullanır. Diğer alfabe modülleri
# (Çince, Devanagari, Japonca, Korece) eklentide compileOnly tanımlıdır;
# R8 bunlar için "Missing class" hatası vermesin.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit sınıfları yansıma ile yüklenir; küçültmede silinmesin.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
-keep class com.google_mlkit_commons.** { *; }

# Flutter Local Notifications (Gson seri hale getirme için)
-keep class com.dexterous.** { *; }
-dontwarn com.google.errorprone.annotations.**

# Firebase AI Logic, Remote Config, App Check & Ağ / SSL sınıfları
-keep class com.google.firebase.** { *; }
-keep class io.flutter.plugins.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn okhttp3.**
-dontwarn okio.**


