# Reglas de R8 para la versión release.
#
# youtubedl-android descomprime Python, yt-dlp y FFmpeg la primera vez que se abre la app, con
# Apache Commons Compress. Esa librería crea por reflexión las clases de los campos extra del ZIP
# (ExtraFieldUtils → AsiExtraField, X5455_ExtendedTimestamp, …). Sin estas reglas R8 las vuelve
# abstractas y en una instalación nueva todo lo de YouTube falla con "class t4 is not a concrete
# class" (en la app salía solo "jv"). Pasó en la v1.0.0.
-keep class org.apache.commons.compress.** { *; }
-dontwarn org.apache.commons.compress.**

# youtubedl-android, su FFmpeg y su lector de JSON (Jackson usa reflexión para VideoInfo y formatos).
-keep class com.yausername.** { *; }
-dontwarn com.yausername.**
-keep class com.fasterxml.jackson.** { *; }
-dontwarn com.fasterxml.jackson.**
-keepattributes Signature,*Annotation*,InnerClasses,EnclosingMethod

# Lectura de etiquetas de audio y otras librerías que puedan cargar clases por nombre.
-dontwarn java.beans.**
-dontwarn javax.**
