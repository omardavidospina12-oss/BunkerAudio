<div align="center"><img src="docs/img/logo.png" alt="Logo de BunkerAudio" width="160">

# BunkerAudio

Música, videos y radio del mundo en una sola app para Android.</div>

> **Versión modificada** (diciembre de 2026) de [DR Music Free](https://github.com/codigodan/dr-music-android) 1.0.4,
> de **Código Dan**. No es la app oficial ni está respaldada por su autor.

## Qué cambia frente a DR Music Free

- 🎬 Video de la canción en *Reproduciendo*, también a pantalla completa, sin cortar la música.
- 🌍 Globo de radios con la Tierra vista desde satélite (Blue Marble, NASA, dominio público).
- Nombre, logo e identificador propios (`com.bunkeraudio.app`): se instala junto a la original.
- Arreglos en carátulas, copias de seguridad, descargas, radio y temporizador.

El resto de funciones y la explicación del código están en el [README original](docs/README-DR-Music-Free.md)
(sus capturas y su logo son de la app original).

## Pasar tus datos desde DR Music Free

En DR Music: *Ajustes → Exportar copia de seguridad*. En BunkerAudio: *Ajustes → Importar copia de seguridad* y elige ese archivo.
Pasan me gusta, listas, historial y emisoras; los archivos descargados no van en la copia.

## Compilar

Flutter 3.50 o superior, Android SDK y JDK 17 o superior.

```bash
flutter pub get
flutter test
flutter build apk --release   # solo arm64-v8a
```

Para publicar, crea tu llave de firma y ponla en `android/key.properties` (nunca en git). Cuando tengas tu
repositorio, escríbelo en `lib/core/app_info.dart` para activar el aviso de versiones nuevas.
Los íconos salen de `tool/logo` con `python tool/make_icons.py`.

## Aviso legal y licencia

Proyecto personal y educativo, sin fines de lucro. Respeta los derechos de autor y los
[Términos de servicio de YouTube](https://www.youtube.com/t/terms).

© 2026 Código Dan (obra original). [GPL-3.0](LICENSE): si distribuyes esta app, debes incluir su código
fuente y mantener la misma licencia.
