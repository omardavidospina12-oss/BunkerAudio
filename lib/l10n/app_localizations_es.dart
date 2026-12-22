// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get aboutBreBKey => 'Llave Bre-B (Colombia)';

  @override
  String get aboutCode => 'Código en GitHub';

  @override
  String get aboutCodeSoon => 'Código en GitHub (próximamente)';

  @override
  String get aboutCopyKey => 'Copiar llave';

  @override
  String get aboutDonateBody =>
      'BunkerAudio es y seguirá siendo gratis, sin anuncios y sin funciones de pago. Si te gusta y quieres apoyar su desarrollo, puedes invitarme un café. Es totalmente voluntario.';

  @override
  String get aboutDonateButton => 'Invítame un café';

  @override
  String get aboutDonateTitle => 'Invítame un café ☕';

  @override
  String get aboutKeyCopied => 'Llave copiada';

  @override
  String get aboutKofi => 'Apoyar en Ko-fi';

  @override
  String get aboutLegal => 'Aviso legal';

  @override
  String get aboutLibraries => 'Licencias de las librerías';

  @override
  String get aboutLicense => 'Licencia';

  @override
  String aboutLicenseText(String author) {
    return '© 2026 $author. Software libre bajo la licencia GNU GPL-3.0: puedes usarlo, estudiarlo, modificarlo y compartirlo, siempre que las versiones que distribuyas sigan siendo GPL-3.0 e incluyan su código fuente.\n\nUsa yt-dlp (Unlicense) mediante youtubedl-android (GPL-3.0), con Python y QuickJS.';
  }

  @override
  String get aboutMadeBy =>
      'Basada en DR Music Free, de Código Dan · Versión modificada, gratuita y de código abierto';

  @override
  String get aboutTitle => 'Acerca de';

  @override
  String aboutVersion(String version) {
    return 'Versión $version · Android';
  }

  @override
  String get backupExportSubtitle =>
      'Guarda en un archivo tus me gusta, listas, historial, emisoras favoritas, letras corregidas y ajustes. No incluye los archivos de música.';

  @override
  String get backupExportTitle => 'Exportar copia de seguridad';

  @override
  String backupFileName(String date) {
    return 'bunkeraudio-copia-$date.json';
  }

  @override
  String get backupImport => 'Importar';

  @override
  String backupImportBody(String summary) {
    return 'Copia con $summary.\n\nReemplaza tus me gusta, listas, historial, emisoras favoritas y ajustes actuales. Tus canciones descargadas en este celular se conservan.';
  }

  @override
  String backupImportBodyDated(String date, String summary) {
    return 'Copia del $date con $summary.\n\nReemplaza tus me gusta, listas, historial, emisoras favoritas y ajustes actuales. Tus canciones descargadas en este celular se conservan.';
  }

  @override
  String backupImportFailed(String error) {
    return 'No se pudo importar: $error';
  }

  @override
  String get backupImportSubtitle =>
      'Recupera todo desde un archivo exportado (en este u otro celular).';

  @override
  String get backupImportTileTitle => 'Importar copia de seguridad';

  @override
  String get backupImportTitle => '¿Importar esta copia?';

  @override
  String backupImported(String summary) {
    return 'Copia importada: $summary';
  }

  @override
  String get backupNotBackup => 'El archivo no es una copia de BunkerAudio.';

  @override
  String backupSaveFailed(String error) {
    return 'No se pudo guardar la copia: $error';
  }

  @override
  String backupSaved(String summary) {
    return 'Copia guardada: $summary';
  }

  @override
  String backupSumLiked(int count) {
    return '$count me gusta';
  }

  @override
  String backupSumPlaylists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listas',
      one: '1 lista',
    );
    return '$_temp0';
  }

  @override
  String backupSumPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count escuchas en el historial',
      one: '1 escucha en el historial',
    );
    return '$_temp0';
  }

  @override
  String backupSumStations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emisoras favoritas',
      one: '1 emisora favorita',
    );
    return '$_temp0';
  }

  @override
  String get backupTooNew =>
      'La copia es de una versión más nueva de la app. Actualiza la app primero.';

  @override
  String get batteryAllow => 'Permitir';

  @override
  String get batteryAutostartDone => 'Ya lo activé';

  @override
  String get batteryAutostartText =>
      'Busca \"BunkerAudio\" en la lista y activa el interruptor. Android no deja comprobarlo, así que márcalo aquí cuando lo hayas hecho.';

  @override
  String get batteryAutostartTitle => 'Activar inicio automático';

  @override
  String get batteryDone => 'Listo';

  @override
  String get batteryIntro =>
      'Con estos pasos la música sigue sonando con la pantalla apagada.';

  @override
  String batteryIntroXiaomi(String manufacturer, String model) {
    return 'Tu $manufacturer ($model) con HyperOS cierra las apps en segundo plano para ahorrar batería. Con estos pasos la música sigue sonando con la pantalla apagada.';
  }

  @override
  String get batteryNotifText =>
      'Los controles de la música aparecen en la notificación y en la pantalla de bloqueo.';

  @override
  String get batteryNotifTitle => 'Permitir notificaciones';

  @override
  String get batteryOpenAutostart => 'Abrir inicio automático';

  @override
  String get batteryRemoveRestriction => 'Quitar restricción';

  @override
  String get batteryRestrictText =>
      'Toca \"Quitar restricción\" y acepta \"Permitir\".';

  @override
  String get batteryRestrictTextXiaomi =>
      'Toca \"Quitar restricción\" y acepta. Si no aparece el aviso, entra a \"Ajustes de batería\" y elige \"Sin restricciones\".';

  @override
  String get batteryRestrictTitle => 'Batería: Sin restricciones';

  @override
  String get batterySettings => 'Ajustes de batería';

  @override
  String get batteryTip =>
      'Consejo extra: en Recientes, mantén presionada la tarjeta de BunkerAudio y toca el candado. Así HyperOS no la cierra al limpiar la memoria.';

  @override
  String get batteryTitle => 'Música sin cortes';

  @override
  String get bgAurora => 'Aurora';

  @override
  String get bgBlack => 'Negro (ahorra batería)';

  @override
  String get bgBlue => 'Azul DR';

  @override
  String get bgCover => 'Colores de la carátula';

  @override
  String get bgNight => 'Noche violeta';

  @override
  String get bgPickerHint => 'Se aplica a toda la app.';

  @override
  String get bgSunset => 'Atardecer';

  @override
  String get collAddAllToList => 'Añadir todo a una lista';

  @override
  String get collAlbum => 'Álbum';

  @override
  String get collAlbums => 'Álbumes';

  @override
  String get collAlbumsEmpty =>
      'Se llenan con canciones oficiales de YouTube Music que tengas en Me gusta o descargadas.';

  @override
  String get collAllDownloaded => 'Todo descargado';

  @override
  String get collArtist => 'Artista';

  @override
  String get collArtists => 'Artistas';

  @override
  String get collArtistsEmpty =>
      'Aparecen al dar \"Me gusta\" o descargar canciones.';

  @override
  String get collAutoList => 'Lista automática';

  @override
  String collDownloadSongs(String songs) {
    return 'Descargar $songs';
  }

  @override
  String collDownloadingSnack(String songs) {
    return 'Descargando $songs. Mira el avance en Descargas.';
  }

  @override
  String collDurationHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String collDurationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get collEmptyTitle => 'Nada por aquí todavía';

  @override
  String get collGenre => 'Género';

  @override
  String get collGenreEmptyText =>
      'Abre el menú ⋮ de una canción y elige \"Género\".';

  @override
  String get collGenreEmptyTitle => 'Sin canciones en este género';

  @override
  String get collGenreRemove => 'Quitar de este género';

  @override
  String get collGenres => 'Géneros';

  @override
  String get collLiked => 'Tus me gusta';

  @override
  String get collLikedEmptyText =>
      'Toca el corazón en una canción, en \"Reproduciendo\" o en la notificación.';

  @override
  String get collLikedEmptyTitle => 'Aún no tienes favoritas';

  @override
  String get collLikedRemove => 'Quitar de Tus me gusta';

  @override
  String collMixKind(String subtitle) {
    return 'Mix · $subtitle';
  }

  @override
  String get collMoreOptions => 'Más opciones';

  @override
  String get collNewGenre => 'Nuevo género';

  @override
  String get collStartRadio => 'Iniciar radio';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonCreate => 'Crear';

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get commonOk => 'Aceptar';

  @override
  String get commonPlay => 'Reproducir';

  @override
  String get commonRename => 'Cambiar nombre';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get commonShuffle => 'Aleatorio';

  @override
  String commonSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'Sin canciones',
    );
    return '$_temp0';
  }

  @override
  String get commonUnknownArtist => 'Artista desconocido';

  @override
  String get coreNotificationChannel => 'Reproducción';

  @override
  String get coreNotificationChannelDescription =>
      'Controles de la música que está sonando';

  @override
  String get dlCancelAll => 'Cancelar todas';

  @override
  String get dlCancelText => '¿Cancelar todas las descargas pendientes?';

  @override
  String get dlCancelTitle => 'Cancelar descargas';

  @override
  String get dlClearFailed => 'Quitar las fallidas';

  @override
  String dlDoneMessage(String title) {
    return 'Descargada: $title';
  }

  @override
  String get dlDownloaded => 'Descargadas';

  @override
  String get dlEmptyText =>
      'Abre el menú ⋮ de una canción y toca \"Descargar\". Se guardan en M4A con carátula en la carpeta Música/BunkerAudio.';

  @override
  String get dlEmptyTitle => 'Aún no hay descargas';

  @override
  String get dlError => 'Error';

  @override
  String dlFailedMessage(String title, String error) {
    return 'No se pudo descargar \"$title\": $error';
  }

  @override
  String get dlFolder => 'Música/BunkerAudio';

  @override
  String dlNotification(int current, int total, String title) {
    return '$current de $total · $title';
  }

  @override
  String get dlOffline => 'Suenan sin internet';

  @override
  String get dlPreparing => 'Preparando (yt-dlp)…';

  @override
  String dlProgress(int percent) {
    return 'Descargando $percent %';
  }

  @override
  String dlQueueHeader(String songs) {
    return 'Descargando · $songs en cola';
  }

  @override
  String get dlQueued => 'En cola';

  @override
  String get dlRemove => 'Quitar';

  @override
  String get dlSaving => 'Guardando con carátula…';

  @override
  String get dlTitle => 'Descargas';

  @override
  String get dlWithErrors => 'Con errores';

  @override
  String get filtAllGenres => 'Todos los géneros';

  @override
  String get filtClear => 'Borrar filtro';

  @override
  String get filtGenreTitle => 'Género';

  @override
  String get filtHintHere => 'Filtrar en esta lista';

  @override
  String get filtHintLibrary => 'Filtrar en tu biblioteca';

  @override
  String get filtNoResultsText => 'Ninguna canción coincide con el filtro.';

  @override
  String get filtNoResultsTitle => 'Sin resultados';

  @override
  String get filtSortArtist => 'Artista';

  @override
  String get filtSortMostPlayed => 'Más escuchadas';

  @override
  String get filtSortName => 'Nombre';

  @override
  String get filtSortOriginal => 'Predeterminado';

  @override
  String get filtSortRecent => 'Recientes';

  @override
  String get filtSortTitle => 'Ordenar por';

  @override
  String get fmtGoodAfternoon => 'Buenas tardes';

  @override
  String get fmtGoodEvening => 'Buenas noches';

  @override
  String get fmtGoodMorning => 'Buenos días';

  @override
  String globeBannerCount(int stations, int places) {
    return 'Gira el mundo: $stations emisoras en $places lugares';
  }

  @override
  String get globeBannerEmpty =>
      'Gira el mundo y escucha emisoras en vivo de cualquier ciudad';

  @override
  String get globeGoToMyCountry => 'Ir a mi país';

  @override
  String globeHint(int stations, int places) {
    return 'Gira el globo y pon un punto en la mira, o tócalo para escucharlo. $stations emisoras en $places lugares.';
  }

  @override
  String get globeListen => 'Escuchar';

  @override
  String get globeLoadError =>
      'No se pudieron cargar las emisoras. Revisa tu conexión.';

  @override
  String get globeLoading => 'Cargando emisoras del mundo…';

  @override
  String get globeNoName => 'Sin nombre';

  @override
  String get globePreparing => 'Preparando el globo…';

  @override
  String get globeTitle => 'Globo de radios';

  @override
  String get globeZoomIn => 'Acercar';

  @override
  String get globeZoomOut => 'Alejar';

  @override
  String get histClear => 'Borrar historial';

  @override
  String get histClearText =>
      'Se borran todas las escuchas y los conteos. Los mixes empezarán de cero.';

  @override
  String histDate(int day, String month) {
    return '$day $month';
  }

  @override
  String histDateYear(int day, String month, int year) {
    return '$day $month $year';
  }

  @override
  String get histEmptyText => 'Aquí aparecen las canciones que escuchas.';

  @override
  String get histEmptyTitle => 'Historial vacío';

  @override
  String get histMonths => 'ene,feb,mar,abr,may,jun,jul,ago,sep,oct,nov,dic';

  @override
  String get histSkipped => 'saltada';

  @override
  String get histTitle => 'Historial';

  @override
  String get histToday => 'Hoy';

  @override
  String get histYesterday => 'Ayer';

  @override
  String get homeBatteryBody =>
      'Tu Xiaomi cierra apps en segundo plano. Ajústalo en 1 minuto.';

  @override
  String get homeBatteryTitle => 'Evita que la música se corte';

  @override
  String get homeExplore => 'Explorar';

  @override
  String get homeForYou => 'Para ti';

  @override
  String homeForYouBecause(String names) {
    return 'Porque escuchas $names';
  }

  @override
  String get homeForYouError =>
      'No se pudieron buscar recomendaciones. Revisa tu conexión.';

  @override
  String get homeForYouLoading => 'Buscando canciones para ti…';

  @override
  String get homeForYouTopPlayed => 'Según lo que más escuchas';

  @override
  String get homeGenreSpanishRock => 'Rock en español';

  @override
  String homeGreetingName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String homeListAnd(String first, String last) {
    return '$first y $last';
  }

  @override
  String homeMixesHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Escucha $count canciones más (al menos 30 s cada una), descárgalas o dales Me gusta para tu primer mix.',
      one: 'Escucha 1 canción más (al menos 30 s), descárgala o dale Me gusta para tu primer mix.',
    );
    return '$_temp0';
  }

  @override
  String get homeOtherRecommendations => 'Otras recomendaciones';

  @override
  String get homePlayAll => 'Reproducir todo';

  @override
  String get homeRecentSearches => 'Búsquedas recientes';

  @override
  String get homeRecentlyPlayed => 'Escuchadas hace poco';

  @override
  String get homeYourMixes => 'Tus mixes';

  @override
  String get karaokeExit => 'Salir del karaoke';

  @override
  String get karaokeMode => 'Modo karaoke';

  @override
  String get karaokeNothingPlaying => 'Nada sonando';

  @override
  String get languageSystem => 'Idioma del celular';

  @override
  String get languageTitle => 'Idioma';

  @override
  String get legalAccept => 'Entendido';

  @override
  String get legalPoint1 =>
      'BunkerAudio es un proyecto personal y educativo, sin fines de lucro. No tiene anuncios, no cobra nada y no recoge tus datos.';

  @override
  String get legalPoint2 =>
      'Respeta los derechos de autor de artistas y sellos. No descargues ni compartas contenido protegido sin permiso.';

  @override
  String get legalPoint3 =>
      'Respeta los Términos de servicio de YouTube. Eres responsable del uso que le des a la app.';

  @override
  String get legalPoint4 =>
      'Las letras provienen de LRCLIB y pertenecen a sus autores; solo se muestran para uso personal.';

  @override
  String get legalPoint5 =>
      'No está afiliado, patrocinado ni respaldado por YouTube ni Google.';

  @override
  String get legalTitle => 'Antes de empezar';

  @override
  String get libAllowAccess => 'Permitir acceso';

  @override
  String libDownloadingCount(int count) {
    return 'Descargando $count…';
  }

  @override
  String libListSubtitle(String songs) {
    return 'Lista · $songs';
  }

  @override
  String get libListsEmpty =>
      'Crea una lista con \"Nueva\" o desde el menú ⋮ de cualquier canción.';

  @override
  String get libNew => 'Nueva';

  @override
  String get libFolders => 'Carpetas';

  @override
  String get collFolder => 'Carpeta';

  @override
  String get libOnPhone => 'En tu celular';

  @override
  String get libOpenSettings => 'Abrir ajustes';

  @override
  String get libPermBlocked =>
      'Android bloqueó el permiso. Abre los ajustes de la app, entra a Permisos y activa \"Música y audio\".';

  @override
  String get libPermText =>
      'BunkerAudio necesita permiso para leer tus archivos de audio. Solo los lee para reproducirlos: no los sube a ningún lado ni los modifica.';

  @override
  String get libPermTitle => 'Escucha la música de tu celular';

  @override
  String get libPhoneEmptyText =>
      'Aquí aparecen tus MP3, M4A, FLAC… y las canciones que descargues con BunkerAudio.';

  @override
  String get libPhoneEmptyTitle => 'No hay música en el celular';

  @override
  String libPhoneReadError(String error) {
    return 'No se pudo leer la música: $error';
  }

  @override
  String libPhoneSummary(String local, String downloaded) {
    return '$local del celular · $downloaded descargadas con BunkerAudio';
  }

  @override
  String get libRescan => 'Volver a buscar música';

  @override
  String get libTitle => 'Tu biblioteca';

  @override
  String get libYourLists => 'Tus listas';

  @override
  String get lyricsAdjustSync => 'Ajustar sincronía';

  @override
  String get lyricsAdvanceButton => 'Adelantar 0,5 s';

  @override
  String lyricsAdvanced(String seconds) {
    return 'Letra adelantada $seconds s';
  }

  @override
  String get lyricsDecimalSeparator => ',';

  @override
  String get lyricsDelayButton => 'Atrasar 0,5 s';

  @override
  String lyricsDelayed(String seconds) {
    return 'Letra atrasada $seconds s';
  }

  @override
  String get lyricsDisabled =>
      'La búsqueda de letras está apagada. Puedes activarla en Ajustes.';

  @override
  String get lyricsFailed => 'No se pudo buscar la letra.';

  @override
  String get lyricsFetchAgain => 'Buscar la letra de nuevo';

  @override
  String get lyricsFieldArtist => 'Artista (opcional)';

  @override
  String get lyricsFieldTitle => 'Título';

  @override
  String get lyricsGoSettings => 'Ir a Ajustes';

  @override
  String get lyricsInstrumental =>
      'Es una canción instrumental: no tiene letra.';

  @override
  String get lyricsKindInstrumental => 'Instrumental';

  @override
  String get lyricsKindPlain => 'Solo texto';

  @override
  String get lyricsKindSynced => 'Sincronizada';

  @override
  String get lyricsManualError =>
      'No se pudo buscar en LRCLIB. Revisa tu conexión.';

  @override
  String get lyricsManualHelp =>
      'Corrige el título o el artista y elige la letra correcta. Se recordará para esta canción.';

  @override
  String get lyricsMinusTenth => '−0,1 s';

  @override
  String get lyricsNoResults =>
      'Sin resultados. Prueba con menos palabras o sin el artista.';

  @override
  String get lyricsNoSong => 'Pon una canción para ver su letra.';

  @override
  String get lyricsNone => 'No encontramos la letra de esta canción.';

  @override
  String get lyricsOffline =>
      'Sin conexión a internet. La letra se buscará cuando vuelva la conexión.';

  @override
  String get lyricsOriginal => 'Original';

  @override
  String get lyricsPlusTenth => '+0,1 s';

  @override
  String get lyricsSameDuration => 'misma duración';

  @override
  String get lyricsSaved => 'Letra guardada para esta canción';

  @override
  String get lyricsSearchAgain => 'Buscar de nuevo';

  @override
  String get lyricsSearchLrclib => 'Buscar en LRCLIB';

  @override
  String get lyricsSearchManual => 'Buscar letra';

  @override
  String get lyricsSearching => 'Buscando la letra…';

  @override
  String get lyricsSearchingShort => 'Buscando…';

  @override
  String get lyricsSource => 'Letra: LRCLIB';

  @override
  String get lyricsSyncHelp =>
      'Si la letra sale antes o después de lo que se canta, muévela. Se guarda para esta canción.';

  @override
  String get lyricsSyncOriginal => 'Sincronía original';

  @override
  String get lyricsTitle => 'Letra';

  @override
  String get lyricsUnavailable =>
      'El servicio de letras no responde ahora. Prueba otra vez en un rato.';

  @override
  String get lyricsUnsynced => 'Letra sin sincronizar';

  @override
  String get lyricsWrong => '¿Letra equivocada? Buscar a mano';

  @override
  String mixArtistSubtitle(String name) {
    return '$name y más';
  }

  @override
  String mixArtistTitle(String name) {
    return 'Mix de $name';
  }

  @override
  String mixDailySubtitle(String day, String month) {
    return 'Cambia cada día · $day/$month';
  }

  @override
  String get mixDailyTitle => 'Mix diario';

  @override
  String mixGenreSubtitle(String genre) {
    return 'Tu música de $genre';
  }

  @override
  String mixGenreTitle(String genre) {
    return 'Mix de $genre';
  }

  @override
  String get mixMonthSubtitle => 'Tus últimos 30 días';

  @override
  String get mixMonthTitle => 'Lo más escuchado del mes';

  @override
  String get mixTopSubtitle => 'Las que más has escuchado';

  @override
  String get mixTopTitle => 'Tus favoritas de siempre';

  @override
  String get playAddToPlaylist => 'Añadir a lista';

  @override
  String get playFavoriteStation => 'Emisora favorita';

  @override
  String get playLive => 'EN VIVO';

  @override
  String get playLiveRadio => 'RADIO EN VIVO';

  @override
  String get playShowSong => 'Canción';

  @override
  String get playShowVideo => 'Video';

  @override
  String get playVideoFullscreen => 'Pantalla completa';

  @override
  String get playVideoExit => 'Salir de pantalla completa';

  @override
  String get playVideoNone => 'Esta canción no tiene video';

  @override
  String get playVideoFailed => 'No se pudo cargar el video. Toca para reintentar.';

  @override
  String get playMore => 'Más';

  @override
  String get playNext => 'Siguiente';

  @override
  String get playNextStation => 'Emisora siguiente';

  @override
  String get playNowPlayingUpper => 'REPRODUCIENDO';

  @override
  String get playPause => 'Pausar';

  @override
  String get playPrevStation => 'Emisora anterior';

  @override
  String get playPrevious => 'Anterior';

  @override
  String get playRepeatAll => 'Repetir: todas';

  @override
  String get playRepeatOff => 'Repetir: no';

  @override
  String get playRepeatOne => 'Repetir: una';

  @override
  String get playShuffleOff => 'Aleatorio: no';

  @override
  String get playShuffleOn => 'Aleatorio: sí';

  @override
  String get playUnfavoriteStation => 'Quitar de emisoras favoritas';

  @override
  String get playerFavoriteStation => 'Emisora favorita';

  @override
  String playerInterrupted(String title) {
    return 'Se interrumpió \"$title\". Revisa tu conexión.';
  }

  @override
  String get playerLike => 'Me gusta';

  @override
  String playerLocalMissing(String title) {
    return '\"$title\" ya no está en el celular.';
  }

  @override
  String playerPlayError(String title, String error) {
    return 'No se pudo reproducir \"$title\": $error';
  }

  @override
  String get playerRadioCut => 'Se cortó la radio. Revisa tu conexión.';

  @override
  String playerStationError(String name) {
    return 'No se pudo conectar con \"$name\". Prueba otra emisora.';
  }

  @override
  String get playerUnfavoriteStation => 'Quitar de emisoras favoritas';

  @override
  String get playerUnlike => 'Quitar de Tus me gusta';

  @override
  String get playlistAddTitle => 'Añadir a una lista';

  @override
  String playlistAdded(String name) {
    return 'Añadida a \"$name\"';
  }

  @override
  String playlistAddedMany(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadieron $count canciones a \"$name\"',
      one: 'Se añadió 1 canción a \"$name\"',
    );
    return '$_temp0';
  }

  @override
  String playlistAlreadyIn(String name) {
    return 'Ya estaba en \"$name\"';
  }

  @override
  String get playlistDeleteAction => 'Borrar';

  @override
  String playlistDeleteText(String name) {
    return '¿Borrar \"$name\"? Las canciones no se borran de tu biblioteca ni de Descargas.';
  }

  @override
  String get playlistDeleteTitle => 'Borrar lista';

  @override
  String get playlistEmptyText =>
      'Busca una canción, abre su menú ⋮ y elige \"Añadir a una lista\".';

  @override
  String get playlistEmptyTitle => 'Lista vacía';

  @override
  String get playlistGone => 'Esta lista ya no existe';

  @override
  String get playlistKind => 'Lista';

  @override
  String get playlistNameHint => 'Nombre';

  @override
  String get playlistNew => 'Nueva lista';

  @override
  String get playlistOptions => 'Opciones de la lista';

  @override
  String get playlistRemoveGenre => 'Quitar género';

  @override
  String playlistRemoved(String title) {
    return 'Quitada: $title';
  }

  @override
  String get playlistRename => 'Renombrar';

  @override
  String get playlistRenameTitle => 'Renombrar lista';

  @override
  String get playlistReorderHint =>
      'Mantén presionado ≡ para cambiar el orden. Desliza para quitar.';

  @override
  String get playlistUndo => 'Deshacer';

  @override
  String get queueAutoplayHeader => 'Reproducción automática: parecidas';

  @override
  String get queueAutoplayOff =>
      'La reproducción automática está apagada (Ajustes).';

  @override
  String get queueAutoplayOn =>
      'Cuando se acabe, seguirá con canciones parecidas (reproducción automática).';

  @override
  String queueRadioFills(String name) {
    return '$name · se llena sola';
  }

  @override
  String get queueTitle => 'A continuación';

  @override
  String get radioAddFavorite => 'Emisora favorita';

  @override
  String radioArtistNoSongs(String name) {
    return 'No se encontraron canciones de $name.';
  }

  @override
  String get radioClear => 'Borrar';

  @override
  String get radioCountry => 'País';

  @override
  String get radioEmptyHint =>
      'Toca una emisora para escucharla. Con el corazón ♡ la guardas en tus favoritas.';

  @override
  String get radioFavorites => 'Emisoras favoritas';

  @override
  String get radioGenre80s => 'Años 80';

  @override
  String get radioGenre90s => 'Años 90';

  @override
  String get radioGenreBallads => 'Baladas';

  @override
  String get radioGenreChristian => 'Cristiana';

  @override
  String get radioGenreClassicRock => 'Rock clásico';

  @override
  String get radioGenreClassical => 'Clásica';

  @override
  String get radioGenreElectronic => 'Electrónica';

  @override
  String get radioGenreNews => 'Noticias';

  @override
  String get radioGenrePopular => 'Popular';

  @override
  String get radioGenreRancheras => 'Rancheras';

  @override
  String get radioGenreReggaeton => 'Reguetón';

  @override
  String get radioGenreSoulRnb => 'Soul y R&B';

  @override
  String get radioGenreWorldNews => 'Noticias del mundo';

  @override
  String get radioLive => 'Radio en vivo';

  @override
  String get radioLoadError =>
      'No se pudo cargar la radio. Revisa tu conexión.';

  @override
  String get radioLoadErrorRetry => 'No se pudo cargar. Reintentar';

  @override
  String radioNoConnection(String error) {
    return 'Sin conexión con Radio Browser ($error)';
  }

  @override
  String get radioNoCountryStations => 'No hay emisoras para este país.';

  @override
  String get radioNoResults =>
      'No se encontraron emisoras. Prueba en \"Todo el mundo\".';

  @override
  String radioOfName(String name) {
    return 'Radio de $name';
  }

  @override
  String radioOnlyIn(String country) {
    return 'Solo $country';
  }

  @override
  String get radioPlaying => 'Sonando';

  @override
  String radioPopularIn(String country) {
    return 'Populares en $country';
  }

  @override
  String radioPreparingArtist(String name) {
    return 'Preparando la radio de $name…';
  }

  @override
  String get radioRecent => 'Escuchadas hace poco';

  @override
  String get radioRemoveFavorite => 'Quitar de favoritas';

  @override
  String get radioSearchCountry => 'Buscar país';

  @override
  String get radioSearchHint => 'Emisora o género (salsa, noticias…)';

  @override
  String get radioStart => 'Iniciar radio';

  @override
  String get radioStartArtistSubtitle =>
      'Sus canciones y otras parecidas, sin fin';

  @override
  String radioStartError(String error) {
    return 'No se pudo iniciar la radio: $error';
  }

  @override
  String radioStationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emisoras',
      one: '1 emisora',
    );
    return '$_temp0';
  }

  @override
  String radioTrackStarted(String title) {
    return 'Radio de \"$title\": se irá llenando con canciones parecidas';
  }

  @override
  String get radioViewArtist => 'Ver artista';

  @override
  String get radioWorldwide => 'Todo el mundo';

  @override
  String get searchAlbum => 'Álbum';

  @override
  String searchAlbumsOf(String name) {
    return 'Álbumes de $name';
  }

  @override
  String get searchClear => 'Borrar';

  @override
  String get searchEmptyText => 'Los resultados vienen de YouTube.';

  @override
  String get searchEmptyTitle => 'Busca canciones, artistas o álbumes';

  @override
  String searchEndCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones · no hay más resultados',
      one: '1 canción · no hay más resultados',
    );
    return '$_temp0';
  }

  @override
  String get searchFailed => 'No se pudo buscar';

  @override
  String get searchFromYoutube => 'En YouTube';

  @override
  String get searchHint => '¿Qué quieres escuchar?';

  @override
  String get searchInYourMusic => 'En tu música';

  @override
  String get searchLoadMoreFailed => 'No se pudieron cargar más. Reintentar';

  @override
  String get searchLoadingMore => 'Cargando más canciones…';

  @override
  String get searchLongVideos => 'Álbumes completos y en vivo (un solo video)';

  @override
  String get searchMineHint => 'Busca en tu música';

  @override
  String get searchMineNoneText =>
      'Prueba con otras palabras o búscala en YouTube.';

  @override
  String get searchMineNoneTitle => 'No está en tu música';

  @override
  String get searchMineOnYoutube => 'Buscar en YouTube';

  @override
  String get searchMineStartText =>
      'Música del celular, descargas, me gusta y listas. Al instante y sin internet.';

  @override
  String get searchMineStartTitle => 'Busca en lo tuyo';

  @override
  String get searchMoreOptions => 'Más opciones';

  @override
  String get searchNoAlbums => 'Sin álbumes';

  @override
  String get searchNoAlbumsText =>
      'Busca el nombre de un artista para ver sus álbumes.';

  @override
  String get searchNoArtists => 'Sin artistas';

  @override
  String get searchNoPlaylists => 'Sin listas';

  @override
  String get searchNoResults => 'Sin resultados';

  @override
  String get searchPlaylist => 'Lista';

  @override
  String get searchRecent => 'Búsquedas recientes';

  @override
  String get searchRemove => 'Quitar';

  @override
  String get searchScopeAll => 'Todo';

  @override
  String get searchScopeMine => 'Mi música';

  @override
  String get searchScopeYoutube => 'YouTube';

  @override
  String get searchSearching => 'Buscando en YouTube…';

  @override
  String searchSeeAllMine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver las $count',
      one: 'Ver 1 canción',
    );
    return '$_temp0';
  }

  @override
  String get searchSwipeForMore => 'Desliza para ver más';

  @override
  String get searchTabAlbums => 'Álbumes';

  @override
  String get searchTabArtists => 'Artistas';

  @override
  String get searchTabPlaylists => 'Listas';

  @override
  String get searchTabSongs => 'Canciones';

  @override
  String get searchTryOtherWords => 'Prueba con otras palabras.';

  @override
  String get setAboutSubtitle => 'Versión, licencia y uso responsable';

  @override
  String get setAboutTitle => 'Acerca de y aviso legal';

  @override
  String get setAllReady => 'Todo listo';

  @override
  String get setAutoGenresSubtitle =>
      'Busca el género de tus canciones en Deezer e iTunes. El que pongas a mano o traiga el archivo se respeta.';

  @override
  String get setAutoGenresTitle => 'Géneros automáticos';

  @override
  String get setAutoplaySubtitle =>
      'Cuando se acaba la cola, sigue con canciones parecidas a la última (como en YouTube). No repite lo que escuchaste en los últimos 7 días.';

  @override
  String get setAutoplayTitle => 'Reproducción automática';

  @override
  String get setBackgroundTitle => 'Fondo';

  @override
  String get setBatteryAutostartPending =>
      'Falta ajustar la batería o el inicio automático';

  @override
  String get setBatteryPending => 'Falta ajustar la batería';

  @override
  String get setChecking => 'Comprobando…';

  @override
  String get setCoversEmbedDialogBody =>
      'Las carátulas encontradas en internet se guardarán dentro de cada archivo de música (con FFmpeg), para que también se vean en otros reproductores y en el PC.\n\nEsto modifica tus archivos. Android te pedirá permiso antes de cambiarlos; el audio no se toca.';

  @override
  String get setCoversEmbedDialogTitle => '¿Guardar carátulas en los archivos?';

  @override
  String get setCoversEnable => 'Activar';

  @override
  String get setCoversNoneChanged => 'No se modificó ningún archivo.';

  @override
  String get setCoversNonePending =>
      'No hay carátulas pendientes: se guardarán cuando se encuentren nuevas.';

  @override
  String setCoversSaveFailed(String error) {
    return 'No se pudieron guardar: $error';
  }

  @override
  String setCoversSaveNow(int count) {
    return 'Guardar ahora ($count pendientes)';
  }

  @override
  String setCoversSaved(int ok) {
    return 'Carátulas guardadas en $ok archivos.';
  }

  @override
  String setCoversSavedSomeFailed(int ok, int failed) {
    return 'Carátulas guardadas en $ok archivos; $failed no se pudieron (formato no compatible o archivo protegido).';
  }

  @override
  String get setCoversSaving => 'Guardando carátulas…';

  @override
  String get setEmbedCoversSubtitle =>
      'Las mete dentro de cada canción para verlas también en otros reproductores. Pide confirmación antes de modificar los archivos.';

  @override
  String get setEmbedCoversTitle => 'Guardar carátulas en los archivos';

  @override
  String get setHeaderBackground => 'Reproducción en segundo plano';

  @override
  String get setHeaderBackup => 'Copia de seguridad';

  @override
  String get setHeaderCovers => 'Carátulas de tu música';

  @override
  String get setHeaderInfo => 'Información';

  @override
  String get setHeaderLyrics => 'Letras';

  @override
  String get setHeaderPerformance => 'Rendimiento';

  @override
  String get setHeaderPersonal => 'Personalización';

  @override
  String get setHeaderPlayback => 'Reproducción';

  @override
  String setLastTiming(String seconds) {
    return 'Última: $seconds s';
  }

  @override
  String get setLyricsSubtitle =>
      'Letras sincronizadas de LRCLIB (lrclib.net) para la pantalla de letra y el karaoke. Las ya guardadas se ven aunque esté apagado y sin internet.';

  @override
  String get setLyricsTitle => 'Buscar letras en internet';

  @override
  String get setNameEmpty => 'Sin nombre: el saludo es solo \"Buenas tardes\"';

  @override
  String get setNameHint => 'Cómo quieres que te saludemos';

  @override
  String get setNameTitle => 'Tu nombre';

  @override
  String get setNoCutsTitle => 'Que la música no se corte';

  @override
  String get setNoDataYet => 'Aún no hay datos';

  @override
  String get setOnlineCoversSubtitle =>
      'Para la música del celular que no trae carátula: se buscan por título y artista (Deezer, iTunes o YouTube) y se guardan para verlas sin internet.';

  @override
  String get setOnlineCoversTitle => 'Buscar carátulas en internet';

  @override
  String get setPrefetchSubtitle =>
      'Al buscar, prepara en segundo plano el primer resultado para que empiece antes. Usa un poco más de batería y datos.';

  @override
  String get setPrefetchTitle => 'Precargar el primer resultado';

  @override
  String get setStartTimes => 'Tiempos de inicio';

  @override
  String get setTitle => 'Ajustes';

  @override
  String setYtInfo(String when) {
    return 'YouTube cambia seguido. Si algo deja de sonar, actualiza.\nÚltima comprobación: $when';
  }

  @override
  String get setYtNever => 'nunca';

  @override
  String get setYtUpdate => 'Actualizar YouTube (yt-dlp)';

  @override
  String setYtUpdateFailed(String error) {
    return 'No se pudo actualizar: $error';
  }

  @override
  String get setYtUpdating => 'Actualizando…';

  @override
  String get shellAdjust => 'Ajustar';

  @override
  String get shellBatteryText =>
      'HyperOS puede cerrar BunkerAudio para ahorrar batería y cortar la música. Ajústalo en 1 minuto para que eso no pase.';

  @override
  String get shellBatteryTitle => '¿Escuchas con la pantalla apagada?';

  @override
  String get shellHome => 'Inicio';

  @override
  String get shellLibrary => 'Biblioteca';

  @override
  String get shellNotNow => 'Ahora no';

  @override
  String get shellRadio => 'Radio';

  @override
  String get shellSearch => 'Buscar';

  @override
  String get shellSettings => 'Ajustes';

  @override
  String get sleepEnd => 'Fin';

  @override
  String get sleepEndOfTrack => 'Al terminar la canción';

  @override
  String sleepMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get sleepOff => 'Temporizador apagado';

  @override
  String get sleepPausesAtEnd => 'La música se pausará al terminar la canción';

  @override
  String sleepPausesIn(int minutes) {
    return 'La música se pausará en $minutes min';
  }

  @override
  String get sleepSubtitle =>
      'El volumen baja poco a poco en los últimos 30 segundos y luego se pausa.';

  @override
  String get sleepTitle => 'Temporizador para dormir';

  @override
  String get sleepTooltipEnd => 'Se pausará al terminar la canción';

  @override
  String sleepTooltipIn(String time) {
    return 'Se pausará en $time';
  }

  @override
  String get sleepTurnOff => 'Apagar temporizador';

  @override
  String get trackAddToPlaylist => 'Añadir a una lista';

  @override
  String get trackAddToQueue => 'Añadir a la cola';

  @override
  String get trackAddToQueueDone => 'Añadida al final de la cola';

  @override
  String trackArtistRadio(String artist) {
    return 'Radio de $artist';
  }

  @override
  String get trackCancelDownload => 'Cancelar descarga';

  @override
  String get trackDeleteDownload => 'Borrar descarga';

  @override
  String get trackDeleteDownloadHint => 'Seguirá sonando por internet';

  @override
  String get trackDownload => 'Descargar';

  @override
  String get trackDownloadDeleted => 'Descarga borrada';

  @override
  String get trackDownloadError => 'Error';

  @override
  String get trackDownloaded => 'Descargada';

  @override
  String trackDownloading(String title) {
    return 'Descargando \"$title\"';
  }

  @override
  String get trackGenre => 'Género';

  @override
  String get trackLabelFullAlbum => 'Álbum completo';

  @override
  String get trackLabelLive => 'En vivo';

  @override
  String get trackLike => 'Me gusta';

  @override
  String get trackLiked => 'Añadida a Tus me gusta';

  @override
  String trackMoreFrom(String artist) {
    return 'Buscar más de $artist';
  }

  @override
  String get trackMoreOptions => 'Más opciones';

  @override
  String get trackNoGenre => 'Sin género';

  @override
  String get trackPlayNext => 'Reproducir después';

  @override
  String get trackPlayNextDone => 'Sonará después de la actual';

  @override
  String get trackPreparing => 'Preparando';

  @override
  String trackPreparingAudio(int seconds) {
    return 'Preparando audio… $seconds s';
  }

  @override
  String get trackUpdatingEngine => 'Actualizando motor de YouTube…';

  @override
  String get trackQueued => 'En cola';

  @override
  String get trackRemoveFromPlaylist => 'Quitar de esta lista';

  @override
  String get trackRetryDownload => 'Reintentar descarga';

  @override
  String get trackSaving => 'Guardando';

  @override
  String get trackStartRadio => 'Iniciar radio';

  @override
  String get trackStartRadioHint => 'Esta canción y otras parecidas, sin fin';

  @override
  String get trackUnlike => 'Quitar de Tus me gusta';

  @override
  String get trackUnliked => 'Quitada de Tus me gusta';

  @override
  String get updateCheck => 'Buscar actualizaciones';

  @override
  String updateCheckFailed(String error) {
    return 'No se pudo revisar: $error';
  }

  @override
  String get updateChecking => 'Buscando…';

  @override
  String get updateDownloadApk => 'Descargar APK';

  @override
  String updateDownloadApkSize(int mb) {
    return 'Descargar APK ($mb MB)';
  }

  @override
  String updateHttpError(int code) {
    return 'GitHub respondió $code. Intenta más tarde.';
  }

  @override
  String get updateInstallHint =>
      'Al descargar, abre el APK desde las notificaciones o la carpeta Descargas para instalarlo. Tus me gusta, listas y descargas se conservan.';

  @override
  String get updateLater => 'Más tarde';

  @override
  String get updateNews => 'Novedades';

  @override
  String get updateNoNotes => 'Sin descripción.';

  @override
  String get updateNoReleases => 'Todavía no hay versiones publicadas.';

  @override
  String get updateNoRepo =>
      'Las actualizaciones llegarán cuando se publique el repositorio en GitHub.';

  @override
  String get updateOffline => 'Sin conexión a internet.';

  @override
  String get updateTimeout => 'GitHub no respondió. Intenta más tarde.';

  @override
  String get updateTitle => 'Hay una nueva versión';

  @override
  String updateUpToDate(String current) {
    return 'Tienes la última versión ($current).';
  }

  @override
  String updateVersionLine(String version, String current) {
    return 'Versión $version · tienes la $current';
  }

  @override
  String get updateViewGithub => 'Ver en GitHub';

  @override
  String get welcomeLyricsText =>
      'Letras sincronizadas que avanzan con la canción.';

  @override
  String get welcomeLyricsTitle => 'Letras y karaoke';

  @override
  String get welcomeNameHint => 'Tu nombre (opcional)';

  @override
  String get welcomeNameLabel => '¿Cómo quieres que te saludemos?';

  @override
  String get welcomeNamePrivacy => 'Tu nombre solo se guarda en este celular.';

  @override
  String get welcomeRadioText =>
      'Gira el globo y escucha emisoras en vivo de cualquier ciudad.';

  @override
  String get welcomeRadioTitle => 'Radio de todo el mundo';

  @override
  String get welcomeStart => 'Empezar';

  @override
  String get welcomeSubtitle => 'Gratis, sin anuncios y de código abierto.';

  @override
  String get welcomeTitle => 'Te damos la bienvenida a BunkerAudio';

  @override
  String get welcomeYtText =>
      'Busca, escucha y descarga para oír sin internet.';

  @override
  String get welcomeYtTitle => 'Música de YouTube';

  @override
  String get worldAll => 'Todos';

  @override
  String get worldByCountry => 'Radios por país';

  @override
  String get worldContinentAfrica => 'África';

  @override
  String get worldContinentAsia => 'Asia';

  @override
  String get worldContinentCentralAmerica => 'Centroamérica y el Caribe';

  @override
  String get worldContinentEurope => 'Europa';

  @override
  String get worldContinentNorthAmerica => 'Norteamérica';

  @override
  String get worldContinentOceania => 'Oceanía';

  @override
  String get worldContinentOther => 'Otros';

  @override
  String get worldContinentSouthAmerica => 'Sudamérica';

  @override
  String worldCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count países',
      one: '1 país',
    );
    return '$_temp0';
  }

  @override
  String get worldCountriesError => 'No se pudo cargar la lista de países.';

  @override
  String worldMostPlayed(String name, int count) {
    return 'Las más escuchadas de $name ($count)';
  }

  @override
  String get worldNoMatch => 'Ningún país coincide.';

  @override
  String get worldNoStations => 'No hay emisoras de este país.';

  @override
  String worldNowYourCountry(String name) {
    return '$name es ahora tu país en Radio.';
  }

  @override
  String get worldRandomStation => 'Emisora al azar';

  @override
  String worldSearchHint(String countries, String stations) {
    return 'Buscar país ($countries, $stations)';
  }

  @override
  String worldStations(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted emisoras',
      one: '1 emisora',
    );
    return '$_temp0';
  }

  @override
  String get worldSurprise => 'Sorpréndeme';

  @override
  String get worldSurpriseError =>
      'No se pudo buscar emisoras. Revisa tu conexión.';

  @override
  String get worldTitle => 'Explorar el mundo';

  @override
  String get worldUseAsMyCountry => 'Usar como mi país';

  @override
  String get worldYourCountry => 'Tu país';

  @override
  String get ytAlbumsAndSingles => 'Álbumes y sencillos';

  @override
  String get ytAlreadyLatest => 'Ya tienes la última versión';

  @override
  String get ytEmptyPlaylist => 'Lista vacía';

  @override
  String get ytEmptyPlaylistText =>
      'Esta lista no tiene canciones disponibles.';

  @override
  String get ytErrorNetwork =>
      'Sin conexión a internet. Revisa tu Wi-Fi o tus datos e intenta de nuevo.';

  @override
  String get ytErrorRejected =>
      'YouTube rechazó la solicitud. Prueba \"Actualizar YouTube (yt-dlp)\" en Ajustes.';

  @override
  String get ytErrorUnavailable => 'Este video no está disponible.';

  @override
  String get ytPlaylistKind => 'Lista de YouTube';

  @override
  String get ytSongs => 'Canciones';

  @override
  String get ytSourceDownloaded => 'descargada';

  @override
  String get ytSourceMemory => 'guardado';

  @override
  String get ytSourcePhone => 'del celular';

  @override
  String get ytSourcePrefetched => 'precargado';

  @override
  String get ytSourcePrefetching => 'precarga en curso';

  @override
  String get ytSourceRadio => 'radio';

  @override
  String get ytStartRadio => 'Iniciar radio';

  @override
  String get ytUpdateFailed => 'No se pudo actualizar';

  @override
  String ytUpdatedTo(String version) {
    return 'Actualizado a $version';
  }
}
