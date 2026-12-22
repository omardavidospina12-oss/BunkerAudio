#!/usr/bin/env bash
# Instala la release de prueba en el emulador (instalación nueva), la abre y espera el resultado
# de lib/dev/autotest_release.dart (DIAG=release, RELEASE_CI=true). Falla si alguna comprobación
# falla: sobre todo, si yt-dlp o la búsqueda de YouTube no funcionan en la release.
set -u
APK=build/app/outputs/flutter-apk/app-release.apk

# El emulador puede decir que arrancó antes de que Android esté listo para abrir apps.
adb wait-for-device
for _ in $(seq 1 90); do
  [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ] && break
  sleep 2
done
adb shell input keyevent 82 >/dev/null 2>&1 || true # desbloquear la pantalla
sleep 5

adb install "$APK"
adb logcat -c
adb logcat -v brief | grep --line-buffered -E 'DRREL|DRYTDLP|AndroidRuntime|DEBUG|libc|flutter' > prueba.log &

open_app() { adb shell am start -W -n com.bunkeraudio.app/com.drmusic.free.MainActivity; }
open_app
started=no
for i in $(seq 1 220); do
  grep -q 'DRREL FIN' prueba.log && break
  grep -q 'DRREL INICIO' prueba.log && started=yes
  # Si en 2 minutos la prueba no empezó, se vuelve a abrir la app una vez.
  if [ "$i" = 40 ] && [ "$started" = no ]; then
    echo "La prueba no empezó en 2 minutos: se vuelve a abrir la app."
    adb shell am force-stop com.bunkeraudio.app
    open_app
  fi
  sleep 3
done

grep -E 'DRREL' prueba.log | sed 's/^.*DRREL //'
# Cada comprobación que falló, como anotación (se ve en el resumen sin abrir el registro).
grep -E 'DRREL (FALLA|EXCEPCION)' prueba.log | sed 's/^.*DRREL //' | while IFS= read -r l; do
  echo "::error::$l"
done
# Bloqueo anti-bot de YouTube a la IP de GitHub: aviso, no falla (lo decide la prueba en la app).
grep -E 'DRREL AVISO' prueba.log | sed 's/^.*DRREL AVISO //' | while IFS= read -r l; do
  echo "::warning::$l"
done
if ! grep -q 'DRREL FIN' prueba.log; then
  echo "--- registro (últimas 60 líneas) ---"; tail -60 prueba.log
  echo "::error::La prueba no terminó. Últimas líneas: $(grep -vE 'Monkey|lock profiling|VM exiting' prueba.log | tail -4 | tr '\n' ' ' | cut -c1-600)"
fi
if ! grep -q 'DRREL FIN fallas=0' prueba.log; then
  echo "::error::La release no pasó la prueba de YouTube (yt-dlp, búsqueda o actualización). Ver el registro arriba."
  exit 1
fi
echo "La release pasó la prueba de YouTube."
