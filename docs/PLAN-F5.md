# Plan de publicación (F5) y siguiente versión

Notas internas del proyecto (antes estaban en el README).

## Plan de la F5 (publicación)

En este orden:

1. **Repositorio público en GitHub** en la organización
   [codigodan](https://github.com/codigodan) (`codigodan/dr-music-android`), con el código,
   el README y la licencia GPL-3.0. Autor de los commits: "Código Dan"
   <codigodan@users.noreply.github.com>. La app ya apunta ahí para buscar actualizaciones.
2. **GitHub Actions** que compila y firma el APK de release. El certificado de la llave de firma
   lleva solo "Código Dan" (CN=Código Dan, sin datos personales); la llave y sus contraseñas van
   en los secretos del repositorio, nunca en el código.
3. **Primer Release** con el APK `DR-Music-Free.apk` y sus novedades. La app ya revisa
   GitHub Releases una vez al día y avisa "Hay una nueva versión".
4. **Página web en Cloudflare Pages** (gratis, dominio `.pages.dev`, sin anuncios): colores de la
   app, capturas, video o GIF del karaoke, lista de funciones, botón grande "Descargar APK" a la
   última versión, guía para instalar un APK en Android y en Xiaomi/HyperOS, aviso legal, enlaces
   al código y a facebook.com/codigodan, y la firma "Hecho con ❤️ por Código Dan".
5. **Publicación en Código Dan.**

Donaciones voluntarias y discretas: botón "Invítame un café ☕" en la página y en
Ajustes → Acerca de, con Ko-fi y una llave Bre-B tipo alias. La app es y seguirá siendo gratis.

## Para la 1.1

Las funciones de la versión 1.0 están cerradas. Las ideas nuevas se anotan aquí y llegan
después del primer lanzamiento:

- (Por ahora vacía.)

