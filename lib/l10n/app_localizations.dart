import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('pt'),
  ];

  /// No description provided for @aboutBreBKey.
  ///
  /// In es, this message translates to:
  /// **'Llave Bre-B (Colombia)'**
  String get aboutBreBKey;

  /// No description provided for @aboutCode.
  ///
  /// In es, this message translates to:
  /// **'Código en GitHub'**
  String get aboutCode;

  /// No description provided for @aboutCodeSoon.
  ///
  /// In es, this message translates to:
  /// **'Código en GitHub (próximamente)'**
  String get aboutCodeSoon;

  /// No description provided for @aboutCopyKey.
  ///
  /// In es, this message translates to:
  /// **'Copiar llave'**
  String get aboutCopyKey;

  /// No description provided for @aboutDonateBody.
  ///
  /// In es, this message translates to:
  /// **'BunkerAudio es y seguirá siendo gratis, sin anuncios y sin funciones de pago. Si te gusta y quieres apoyar su desarrollo, puedes invitarme un café. Es totalmente voluntario.'**
  String get aboutDonateBody;

  /// No description provided for @aboutDonateButton.
  ///
  /// In es, this message translates to:
  /// **'Invítame un café'**
  String get aboutDonateButton;

  /// No description provided for @aboutDonateTitle.
  ///
  /// In es, this message translates to:
  /// **'Invítame un café ☕'**
  String get aboutDonateTitle;

  /// No description provided for @aboutKeyCopied.
  ///
  /// In es, this message translates to:
  /// **'Llave copiada'**
  String get aboutKeyCopied;

  /// No description provided for @aboutKofi.
  ///
  /// In es, this message translates to:
  /// **'Apoyar en Ko-fi'**
  String get aboutKofi;

  /// No description provided for @aboutLegal.
  ///
  /// In es, this message translates to:
  /// **'Aviso legal'**
  String get aboutLegal;

  /// No description provided for @aboutLibraries.
  ///
  /// In es, this message translates to:
  /// **'Licencias de las librerías'**
  String get aboutLibraries;

  /// No description provided for @aboutLicense.
  ///
  /// In es, this message translates to:
  /// **'Licencia'**
  String get aboutLicense;

  /// No description provided for @aboutLicenseText.
  ///
  /// In es, this message translates to:
  /// **'© 2026 {author}. Software libre bajo la licencia GNU GPL-3.0: puedes usarlo, estudiarlo, modificarlo y compartirlo, siempre que las versiones que distribuyas sigan siendo GPL-3.0 e incluyan su código fuente.\n\nUsa yt-dlp (Unlicense) mediante youtubedl-android (GPL-3.0), con Python y QuickJS.'**
  String aboutLicenseText(String author);

  /// No description provided for @aboutMadeBy.
  ///
  /// In es, this message translates to:
  /// **'Basada en DR Music Free, de Código Dan · Versión modificada, gratuita y de código abierto'**
  String get aboutMadeBy;

  /// No description provided for @aboutTitle.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get aboutTitle;

  /// No description provided for @aboutVersion.
  ///
  /// In es, this message translates to:
  /// **'Versión {version} · Android'**
  String aboutVersion(String version);

  /// No description provided for @backupExportSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Guarda en un archivo tus me gusta, listas, historial, emisoras favoritas, letras corregidas y ajustes. No incluye los archivos de música.'**
  String get backupExportSubtitle;

  /// No description provided for @backupExportTitle.
  ///
  /// In es, this message translates to:
  /// **'Exportar copia de seguridad'**
  String get backupExportTitle;

  /// No description provided for @backupFileName.
  ///
  /// In es, this message translates to:
  /// **'bunkeraudio-copia-{date}.json'**
  String backupFileName(String date);

  /// No description provided for @backupImport.
  ///
  /// In es, this message translates to:
  /// **'Importar'**
  String get backupImport;

  /// No description provided for @backupImportBody.
  ///
  /// In es, this message translates to:
  /// **'Copia con {summary}.\n\nReemplaza tus me gusta, listas, historial, emisoras favoritas y ajustes actuales. Tus canciones descargadas en este celular se conservan.'**
  String backupImportBody(String summary);

  /// No description provided for @backupImportBodyDated.
  ///
  /// In es, this message translates to:
  /// **'Copia del {date} con {summary}.\n\nReemplaza tus me gusta, listas, historial, emisoras favoritas y ajustes actuales. Tus canciones descargadas en este celular se conservan.'**
  String backupImportBodyDated(String date, String summary);

  /// No description provided for @backupImportFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo importar: {error}'**
  String backupImportFailed(String error);

  /// No description provided for @backupImportSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Recupera todo desde un archivo exportado (en este u otro celular).'**
  String get backupImportSubtitle;

  /// No description provided for @backupImportTileTitle.
  ///
  /// In es, this message translates to:
  /// **'Importar copia de seguridad'**
  String get backupImportTileTitle;

  /// No description provided for @backupImportTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Importar esta copia?'**
  String get backupImportTitle;

  /// No description provided for @backupImported.
  ///
  /// In es, this message translates to:
  /// **'Copia importada: {summary}'**
  String backupImported(String summary);

  /// No description provided for @backupNotBackup.
  ///
  /// In es, this message translates to:
  /// **'El archivo no es una copia de BunkerAudio.'**
  String get backupNotBackup;

  /// No description provided for @backupSaveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar la copia: {error}'**
  String backupSaveFailed(String error);

  /// No description provided for @backupSaved.
  ///
  /// In es, this message translates to:
  /// **'Copia guardada: {summary}'**
  String backupSaved(String summary);

  /// No description provided for @backupSumLiked.
  ///
  /// In es, this message translates to:
  /// **'{count} me gusta'**
  String backupSumLiked(int count);

  /// No description provided for @backupSumPlaylists.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 lista} other{{count} listas}}'**
  String backupSumPlaylists(int count);

  /// No description provided for @backupSumPlays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 escucha en el historial} other{{count} escuchas en el historial}}'**
  String backupSumPlays(int count);

  /// No description provided for @backupSumStations.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 emisora favorita} other{{count} emisoras favoritas}}'**
  String backupSumStations(int count);

  /// No description provided for @backupTooNew.
  ///
  /// In es, this message translates to:
  /// **'La copia es de una versión más nueva de la app. Actualiza la app primero.'**
  String get backupTooNew;

  /// No description provided for @batteryAllow.
  ///
  /// In es, this message translates to:
  /// **'Permitir'**
  String get batteryAllow;

  /// No description provided for @batteryAutostartDone.
  ///
  /// In es, this message translates to:
  /// **'Ya lo activé'**
  String get batteryAutostartDone;

  /// No description provided for @batteryAutostartText.
  ///
  /// In es, this message translates to:
  /// **'Busca \"BunkerAudio\" en la lista y activa el interruptor. Android no deja comprobarlo, así que márcalo aquí cuando lo hayas hecho.'**
  String get batteryAutostartText;

  /// No description provided for @batteryAutostartTitle.
  ///
  /// In es, this message translates to:
  /// **'Activar inicio automático'**
  String get batteryAutostartTitle;

  /// No description provided for @batteryDone.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get batteryDone;

  /// No description provided for @batteryIntro.
  ///
  /// In es, this message translates to:
  /// **'Con estos pasos la música sigue sonando con la pantalla apagada.'**
  String get batteryIntro;

  /// No description provided for @batteryIntroXiaomi.
  ///
  /// In es, this message translates to:
  /// **'Tu {manufacturer} ({model}) con HyperOS cierra las apps en segundo plano para ahorrar batería. Con estos pasos la música sigue sonando con la pantalla apagada.'**
  String batteryIntroXiaomi(String manufacturer, String model);

  /// No description provided for @batteryNotifText.
  ///
  /// In es, this message translates to:
  /// **'Los controles de la música aparecen en la notificación y en la pantalla de bloqueo.'**
  String get batteryNotifText;

  /// No description provided for @batteryNotifTitle.
  ///
  /// In es, this message translates to:
  /// **'Permitir notificaciones'**
  String get batteryNotifTitle;

  /// No description provided for @batteryOpenAutostart.
  ///
  /// In es, this message translates to:
  /// **'Abrir inicio automático'**
  String get batteryOpenAutostart;

  /// No description provided for @batteryRemoveRestriction.
  ///
  /// In es, this message translates to:
  /// **'Quitar restricción'**
  String get batteryRemoveRestriction;

  /// No description provided for @batteryRestrictText.
  ///
  /// In es, this message translates to:
  /// **'Toca \"Quitar restricción\" y acepta \"Permitir\".'**
  String get batteryRestrictText;

  /// No description provided for @batteryRestrictTextXiaomi.
  ///
  /// In es, this message translates to:
  /// **'Toca \"Quitar restricción\" y acepta. Si no aparece el aviso, entra a \"Ajustes de batería\" y elige \"Sin restricciones\".'**
  String get batteryRestrictTextXiaomi;

  /// No description provided for @batteryRestrictTitle.
  ///
  /// In es, this message translates to:
  /// **'Batería: Sin restricciones'**
  String get batteryRestrictTitle;

  /// No description provided for @batterySettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes de batería'**
  String get batterySettings;

  /// No description provided for @batteryTip.
  ///
  /// In es, this message translates to:
  /// **'Consejo extra: en Recientes, mantén presionada la tarjeta de BunkerAudio y toca el candado. Así HyperOS no la cierra al limpiar la memoria.'**
  String get batteryTip;

  /// No description provided for @batteryTitle.
  ///
  /// In es, this message translates to:
  /// **'Música sin cortes'**
  String get batteryTitle;

  /// No description provided for @bgAurora.
  ///
  /// In es, this message translates to:
  /// **'Aurora'**
  String get bgAurora;

  /// No description provided for @bgBlack.
  ///
  /// In es, this message translates to:
  /// **'Negro (ahorra batería)'**
  String get bgBlack;

  /// No description provided for @bgBlue.
  ///
  /// In es, this message translates to:
  /// **'Azul DR'**
  String get bgBlue;

  /// No description provided for @bgCover.
  ///
  /// In es, this message translates to:
  /// **'Colores de la carátula'**
  String get bgCover;

  /// No description provided for @bgNight.
  ///
  /// In es, this message translates to:
  /// **'Noche violeta'**
  String get bgNight;

  /// No description provided for @bgPickerHint.
  ///
  /// In es, this message translates to:
  /// **'Se aplica a toda la app.'**
  String get bgPickerHint;

  /// No description provided for @bgSunset.
  ///
  /// In es, this message translates to:
  /// **'Atardecer'**
  String get bgSunset;

  /// No description provided for @collAddAllToList.
  ///
  /// In es, this message translates to:
  /// **'Añadir todo a una lista'**
  String get collAddAllToList;

  /// No description provided for @collAlbum.
  ///
  /// In es, this message translates to:
  /// **'Álbum'**
  String get collAlbum;

  /// No description provided for @collAlbums.
  ///
  /// In es, this message translates to:
  /// **'Álbumes'**
  String get collAlbums;

  /// No description provided for @collAlbumsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Se llenan con canciones oficiales de YouTube Music que tengas en Me gusta o descargadas.'**
  String get collAlbumsEmpty;

  /// No description provided for @collAllDownloaded.
  ///
  /// In es, this message translates to:
  /// **'Todo descargado'**
  String get collAllDownloaded;

  /// No description provided for @collArtist.
  ///
  /// In es, this message translates to:
  /// **'Artista'**
  String get collArtist;

  /// No description provided for @collArtists.
  ///
  /// In es, this message translates to:
  /// **'Artistas'**
  String get collArtists;

  /// No description provided for @collArtistsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aparecen al dar \"Me gusta\" o descargar canciones.'**
  String get collArtistsEmpty;

  /// No description provided for @collAutoList.
  ///
  /// In es, this message translates to:
  /// **'Lista automática'**
  String get collAutoList;

  /// No description provided for @collDownloadSongs.
  ///
  /// In es, this message translates to:
  /// **'Descargar {songs}'**
  String collDownloadSongs(String songs);

  /// No description provided for @collDownloadingSnack.
  ///
  /// In es, this message translates to:
  /// **'Descargando {songs}. Mira el avance en Descargas.'**
  String collDownloadingSnack(String songs);

  /// No description provided for @collDurationHours.
  ///
  /// In es, this message translates to:
  /// **'{hours} h {minutes} min'**
  String collDurationHours(int hours, int minutes);

  /// No description provided for @collDurationMinutes.
  ///
  /// In es, this message translates to:
  /// **'{minutes} min'**
  String collDurationMinutes(int minutes);

  /// No description provided for @collEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Nada por aquí todavía'**
  String get collEmptyTitle;

  /// No description provided for @collGenre.
  ///
  /// In es, this message translates to:
  /// **'Género'**
  String get collGenre;

  /// No description provided for @collGenreEmptyText.
  ///
  /// In es, this message translates to:
  /// **'Abre el menú ⋮ de una canción y elige \"Género\".'**
  String get collGenreEmptyText;

  /// No description provided for @collGenreEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin canciones en este género'**
  String get collGenreEmptyTitle;

  /// No description provided for @collGenreRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar de este género'**
  String get collGenreRemove;

  /// No description provided for @collGenres.
  ///
  /// In es, this message translates to:
  /// **'Géneros'**
  String get collGenres;

  /// No description provided for @collLiked.
  ///
  /// In es, this message translates to:
  /// **'Tus me gusta'**
  String get collLiked;

  /// No description provided for @collLikedEmptyText.
  ///
  /// In es, this message translates to:
  /// **'Toca el corazón en una canción, en \"Reproduciendo\" o en la notificación.'**
  String get collLikedEmptyText;

  /// No description provided for @collLikedEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes favoritas'**
  String get collLikedEmptyTitle;

  /// No description provided for @collLikedRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar de Tus me gusta'**
  String get collLikedRemove;

  /// No description provided for @collMixKind.
  ///
  /// In es, this message translates to:
  /// **'Mix · {subtitle}'**
  String collMixKind(String subtitle);

  /// No description provided for @collMoreOptions.
  ///
  /// In es, this message translates to:
  /// **'Más opciones'**
  String get collMoreOptions;

  /// No description provided for @collNewGenre.
  ///
  /// In es, this message translates to:
  /// **'Nuevo género'**
  String get collNewGenre;

  /// No description provided for @collStartRadio.
  ///
  /// In es, this message translates to:
  /// **'Iniciar radio'**
  String get collStartRadio;

  /// No description provided for @commonCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get commonCancel;

  /// No description provided for @commonClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get commonClose;

  /// No description provided for @commonCreate.
  ///
  /// In es, this message translates to:
  /// **'Crear'**
  String get commonCreate;

  /// No description provided for @commonDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get commonDelete;

  /// No description provided for @commonOk.
  ///
  /// In es, this message translates to:
  /// **'Aceptar'**
  String get commonOk;

  /// No description provided for @commonPlay.
  ///
  /// In es, this message translates to:
  /// **'Reproducir'**
  String get commonPlay;

  /// No description provided for @commonRename.
  ///
  /// In es, this message translates to:
  /// **'Cambiar nombre'**
  String get commonRename;

  /// No description provided for @commonRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get commonRetry;

  /// No description provided for @commonSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get commonSave;

  /// No description provided for @commonShuffle.
  ///
  /// In es, this message translates to:
  /// **'Aleatorio'**
  String get commonShuffle;

  /// No description provided for @commonSongCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Sin canciones} =1{1 canción} other{{count} canciones}}'**
  String commonSongCount(int count);

  /// Solo para mostrar. El valor interno 'Artista desconocido' no se traduce.
  ///
  /// In es, this message translates to:
  /// **'Artista desconocido'**
  String get commonUnknownArtist;

  /// No description provided for @coreNotificationChannel.
  ///
  /// In es, this message translates to:
  /// **'Reproducción'**
  String get coreNotificationChannel;

  /// No description provided for @coreNotificationChannelDescription.
  ///
  /// In es, this message translates to:
  /// **'Controles de la música que está sonando'**
  String get coreNotificationChannelDescription;

  /// No description provided for @dlCancelAll.
  ///
  /// In es, this message translates to:
  /// **'Cancelar todas'**
  String get dlCancelAll;

  /// No description provided for @dlCancelText.
  ///
  /// In es, this message translates to:
  /// **'¿Cancelar todas las descargas pendientes?'**
  String get dlCancelText;

  /// No description provided for @dlCancelTitle.
  ///
  /// In es, this message translates to:
  /// **'Cancelar descargas'**
  String get dlCancelTitle;

  /// No description provided for @dlClearFailed.
  ///
  /// In es, this message translates to:
  /// **'Quitar las fallidas'**
  String get dlClearFailed;

  /// No description provided for @dlDoneMessage.
  ///
  /// In es, this message translates to:
  /// **'Descargada: {title}'**
  String dlDoneMessage(String title);

  /// No description provided for @dlDownloaded.
  ///
  /// In es, this message translates to:
  /// **'Descargadas'**
  String get dlDownloaded;

  /// No description provided for @dlEmptyText.
  ///
  /// In es, this message translates to:
  /// **'Abre el menú ⋮ de una canción y toca \"Descargar\". Se guardan en M4A con carátula en la carpeta Música/BunkerAudio.'**
  String get dlEmptyText;

  /// No description provided for @dlEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay descargas'**
  String get dlEmptyTitle;

  /// No description provided for @dlError.
  ///
  /// In es, this message translates to:
  /// **'Error'**
  String get dlError;

  /// No description provided for @dlFailedMessage.
  ///
  /// In es, this message translates to:
  /// **'No se pudo descargar \"{title}\": {error}'**
  String dlFailedMessage(String title, String error);

  /// No description provided for @dlFolder.
  ///
  /// In es, this message translates to:
  /// **'Música/BunkerAudio'**
  String get dlFolder;

  /// No description provided for @dlNotification.
  ///
  /// In es, this message translates to:
  /// **'{current} de {total} · {title}'**
  String dlNotification(int current, int total, String title);

  /// No description provided for @dlOffline.
  ///
  /// In es, this message translates to:
  /// **'Suenan sin internet'**
  String get dlOffline;

  /// No description provided for @dlPreparing.
  ///
  /// In es, this message translates to:
  /// **'Preparando (yt-dlp)…'**
  String get dlPreparing;

  /// No description provided for @dlProgress.
  ///
  /// In es, this message translates to:
  /// **'Descargando {percent} %'**
  String dlProgress(int percent);

  /// No description provided for @dlQueueHeader.
  ///
  /// In es, this message translates to:
  /// **'Descargando · {songs} en cola'**
  String dlQueueHeader(String songs);

  /// No description provided for @dlQueued.
  ///
  /// In es, this message translates to:
  /// **'En cola'**
  String get dlQueued;

  /// No description provided for @dlRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get dlRemove;

  /// No description provided for @dlSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando con carátula…'**
  String get dlSaving;

  /// No description provided for @dlTitle.
  ///
  /// In es, this message translates to:
  /// **'Descargas'**
  String get dlTitle;

  /// No description provided for @dlWithErrors.
  ///
  /// In es, this message translates to:
  /// **'Con errores'**
  String get dlWithErrors;

  /// No description provided for @filtAllGenres.
  ///
  /// In es, this message translates to:
  /// **'Todos los géneros'**
  String get filtAllGenres;

  /// No description provided for @filtClear.
  ///
  /// In es, this message translates to:
  /// **'Borrar filtro'**
  String get filtClear;

  /// No description provided for @filtGenreTitle.
  ///
  /// In es, this message translates to:
  /// **'Género'**
  String get filtGenreTitle;

  /// No description provided for @filtHintHere.
  ///
  /// In es, this message translates to:
  /// **'Filtrar en esta lista'**
  String get filtHintHere;

  /// No description provided for @filtHintLibrary.
  ///
  /// In es, this message translates to:
  /// **'Filtrar en tu biblioteca'**
  String get filtHintLibrary;

  /// No description provided for @filtNoResultsText.
  ///
  /// In es, this message translates to:
  /// **'Ninguna canción coincide con el filtro.'**
  String get filtNoResultsText;

  /// No description provided for @filtNoResultsTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados'**
  String get filtNoResultsTitle;

  /// No description provided for @filtSortArtist.
  ///
  /// In es, this message translates to:
  /// **'Artista'**
  String get filtSortArtist;

  /// No description provided for @filtSortMostPlayed.
  ///
  /// In es, this message translates to:
  /// **'Más escuchadas'**
  String get filtSortMostPlayed;

  /// No description provided for @filtSortName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get filtSortName;

  /// No description provided for @filtSortOriginal.
  ///
  /// In es, this message translates to:
  /// **'Predeterminado'**
  String get filtSortOriginal;

  /// No description provided for @filtSortRecent.
  ///
  /// In es, this message translates to:
  /// **'Recientes'**
  String get filtSortRecent;

  /// No description provided for @filtSortTitle.
  ///
  /// In es, this message translates to:
  /// **'Ordenar por'**
  String get filtSortTitle;

  /// No description provided for @fmtGoodAfternoon.
  ///
  /// In es, this message translates to:
  /// **'Buenas tardes'**
  String get fmtGoodAfternoon;

  /// No description provided for @fmtGoodEvening.
  ///
  /// In es, this message translates to:
  /// **'Buenas noches'**
  String get fmtGoodEvening;

  /// No description provided for @fmtGoodMorning.
  ///
  /// In es, this message translates to:
  /// **'Buenos días'**
  String get fmtGoodMorning;

  /// No description provided for @globeBannerCount.
  ///
  /// In es, this message translates to:
  /// **'Gira el mundo: {stations} emisoras en {places} lugares'**
  String globeBannerCount(int stations, int places);

  /// No description provided for @globeBannerEmpty.
  ///
  /// In es, this message translates to:
  /// **'Gira el mundo y escucha emisoras en vivo de cualquier ciudad'**
  String get globeBannerEmpty;

  /// No description provided for @globeGoToMyCountry.
  ///
  /// In es, this message translates to:
  /// **'Ir a mi país'**
  String get globeGoToMyCountry;

  /// No description provided for @globeHint.
  ///
  /// In es, this message translates to:
  /// **'Gira el globo y pon un punto en la mira, o tócalo para escucharlo. {stations} emisoras en {places} lugares.'**
  String globeHint(int stations, int places);

  /// No description provided for @globeListen.
  ///
  /// In es, this message translates to:
  /// **'Escuchar'**
  String get globeListen;

  /// No description provided for @globeLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las emisoras. Revisa tu conexión.'**
  String get globeLoadError;

  /// No description provided for @globeLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando emisoras del mundo…'**
  String get globeLoading;

  /// No description provided for @globeNoName.
  ///
  /// In es, this message translates to:
  /// **'Sin nombre'**
  String get globeNoName;

  /// No description provided for @globePreparing.
  ///
  /// In es, this message translates to:
  /// **'Preparando el globo…'**
  String get globePreparing;

  /// No description provided for @globeTitle.
  ///
  /// In es, this message translates to:
  /// **'Globo de radios'**
  String get globeTitle;

  /// No description provided for @globeZoomIn.
  ///
  /// In es, this message translates to:
  /// **'Acercar'**
  String get globeZoomIn;

  /// No description provided for @globeZoomOut.
  ///
  /// In es, this message translates to:
  /// **'Alejar'**
  String get globeZoomOut;

  /// No description provided for @histClear.
  ///
  /// In es, this message translates to:
  /// **'Borrar historial'**
  String get histClear;

  /// No description provided for @histClearText.
  ///
  /// In es, this message translates to:
  /// **'Se borran todas las escuchas y los conteos. Los mixes empezarán de cero.'**
  String get histClearText;

  /// No description provided for @histDate.
  ///
  /// In es, this message translates to:
  /// **'{day} {month}'**
  String histDate(int day, String month);

  /// No description provided for @histDateYear.
  ///
  /// In es, this message translates to:
  /// **'{day} {month} {year}'**
  String histDateYear(int day, String month, int year);

  /// No description provided for @histEmptyText.
  ///
  /// In es, this message translates to:
  /// **'Aquí aparecen las canciones que escuchas.'**
  String get histEmptyText;

  /// No description provided for @histEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Historial vacío'**
  String get histEmptyTitle;

  /// Meses abreviados separados por comas (12, sin espacios).
  ///
  /// In es, this message translates to:
  /// **'ene,feb,mar,abr,may,jun,jul,ago,sep,oct,nov,dic'**
  String get histMonths;

  /// No description provided for @histSkipped.
  ///
  /// In es, this message translates to:
  /// **'saltada'**
  String get histSkipped;

  /// No description provided for @histTitle.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get histTitle;

  /// No description provided for @histToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get histToday;

  /// No description provided for @histYesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get histYesterday;

  /// No description provided for @homeBatteryBody.
  ///
  /// In es, this message translates to:
  /// **'Tu Xiaomi cierra apps en segundo plano. Ajústalo en 1 minuto.'**
  String get homeBatteryBody;

  /// No description provided for @homeBatteryTitle.
  ///
  /// In es, this message translates to:
  /// **'Evita que la música se corte'**
  String get homeBatteryTitle;

  /// No description provided for @homeExplore.
  ///
  /// In es, this message translates to:
  /// **'Explorar'**
  String get homeExplore;

  /// No description provided for @homeForYou.
  ///
  /// In es, this message translates to:
  /// **'Para ti'**
  String get homeForYou;

  /// No description provided for @homeForYouBecause.
  ///
  /// In es, this message translates to:
  /// **'Porque escuchas {names}'**
  String homeForYouBecause(String names);

  /// No description provided for @homeForYouError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron buscar recomendaciones. Revisa tu conexión.'**
  String get homeForYouError;

  /// No description provided for @homeForYouLoading.
  ///
  /// In es, this message translates to:
  /// **'Buscando canciones para ti…'**
  String get homeForYouLoading;

  /// No description provided for @homeForYouTopPlayed.
  ///
  /// In es, this message translates to:
  /// **'Según lo que más escuchas'**
  String get homeForYouTopPlayed;

  /// No description provided for @homeGenreSpanishRock.
  ///
  /// In es, this message translates to:
  /// **'Rock en español'**
  String get homeGenreSpanishRock;

  /// Saludo de la hora (greeting) con el nombre del usuario.
  ///
  /// In es, this message translates to:
  /// **'{greeting}, {name}'**
  String homeGreetingName(String greeting, String name);

  /// Final de una lista: "A, B y C".
  ///
  /// In es, this message translates to:
  /// **'{first} y {last}'**
  String homeListAnd(String first, String last);

  /// No description provided for @homeMixesHint.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Escucha 1 canción más (al menos 30 s), descárgala o dale Me gusta para tu primer mix.} other{Escucha {count} canciones más (al menos 30 s cada una), descárgalas o dales Me gusta para tu primer mix.}}'**
  String homeMixesHint(int count);

  /// No description provided for @homeOtherRecommendations.
  ///
  /// In es, this message translates to:
  /// **'Otras recomendaciones'**
  String get homeOtherRecommendations;

  /// No description provided for @homePlayAll.
  ///
  /// In es, this message translates to:
  /// **'Reproducir todo'**
  String get homePlayAll;

  /// No description provided for @homeRecentSearches.
  ///
  /// In es, this message translates to:
  /// **'Búsquedas recientes'**
  String get homeRecentSearches;

  /// No description provided for @homeRecentlyPlayed.
  ///
  /// In es, this message translates to:
  /// **'Escuchadas hace poco'**
  String get homeRecentlyPlayed;

  /// No description provided for @homeYourMixes.
  ///
  /// In es, this message translates to:
  /// **'Tus mixes'**
  String get homeYourMixes;

  /// No description provided for @karaokeExit.
  ///
  /// In es, this message translates to:
  /// **'Salir del karaoke'**
  String get karaokeExit;

  /// No description provided for @karaokeMode.
  ///
  /// In es, this message translates to:
  /// **'Modo karaoke'**
  String get karaokeMode;

  /// No description provided for @karaokeNothingPlaying.
  ///
  /// In es, this message translates to:
  /// **'Nada sonando'**
  String get karaokeNothingPlaying;

  /// No description provided for @languageSystem.
  ///
  /// In es, this message translates to:
  /// **'Idioma del celular'**
  String get languageSystem;

  /// No description provided for @languageTitle.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get languageTitle;

  /// No description provided for @legalAccept.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get legalAccept;

  /// No description provided for @legalPoint1.
  ///
  /// In es, this message translates to:
  /// **'BunkerAudio es un proyecto personal y educativo, sin fines de lucro. No tiene anuncios, no cobra nada y no recoge tus datos.'**
  String get legalPoint1;

  /// No description provided for @legalPoint2.
  ///
  /// In es, this message translates to:
  /// **'Respeta los derechos de autor de artistas y sellos. No descargues ni compartas contenido protegido sin permiso.'**
  String get legalPoint2;

  /// No description provided for @legalPoint3.
  ///
  /// In es, this message translates to:
  /// **'Respeta los Términos de servicio de YouTube. Eres responsable del uso que le des a la app.'**
  String get legalPoint3;

  /// No description provided for @legalPoint4.
  ///
  /// In es, this message translates to:
  /// **'Las letras provienen de LRCLIB y pertenecen a sus autores; solo se muestran para uso personal.'**
  String get legalPoint4;

  /// No description provided for @legalPoint5.
  ///
  /// In es, this message translates to:
  /// **'No está afiliado, patrocinado ni respaldado por YouTube ni Google.'**
  String get legalPoint5;

  /// No description provided for @legalTitle.
  ///
  /// In es, this message translates to:
  /// **'Antes de empezar'**
  String get legalTitle;

  /// No description provided for @libAllowAccess.
  ///
  /// In es, this message translates to:
  /// **'Permitir acceso'**
  String get libAllowAccess;

  /// No description provided for @libDownloadingCount.
  ///
  /// In es, this message translates to:
  /// **'Descargando {count}…'**
  String libDownloadingCount(int count);

  /// No description provided for @libListSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Lista · {songs}'**
  String libListSubtitle(String songs);

  /// No description provided for @libListsEmpty.
  ///
  /// In es, this message translates to:
  /// **'Crea una lista con \"Nueva\" o desde el menú ⋮ de cualquier canción.'**
  String get libListsEmpty;

  /// No description provided for @libNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva'**
  String get libNew;

  /// No description provided for @libFolders.
  ///
  /// In es, this message translates to:
  /// **'Carpetas'**
  String get libFolders;

  /// No description provided for @collFolder.
  ///
  /// In es, this message translates to:
  /// **'Carpeta'**
  String get collFolder;

  /// No description provided for @libOnPhone.
  ///
  /// In es, this message translates to:
  /// **'En tu celular'**
  String get libOnPhone;

  /// No description provided for @libOpenSettings.
  ///
  /// In es, this message translates to:
  /// **'Abrir ajustes'**
  String get libOpenSettings;

  /// No description provided for @libPermBlocked.
  ///
  /// In es, this message translates to:
  /// **'Android bloqueó el permiso. Abre los ajustes de la app, entra a Permisos y activa \"Música y audio\".'**
  String get libPermBlocked;

  /// No description provided for @libPermText.
  ///
  /// In es, this message translates to:
  /// **'BunkerAudio necesita permiso para leer tus archivos de audio. Solo los lee para reproducirlos: no los sube a ningún lado ni los modifica.'**
  String get libPermText;

  /// No description provided for @libPermTitle.
  ///
  /// In es, this message translates to:
  /// **'Escucha la música de tu celular'**
  String get libPermTitle;

  /// No description provided for @libPhoneEmptyText.
  ///
  /// In es, this message translates to:
  /// **'Aquí aparecen tus MP3, M4A, FLAC… y las canciones que descargues con BunkerAudio.'**
  String get libPhoneEmptyText;

  /// No description provided for @libPhoneEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'No hay música en el celular'**
  String get libPhoneEmptyTitle;

  /// No description provided for @libPhoneReadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer la música: {error}'**
  String libPhoneReadError(String error);

  /// No description provided for @libPhoneSummary.
  ///
  /// In es, this message translates to:
  /// **'{local} del celular · {downloaded} descargadas con BunkerAudio'**
  String libPhoneSummary(String local, String downloaded);

  /// No description provided for @libRescan.
  ///
  /// In es, this message translates to:
  /// **'Volver a buscar música'**
  String get libRescan;

  /// No description provided for @libTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu biblioteca'**
  String get libTitle;

  /// No description provided for @libYourLists.
  ///
  /// In es, this message translates to:
  /// **'Tus listas'**
  String get libYourLists;

  /// No description provided for @lyricsAdjustSync.
  ///
  /// In es, this message translates to:
  /// **'Ajustar sincronía'**
  String get lyricsAdjustSync;

  /// No description provided for @lyricsAdvanceButton.
  ///
  /// In es, this message translates to:
  /// **'Adelantar 0,5 s'**
  String get lyricsAdvanceButton;

  /// No description provided for @lyricsAdvanced.
  ///
  /// In es, this message translates to:
  /// **'Letra adelantada {seconds} s'**
  String lyricsAdvanced(String seconds);

  /// Separador decimal para los segundos de la sincronía.
  ///
  /// In es, this message translates to:
  /// **','**
  String get lyricsDecimalSeparator;

  /// No description provided for @lyricsDelayButton.
  ///
  /// In es, this message translates to:
  /// **'Atrasar 0,5 s'**
  String get lyricsDelayButton;

  /// No description provided for @lyricsDelayed.
  ///
  /// In es, this message translates to:
  /// **'Letra atrasada {seconds} s'**
  String lyricsDelayed(String seconds);

  /// No description provided for @lyricsDisabled.
  ///
  /// In es, this message translates to:
  /// **'La búsqueda de letras está apagada. Puedes activarla en Ajustes.'**
  String get lyricsDisabled;

  /// No description provided for @lyricsFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo buscar la letra.'**
  String get lyricsFailed;

  /// No description provided for @lyricsFetchAgain.
  ///
  /// In es, this message translates to:
  /// **'Buscar la letra de nuevo'**
  String get lyricsFetchAgain;

  /// No description provided for @lyricsFieldArtist.
  ///
  /// In es, this message translates to:
  /// **'Artista (opcional)'**
  String get lyricsFieldArtist;

  /// No description provided for @lyricsFieldTitle.
  ///
  /// In es, this message translates to:
  /// **'Título'**
  String get lyricsFieldTitle;

  /// No description provided for @lyricsGoSettings.
  ///
  /// In es, this message translates to:
  /// **'Ir a Ajustes'**
  String get lyricsGoSettings;

  /// No description provided for @lyricsInstrumental.
  ///
  /// In es, this message translates to:
  /// **'Es una canción instrumental: no tiene letra.'**
  String get lyricsInstrumental;

  /// No description provided for @lyricsKindInstrumental.
  ///
  /// In es, this message translates to:
  /// **'Instrumental'**
  String get lyricsKindInstrumental;

  /// No description provided for @lyricsKindPlain.
  ///
  /// In es, this message translates to:
  /// **'Solo texto'**
  String get lyricsKindPlain;

  /// No description provided for @lyricsKindSynced.
  ///
  /// In es, this message translates to:
  /// **'Sincronizada'**
  String get lyricsKindSynced;

  /// No description provided for @lyricsManualError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo buscar en LRCLIB. Revisa tu conexión.'**
  String get lyricsManualError;

  /// No description provided for @lyricsManualHelp.
  ///
  /// In es, this message translates to:
  /// **'Corrige el título o el artista y elige la letra correcta. Se recordará para esta canción.'**
  String get lyricsManualHelp;

  /// No description provided for @lyricsMinusTenth.
  ///
  /// In es, this message translates to:
  /// **'−0,1 s'**
  String get lyricsMinusTenth;

  /// No description provided for @lyricsNoResults.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados. Prueba con menos palabras o sin el artista.'**
  String get lyricsNoResults;

  /// No description provided for @lyricsNoSong.
  ///
  /// In es, this message translates to:
  /// **'Pon una canción para ver su letra.'**
  String get lyricsNoSong;

  /// No description provided for @lyricsNone.
  ///
  /// In es, this message translates to:
  /// **'No encontramos la letra de esta canción.'**
  String get lyricsNone;

  /// No description provided for @lyricsOffline.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión a internet. La letra se buscará cuando vuelva la conexión.'**
  String get lyricsOffline;

  /// No description provided for @lyricsOriginal.
  ///
  /// In es, this message translates to:
  /// **'Original'**
  String get lyricsOriginal;

  /// No description provided for @lyricsPlusTenth.
  ///
  /// In es, this message translates to:
  /// **'+0,1 s'**
  String get lyricsPlusTenth;

  /// No description provided for @lyricsSameDuration.
  ///
  /// In es, this message translates to:
  /// **'misma duración'**
  String get lyricsSameDuration;

  /// No description provided for @lyricsSaved.
  ///
  /// In es, this message translates to:
  /// **'Letra guardada para esta canción'**
  String get lyricsSaved;

  /// No description provided for @lyricsSearchAgain.
  ///
  /// In es, this message translates to:
  /// **'Buscar de nuevo'**
  String get lyricsSearchAgain;

  /// No description provided for @lyricsSearchLrclib.
  ///
  /// In es, this message translates to:
  /// **'Buscar en LRCLIB'**
  String get lyricsSearchLrclib;

  /// No description provided for @lyricsSearchManual.
  ///
  /// In es, this message translates to:
  /// **'Buscar letra'**
  String get lyricsSearchManual;

  /// No description provided for @lyricsSearching.
  ///
  /// In es, this message translates to:
  /// **'Buscando la letra…'**
  String get lyricsSearching;

  /// No description provided for @lyricsSearchingShort.
  ///
  /// In es, this message translates to:
  /// **'Buscando…'**
  String get lyricsSearchingShort;

  /// No description provided for @lyricsSource.
  ///
  /// In es, this message translates to:
  /// **'Letra: LRCLIB'**
  String get lyricsSource;

  /// No description provided for @lyricsSyncHelp.
  ///
  /// In es, this message translates to:
  /// **'Si la letra sale antes o después de lo que se canta, muévela. Se guarda para esta canción.'**
  String get lyricsSyncHelp;

  /// No description provided for @lyricsSyncOriginal.
  ///
  /// In es, this message translates to:
  /// **'Sincronía original'**
  String get lyricsSyncOriginal;

  /// No description provided for @lyricsTitle.
  ///
  /// In es, this message translates to:
  /// **'Letra'**
  String get lyricsTitle;

  /// No description provided for @lyricsUnavailable.
  ///
  /// In es, this message translates to:
  /// **'El servicio de letras no responde ahora. Prueba otra vez en un rato.'**
  String get lyricsUnavailable;

  /// No description provided for @lyricsUnsynced.
  ///
  /// In es, this message translates to:
  /// **'Letra sin sincronizar'**
  String get lyricsUnsynced;

  /// No description provided for @lyricsWrong.
  ///
  /// In es, this message translates to:
  /// **'¿Letra equivocada? Buscar a mano'**
  String get lyricsWrong;

  /// No description provided for @mixArtistSubtitle.
  ///
  /// In es, this message translates to:
  /// **'{name} y más'**
  String mixArtistSubtitle(String name);

  /// No description provided for @mixArtistTitle.
  ///
  /// In es, this message translates to:
  /// **'Mix de {name}'**
  String mixArtistTitle(String name);

  /// No description provided for @mixDailySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Cambia cada día · {day}/{month}'**
  String mixDailySubtitle(String day, String month);

  /// No description provided for @mixDailyTitle.
  ///
  /// In es, this message translates to:
  /// **'Mix diario'**
  String get mixDailyTitle;

  /// No description provided for @mixGenreSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Tu música de {genre}'**
  String mixGenreSubtitle(String genre);

  /// No description provided for @mixGenreTitle.
  ///
  /// In es, this message translates to:
  /// **'Mix de {genre}'**
  String mixGenreTitle(String genre);

  /// No description provided for @mixMonthSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Tus últimos 30 días'**
  String get mixMonthSubtitle;

  /// No description provided for @mixMonthTitle.
  ///
  /// In es, this message translates to:
  /// **'Lo más escuchado del mes'**
  String get mixMonthTitle;

  /// No description provided for @mixTopSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Las que más has escuchado'**
  String get mixTopSubtitle;

  /// No description provided for @mixTopTitle.
  ///
  /// In es, this message translates to:
  /// **'Tus favoritas de siempre'**
  String get mixTopTitle;

  /// No description provided for @playAddToPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Añadir a lista'**
  String get playAddToPlaylist;

  /// No description provided for @playFavoriteStation.
  ///
  /// In es, this message translates to:
  /// **'Emisora favorita'**
  String get playFavoriteStation;

  /// No description provided for @playLive.
  ///
  /// In es, this message translates to:
  /// **'EN VIVO'**
  String get playLive;

  /// No description provided for @playLiveRadio.
  ///
  /// In es, this message translates to:
  /// **'RADIO EN VIVO'**
  String get playLiveRadio;

  /// No description provided for @playShowSong.
  ///
  /// In es, this message translates to:
  /// **'Canción'**
  String get playShowSong;

  /// No description provided for @playShowVideo.
  ///
  /// In es, this message translates to:
  /// **'Video'**
  String get playShowVideo;

  /// No description provided for @playVideoFullscreen.
  ///
  /// In es, this message translates to:
  /// **'Pantalla completa'**
  String get playVideoFullscreen;

  /// No description provided for @playVideoExit.
  ///
  /// In es, this message translates to:
  /// **'Salir de pantalla completa'**
  String get playVideoExit;

  /// No description provided for @playVideoNone.
  ///
  /// In es, this message translates to:
  /// **'Esta canción no tiene video'**
  String get playVideoNone;

  /// No description provided for @playVideoFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el video. Toca para reintentar.'**
  String get playVideoFailed;

  /// No description provided for @playMore.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get playMore;

  /// No description provided for @playNext.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get playNext;

  /// No description provided for @playNextStation.
  ///
  /// In es, this message translates to:
  /// **'Emisora siguiente'**
  String get playNextStation;

  /// No description provided for @playNowPlayingUpper.
  ///
  /// In es, this message translates to:
  /// **'REPRODUCIENDO'**
  String get playNowPlayingUpper;

  /// No description provided for @playPause.
  ///
  /// In es, this message translates to:
  /// **'Pausar'**
  String get playPause;

  /// No description provided for @playPrevStation.
  ///
  /// In es, this message translates to:
  /// **'Emisora anterior'**
  String get playPrevStation;

  /// No description provided for @playPrevious.
  ///
  /// In es, this message translates to:
  /// **'Anterior'**
  String get playPrevious;

  /// No description provided for @playRepeatAll.
  ///
  /// In es, this message translates to:
  /// **'Repetir: todas'**
  String get playRepeatAll;

  /// No description provided for @playRepeatOff.
  ///
  /// In es, this message translates to:
  /// **'Repetir: no'**
  String get playRepeatOff;

  /// No description provided for @playRepeatOne.
  ///
  /// In es, this message translates to:
  /// **'Repetir: una'**
  String get playRepeatOne;

  /// No description provided for @playShuffleOff.
  ///
  /// In es, this message translates to:
  /// **'Aleatorio: no'**
  String get playShuffleOff;

  /// No description provided for @playShuffleOn.
  ///
  /// In es, this message translates to:
  /// **'Aleatorio: sí'**
  String get playShuffleOn;

  /// No description provided for @playUnfavoriteStation.
  ///
  /// In es, this message translates to:
  /// **'Quitar de emisoras favoritas'**
  String get playUnfavoriteStation;

  /// No description provided for @playerFavoriteStation.
  ///
  /// In es, this message translates to:
  /// **'Emisora favorita'**
  String get playerFavoriteStation;

  /// No description provided for @playerInterrupted.
  ///
  /// In es, this message translates to:
  /// **'Se interrumpió \"{title}\". Revisa tu conexión.'**
  String playerInterrupted(String title);

  /// No description provided for @playerLike.
  ///
  /// In es, this message translates to:
  /// **'Me gusta'**
  String get playerLike;

  /// No description provided for @playerLocalMissing.
  ///
  /// In es, this message translates to:
  /// **'\"{title}\" ya no está en el celular.'**
  String playerLocalMissing(String title);

  /// No description provided for @playerPlayError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo reproducir \"{title}\": {error}'**
  String playerPlayError(String title, String error);

  /// No description provided for @playerRadioCut.
  ///
  /// In es, this message translates to:
  /// **'Se cortó la radio. Revisa tu conexión.'**
  String get playerRadioCut;

  /// No description provided for @playerStationError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar con \"{name}\". Prueba otra emisora.'**
  String playerStationError(String name);

  /// No description provided for @playerUnfavoriteStation.
  ///
  /// In es, this message translates to:
  /// **'Quitar de emisoras favoritas'**
  String get playerUnfavoriteStation;

  /// No description provided for @playerUnlike.
  ///
  /// In es, this message translates to:
  /// **'Quitar de Tus me gusta'**
  String get playerUnlike;

  /// No description provided for @playlistAddTitle.
  ///
  /// In es, this message translates to:
  /// **'Añadir a una lista'**
  String get playlistAddTitle;

  /// No description provided for @playlistAdded.
  ///
  /// In es, this message translates to:
  /// **'Añadida a \"{name}\"'**
  String playlistAdded(String name);

  /// No description provided for @playlistAddedMany.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Se añadió 1 canción a \"{name}\"} other{Se añadieron {count} canciones a \"{name}\"}}'**
  String playlistAddedMany(int count, String name);

  /// No description provided for @playlistAlreadyIn.
  ///
  /// In es, this message translates to:
  /// **'Ya estaba en \"{name}\"'**
  String playlistAlreadyIn(String name);

  /// No description provided for @playlistDeleteAction.
  ///
  /// In es, this message translates to:
  /// **'Borrar'**
  String get playlistDeleteAction;

  /// No description provided for @playlistDeleteText.
  ///
  /// In es, this message translates to:
  /// **'¿Borrar \"{name}\"? Las canciones no se borran de tu biblioteca ni de Descargas.'**
  String playlistDeleteText(String name);

  /// No description provided for @playlistDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'Borrar lista'**
  String get playlistDeleteTitle;

  /// No description provided for @playlistEmptyText.
  ///
  /// In es, this message translates to:
  /// **'Busca una canción, abre su menú ⋮ y elige \"Añadir a una lista\".'**
  String get playlistEmptyText;

  /// No description provided for @playlistEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Lista vacía'**
  String get playlistEmptyTitle;

  /// No description provided for @playlistGone.
  ///
  /// In es, this message translates to:
  /// **'Esta lista ya no existe'**
  String get playlistGone;

  /// No description provided for @playlistKind.
  ///
  /// In es, this message translates to:
  /// **'Lista'**
  String get playlistKind;

  /// No description provided for @playlistNameHint.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get playlistNameHint;

  /// No description provided for @playlistNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva lista'**
  String get playlistNew;

  /// No description provided for @playlistOptions.
  ///
  /// In es, this message translates to:
  /// **'Opciones de la lista'**
  String get playlistOptions;

  /// No description provided for @playlistRemoveGenre.
  ///
  /// In es, this message translates to:
  /// **'Quitar género'**
  String get playlistRemoveGenre;

  /// No description provided for @playlistRemoved.
  ///
  /// In es, this message translates to:
  /// **'Quitada: {title}'**
  String playlistRemoved(String title);

  /// No description provided for @playlistRename.
  ///
  /// In es, this message translates to:
  /// **'Renombrar'**
  String get playlistRename;

  /// No description provided for @playlistRenameTitle.
  ///
  /// In es, this message translates to:
  /// **'Renombrar lista'**
  String get playlistRenameTitle;

  /// No description provided for @playlistReorderHint.
  ///
  /// In es, this message translates to:
  /// **'Mantén presionado ≡ para cambiar el orden. Desliza para quitar.'**
  String get playlistReorderHint;

  /// No description provided for @playlistUndo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get playlistUndo;

  /// No description provided for @queueAutoplayHeader.
  ///
  /// In es, this message translates to:
  /// **'Reproducción automática: parecidas'**
  String get queueAutoplayHeader;

  /// No description provided for @queueAutoplayOff.
  ///
  /// In es, this message translates to:
  /// **'La reproducción automática está apagada (Ajustes).'**
  String get queueAutoplayOff;

  /// No description provided for @queueAutoplayOn.
  ///
  /// In es, this message translates to:
  /// **'Cuando se acabe, seguirá con canciones parecidas (reproducción automática).'**
  String get queueAutoplayOn;

  /// No description provided for @queueRadioFills.
  ///
  /// In es, this message translates to:
  /// **'{name} · se llena sola'**
  String queueRadioFills(String name);

  /// No description provided for @queueTitle.
  ///
  /// In es, this message translates to:
  /// **'A continuación'**
  String get queueTitle;

  /// No description provided for @radioAddFavorite.
  ///
  /// In es, this message translates to:
  /// **'Emisora favorita'**
  String get radioAddFavorite;

  /// No description provided for @radioArtistNoSongs.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron canciones de {name}.'**
  String radioArtistNoSongs(String name);

  /// No description provided for @radioClear.
  ///
  /// In es, this message translates to:
  /// **'Borrar'**
  String get radioClear;

  /// No description provided for @radioCountry.
  ///
  /// In es, this message translates to:
  /// **'País'**
  String get radioCountry;

  /// No description provided for @radioEmptyHint.
  ///
  /// In es, this message translates to:
  /// **'Toca una emisora para escucharla. Con el corazón ♡ la guardas en tus favoritas.'**
  String get radioEmptyHint;

  /// No description provided for @radioFavorites.
  ///
  /// In es, this message translates to:
  /// **'Emisoras favoritas'**
  String get radioFavorites;

  /// No description provided for @radioGenre80s.
  ///
  /// In es, this message translates to:
  /// **'Años 80'**
  String get radioGenre80s;

  /// No description provided for @radioGenre90s.
  ///
  /// In es, this message translates to:
  /// **'Años 90'**
  String get radioGenre90s;

  /// No description provided for @radioGenreBallads.
  ///
  /// In es, this message translates to:
  /// **'Baladas'**
  String get radioGenreBallads;

  /// No description provided for @radioGenreChristian.
  ///
  /// In es, this message translates to:
  /// **'Cristiana'**
  String get radioGenreChristian;

  /// No description provided for @radioGenreClassicRock.
  ///
  /// In es, this message translates to:
  /// **'Rock clásico'**
  String get radioGenreClassicRock;

  /// No description provided for @radioGenreClassical.
  ///
  /// In es, this message translates to:
  /// **'Clásica'**
  String get radioGenreClassical;

  /// No description provided for @radioGenreElectronic.
  ///
  /// In es, this message translates to:
  /// **'Electrónica'**
  String get radioGenreElectronic;

  /// No description provided for @radioGenreNews.
  ///
  /// In es, this message translates to:
  /// **'Noticias'**
  String get radioGenreNews;

  /// Género colombiano (música popular).
  ///
  /// In es, this message translates to:
  /// **'Popular'**
  String get radioGenrePopular;

  /// No description provided for @radioGenreRancheras.
  ///
  /// In es, this message translates to:
  /// **'Rancheras'**
  String get radioGenreRancheras;

  /// No description provided for @radioGenreReggaeton.
  ///
  /// In es, this message translates to:
  /// **'Reguetón'**
  String get radioGenreReggaeton;

  /// No description provided for @radioGenreSoulRnb.
  ///
  /// In es, this message translates to:
  /// **'Soul y R&B'**
  String get radioGenreSoulRnb;

  /// No description provided for @radioGenreWorldNews.
  ///
  /// In es, this message translates to:
  /// **'Noticias del mundo'**
  String get radioGenreWorldNews;

  /// No description provided for @radioLive.
  ///
  /// In es, this message translates to:
  /// **'Radio en vivo'**
  String get radioLive;

  /// No description provided for @radioLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la radio. Revisa tu conexión.'**
  String get radioLoadError;

  /// No description provided for @radioLoadErrorRetry.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar. Reintentar'**
  String get radioLoadErrorRetry;

  /// No description provided for @radioNoConnection.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión con Radio Browser ({error})'**
  String radioNoConnection(String error);

  /// No description provided for @radioNoCountryStations.
  ///
  /// In es, this message translates to:
  /// **'No hay emisoras para este país.'**
  String get radioNoCountryStations;

  /// No description provided for @radioNoResults.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron emisoras. Prueba en \"Todo el mundo\".'**
  String get radioNoResults;

  /// No description provided for @radioOfName.
  ///
  /// In es, this message translates to:
  /// **'Radio de {name}'**
  String radioOfName(String name);

  /// No description provided for @radioOnlyIn.
  ///
  /// In es, this message translates to:
  /// **'Solo {country}'**
  String radioOnlyIn(String country);

  /// No description provided for @radioPlaying.
  ///
  /// In es, this message translates to:
  /// **'Sonando'**
  String get radioPlaying;

  /// No description provided for @radioPopularIn.
  ///
  /// In es, this message translates to:
  /// **'Populares en {country}'**
  String radioPopularIn(String country);

  /// No description provided for @radioPreparingArtist.
  ///
  /// In es, this message translates to:
  /// **'Preparando la radio de {name}…'**
  String radioPreparingArtist(String name);

  /// No description provided for @radioRecent.
  ///
  /// In es, this message translates to:
  /// **'Escuchadas hace poco'**
  String get radioRecent;

  /// No description provided for @radioRemoveFavorite.
  ///
  /// In es, this message translates to:
  /// **'Quitar de favoritas'**
  String get radioRemoveFavorite;

  /// No description provided for @radioSearchCountry.
  ///
  /// In es, this message translates to:
  /// **'Buscar país'**
  String get radioSearchCountry;

  /// No description provided for @radioSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Emisora o género (salsa, noticias…)'**
  String get radioSearchHint;

  /// No description provided for @radioStart.
  ///
  /// In es, this message translates to:
  /// **'Iniciar radio'**
  String get radioStart;

  /// No description provided for @radioStartArtistSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Sus canciones y otras parecidas, sin fin'**
  String get radioStartArtistSubtitle;

  /// No description provided for @radioStartError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo iniciar la radio: {error}'**
  String radioStartError(String error);

  /// No description provided for @radioStationCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 emisora} other{{count} emisoras}}'**
  String radioStationCount(int count);

  /// No description provided for @radioTrackStarted.
  ///
  /// In es, this message translates to:
  /// **'Radio de \"{title}\": se irá llenando con canciones parecidas'**
  String radioTrackStarted(String title);

  /// No description provided for @radioViewArtist.
  ///
  /// In es, this message translates to:
  /// **'Ver artista'**
  String get radioViewArtist;

  /// No description provided for @radioWorldwide.
  ///
  /// In es, this message translates to:
  /// **'Todo el mundo'**
  String get radioWorldwide;

  /// No description provided for @searchAlbum.
  ///
  /// In es, this message translates to:
  /// **'Álbum'**
  String get searchAlbum;

  /// No description provided for @searchAlbumsOf.
  ///
  /// In es, this message translates to:
  /// **'Álbumes de {name}'**
  String searchAlbumsOf(String name);

  /// No description provided for @searchClear.
  ///
  /// In es, this message translates to:
  /// **'Borrar'**
  String get searchClear;

  /// No description provided for @searchEmptyText.
  ///
  /// In es, this message translates to:
  /// **'Los resultados vienen de YouTube.'**
  String get searchEmptyText;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Busca canciones, artistas o álbumes'**
  String get searchEmptyTitle;

  /// No description provided for @searchEndCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 canción · no hay más resultados} other{{count} canciones · no hay más resultados}}'**
  String searchEndCount(int count);

  /// No description provided for @searchFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo buscar'**
  String get searchFailed;

  /// No description provided for @searchFromYoutube.
  ///
  /// In es, this message translates to:
  /// **'En YouTube'**
  String get searchFromYoutube;

  /// No description provided for @searchHint.
  ///
  /// In es, this message translates to:
  /// **'¿Qué quieres escuchar?'**
  String get searchHint;

  /// No description provided for @searchInYourMusic.
  ///
  /// In es, this message translates to:
  /// **'En tu música'**
  String get searchInYourMusic;

  /// No description provided for @searchLoadMoreFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar más. Reintentar'**
  String get searchLoadMoreFailed;

  /// No description provided for @searchLoadingMore.
  ///
  /// In es, this message translates to:
  /// **'Cargando más canciones…'**
  String get searchLoadingMore;

  /// No description provided for @searchLongVideos.
  ///
  /// In es, this message translates to:
  /// **'Álbumes completos y en vivo (un solo video)'**
  String get searchLongVideos;

  /// No description provided for @searchMineHint.
  ///
  /// In es, this message translates to:
  /// **'Busca en tu música'**
  String get searchMineHint;

  /// No description provided for @searchMineNoneText.
  ///
  /// In es, this message translates to:
  /// **'Prueba con otras palabras o búscala en YouTube.'**
  String get searchMineNoneText;

  /// No description provided for @searchMineNoneTitle.
  ///
  /// In es, this message translates to:
  /// **'No está en tu música'**
  String get searchMineNoneTitle;

  /// No description provided for @searchMineOnYoutube.
  ///
  /// In es, this message translates to:
  /// **'Buscar en YouTube'**
  String get searchMineOnYoutube;

  /// No description provided for @searchMineStartText.
  ///
  /// In es, this message translates to:
  /// **'Música del celular, descargas, me gusta y listas. Al instante y sin internet.'**
  String get searchMineStartText;

  /// No description provided for @searchMineStartTitle.
  ///
  /// In es, this message translates to:
  /// **'Busca en lo tuyo'**
  String get searchMineStartTitle;

  /// No description provided for @searchMoreOptions.
  ///
  /// In es, this message translates to:
  /// **'Más opciones'**
  String get searchMoreOptions;

  /// No description provided for @searchNoAlbums.
  ///
  /// In es, this message translates to:
  /// **'Sin álbumes'**
  String get searchNoAlbums;

  /// No description provided for @searchNoAlbumsText.
  ///
  /// In es, this message translates to:
  /// **'Busca el nombre de un artista para ver sus álbumes.'**
  String get searchNoAlbumsText;

  /// No description provided for @searchNoArtists.
  ///
  /// In es, this message translates to:
  /// **'Sin artistas'**
  String get searchNoArtists;

  /// No description provided for @searchNoPlaylists.
  ///
  /// In es, this message translates to:
  /// **'Sin listas'**
  String get searchNoPlaylists;

  /// No description provided for @searchNoResults.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados'**
  String get searchNoResults;

  /// No description provided for @searchPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Lista'**
  String get searchPlaylist;

  /// No description provided for @searchRecent.
  ///
  /// In es, this message translates to:
  /// **'Búsquedas recientes'**
  String get searchRecent;

  /// No description provided for @searchRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get searchRemove;

  /// No description provided for @searchScopeAll.
  ///
  /// In es, this message translates to:
  /// **'Todo'**
  String get searchScopeAll;

  /// No description provided for @searchScopeMine.
  ///
  /// In es, this message translates to:
  /// **'Mi música'**
  String get searchScopeMine;

  /// No description provided for @searchScopeYoutube.
  ///
  /// In es, this message translates to:
  /// **'YouTube'**
  String get searchScopeYoutube;

  /// No description provided for @searchSearching.
  ///
  /// In es, this message translates to:
  /// **'Buscando en YouTube…'**
  String get searchSearching;

  /// No description provided for @searchSeeAllMine.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Ver 1 canción} other{Ver las {count}}}'**
  String searchSeeAllMine(int count);

  /// No description provided for @searchSwipeForMore.
  ///
  /// In es, this message translates to:
  /// **'Desliza para ver más'**
  String get searchSwipeForMore;

  /// No description provided for @searchTabAlbums.
  ///
  /// In es, this message translates to:
  /// **'Álbumes'**
  String get searchTabAlbums;

  /// No description provided for @searchTabArtists.
  ///
  /// In es, this message translates to:
  /// **'Artistas'**
  String get searchTabArtists;

  /// No description provided for @searchTabPlaylists.
  ///
  /// In es, this message translates to:
  /// **'Listas'**
  String get searchTabPlaylists;

  /// No description provided for @searchTabSongs.
  ///
  /// In es, this message translates to:
  /// **'Canciones'**
  String get searchTabSongs;

  /// No description provided for @searchTryOtherWords.
  ///
  /// In es, this message translates to:
  /// **'Prueba con otras palabras.'**
  String get searchTryOtherWords;

  /// No description provided for @setAboutSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Versión, licencia y uso responsable'**
  String get setAboutSubtitle;

  /// No description provided for @setAboutTitle.
  ///
  /// In es, this message translates to:
  /// **'Acerca de y aviso legal'**
  String get setAboutTitle;

  /// No description provided for @setAllReady.
  ///
  /// In es, this message translates to:
  /// **'Todo listo'**
  String get setAllReady;

  /// No description provided for @setAutoGenresSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Busca el género de tus canciones en Deezer e iTunes. El que pongas a mano o traiga el archivo se respeta.'**
  String get setAutoGenresSubtitle;

  /// No description provided for @setAutoGenresTitle.
  ///
  /// In es, this message translates to:
  /// **'Géneros automáticos'**
  String get setAutoGenresTitle;

  /// No description provided for @setAutoplaySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Cuando se acaba la cola, sigue con canciones parecidas a la última (como en YouTube). No repite lo que escuchaste en los últimos 7 días.'**
  String get setAutoplaySubtitle;

  /// No description provided for @setAutoplayTitle.
  ///
  /// In es, this message translates to:
  /// **'Reproducción automática'**
  String get setAutoplayTitle;

  /// No description provided for @setBackgroundTitle.
  ///
  /// In es, this message translates to:
  /// **'Fondo'**
  String get setBackgroundTitle;

  /// No description provided for @setBatteryAutostartPending.
  ///
  /// In es, this message translates to:
  /// **'Falta ajustar la batería o el inicio automático'**
  String get setBatteryAutostartPending;

  /// No description provided for @setBatteryPending.
  ///
  /// In es, this message translates to:
  /// **'Falta ajustar la batería'**
  String get setBatteryPending;

  /// No description provided for @setChecking.
  ///
  /// In es, this message translates to:
  /// **'Comprobando…'**
  String get setChecking;

  /// No description provided for @setCoversEmbedDialogBody.
  ///
  /// In es, this message translates to:
  /// **'Las carátulas encontradas en internet se guardarán dentro de cada archivo de música (con FFmpeg), para que también se vean en otros reproductores y en el PC.\n\nEsto modifica tus archivos. Android te pedirá permiso antes de cambiarlos; el audio no se toca.'**
  String get setCoversEmbedDialogBody;

  /// No description provided for @setCoversEmbedDialogTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Guardar carátulas en los archivos?'**
  String get setCoversEmbedDialogTitle;

  /// No description provided for @setCoversEnable.
  ///
  /// In es, this message translates to:
  /// **'Activar'**
  String get setCoversEnable;

  /// No description provided for @setCoversNoneChanged.
  ///
  /// In es, this message translates to:
  /// **'No se modificó ningún archivo.'**
  String get setCoversNoneChanged;

  /// No description provided for @setCoversNonePending.
  ///
  /// In es, this message translates to:
  /// **'No hay carátulas pendientes: se guardarán cuando se encuentren nuevas.'**
  String get setCoversNonePending;

  /// No description provided for @setCoversSaveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron guardar: {error}'**
  String setCoversSaveFailed(String error);

  /// No description provided for @setCoversSaveNow.
  ///
  /// In es, this message translates to:
  /// **'Guardar ahora ({count} pendientes)'**
  String setCoversSaveNow(int count);

  /// No description provided for @setCoversSaved.
  ///
  /// In es, this message translates to:
  /// **'Carátulas guardadas en {ok} archivos.'**
  String setCoversSaved(int ok);

  /// No description provided for @setCoversSavedSomeFailed.
  ///
  /// In es, this message translates to:
  /// **'Carátulas guardadas en {ok} archivos; {failed} no se pudieron (formato no compatible o archivo protegido).'**
  String setCoversSavedSomeFailed(int ok, int failed);

  /// No description provided for @setCoversSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando carátulas…'**
  String get setCoversSaving;

  /// No description provided for @setEmbedCoversSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Las mete dentro de cada canción para verlas también en otros reproductores. Pide confirmación antes de modificar los archivos.'**
  String get setEmbedCoversSubtitle;

  /// No description provided for @setEmbedCoversTitle.
  ///
  /// In es, this message translates to:
  /// **'Guardar carátulas en los archivos'**
  String get setEmbedCoversTitle;

  /// No description provided for @setHeaderBackground.
  ///
  /// In es, this message translates to:
  /// **'Reproducción en segundo plano'**
  String get setHeaderBackground;

  /// No description provided for @setHeaderBackup.
  ///
  /// In es, this message translates to:
  /// **'Copia de seguridad'**
  String get setHeaderBackup;

  /// No description provided for @setHeaderCovers.
  ///
  /// In es, this message translates to:
  /// **'Carátulas de tu música'**
  String get setHeaderCovers;

  /// No description provided for @setHeaderInfo.
  ///
  /// In es, this message translates to:
  /// **'Información'**
  String get setHeaderInfo;

  /// No description provided for @setHeaderLyrics.
  ///
  /// In es, this message translates to:
  /// **'Letras'**
  String get setHeaderLyrics;

  /// No description provided for @setHeaderPerformance.
  ///
  /// In es, this message translates to:
  /// **'Rendimiento'**
  String get setHeaderPerformance;

  /// No description provided for @setHeaderPersonal.
  ///
  /// In es, this message translates to:
  /// **'Personalización'**
  String get setHeaderPersonal;

  /// No description provided for @setHeaderPlayback.
  ///
  /// In es, this message translates to:
  /// **'Reproducción'**
  String get setHeaderPlayback;

  /// No description provided for @setLastTiming.
  ///
  /// In es, this message translates to:
  /// **'Última: {seconds} s'**
  String setLastTiming(String seconds);

  /// No description provided for @setLyricsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Letras sincronizadas de LRCLIB (lrclib.net) para la pantalla de letra y el karaoke. Las ya guardadas se ven aunque esté apagado y sin internet.'**
  String get setLyricsSubtitle;

  /// No description provided for @setLyricsTitle.
  ///
  /// In es, this message translates to:
  /// **'Buscar letras en internet'**
  String get setLyricsTitle;

  /// No description provided for @setNameEmpty.
  ///
  /// In es, this message translates to:
  /// **'Sin nombre: el saludo es solo \"Buenas tardes\"'**
  String get setNameEmpty;

  /// No description provided for @setNameHint.
  ///
  /// In es, this message translates to:
  /// **'Cómo quieres que te saludemos'**
  String get setNameHint;

  /// No description provided for @setNameTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu nombre'**
  String get setNameTitle;

  /// No description provided for @setNoCutsTitle.
  ///
  /// In es, this message translates to:
  /// **'Que la música no se corte'**
  String get setNoCutsTitle;

  /// No description provided for @setNoDataYet.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay datos'**
  String get setNoDataYet;

  /// No description provided for @setOnlineCoversSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Para la música del celular que no trae carátula: se buscan por título y artista (Deezer, iTunes o YouTube) y se guardan para verlas sin internet.'**
  String get setOnlineCoversSubtitle;

  /// No description provided for @setOnlineCoversTitle.
  ///
  /// In es, this message translates to:
  /// **'Buscar carátulas en internet'**
  String get setOnlineCoversTitle;

  /// No description provided for @setPrefetchSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Al buscar, prepara en segundo plano el primer resultado para que empiece antes. Usa un poco más de batería y datos.'**
  String get setPrefetchSubtitle;

  /// No description provided for @setPrefetchTitle.
  ///
  /// In es, this message translates to:
  /// **'Precargar el primer resultado'**
  String get setPrefetchTitle;

  /// No description provided for @setStartTimes.
  ///
  /// In es, this message translates to:
  /// **'Tiempos de inicio'**
  String get setStartTimes;

  /// No description provided for @setTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get setTitle;

  /// No description provided for @setYtInfo.
  ///
  /// In es, this message translates to:
  /// **'YouTube cambia seguido. Si algo deja de sonar, actualiza.\nÚltima comprobación: {when}'**
  String setYtInfo(String when);

  /// No description provided for @setYtNever.
  ///
  /// In es, this message translates to:
  /// **'nunca'**
  String get setYtNever;

  /// No description provided for @setYtUpdate.
  ///
  /// In es, this message translates to:
  /// **'Actualizar YouTube (yt-dlp)'**
  String get setYtUpdate;

  /// No description provided for @setYtUpdateFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo actualizar: {error}'**
  String setYtUpdateFailed(String error);

  /// No description provided for @setYtUpdating.
  ///
  /// In es, this message translates to:
  /// **'Actualizando…'**
  String get setYtUpdating;

  /// No description provided for @shellAdjust.
  ///
  /// In es, this message translates to:
  /// **'Ajustar'**
  String get shellAdjust;

  /// No description provided for @shellBatteryText.
  ///
  /// In es, this message translates to:
  /// **'HyperOS puede cerrar BunkerAudio para ahorrar batería y cortar la música. Ajústalo en 1 minuto para que eso no pase.'**
  String get shellBatteryText;

  /// No description provided for @shellBatteryTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Escuchas con la pantalla apagada?'**
  String get shellBatteryTitle;

  /// No description provided for @shellHome.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get shellHome;

  /// No description provided for @shellLibrary.
  ///
  /// In es, this message translates to:
  /// **'Biblioteca'**
  String get shellLibrary;

  /// No description provided for @shellNotNow.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get shellNotNow;

  /// No description provided for @shellRadio.
  ///
  /// In es, this message translates to:
  /// **'Radio'**
  String get shellRadio;

  /// No description provided for @shellSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar'**
  String get shellSearch;

  /// No description provided for @shellSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get shellSettings;

  /// No description provided for @sleepEnd.
  ///
  /// In es, this message translates to:
  /// **'Fin'**
  String get sleepEnd;

  /// No description provided for @sleepEndOfTrack.
  ///
  /// In es, this message translates to:
  /// **'Al terminar la canción'**
  String get sleepEndOfTrack;

  /// No description provided for @sleepMinutes.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 minuto} other{{count} minutos}}'**
  String sleepMinutes(int count);

  /// No description provided for @sleepOff.
  ///
  /// In es, this message translates to:
  /// **'Temporizador apagado'**
  String get sleepOff;

  /// No description provided for @sleepPausesAtEnd.
  ///
  /// In es, this message translates to:
  /// **'La música se pausará al terminar la canción'**
  String get sleepPausesAtEnd;

  /// No description provided for @sleepPausesIn.
  ///
  /// In es, this message translates to:
  /// **'La música se pausará en {minutes} min'**
  String sleepPausesIn(int minutes);

  /// No description provided for @sleepSubtitle.
  ///
  /// In es, this message translates to:
  /// **'El volumen baja poco a poco en los últimos 30 segundos y luego se pausa.'**
  String get sleepSubtitle;

  /// No description provided for @sleepTitle.
  ///
  /// In es, this message translates to:
  /// **'Temporizador para dormir'**
  String get sleepTitle;

  /// No description provided for @sleepTooltipEnd.
  ///
  /// In es, this message translates to:
  /// **'Se pausará al terminar la canción'**
  String get sleepTooltipEnd;

  /// No description provided for @sleepTooltipIn.
  ///
  /// In es, this message translates to:
  /// **'Se pausará en {time}'**
  String sleepTooltipIn(String time);

  /// No description provided for @sleepTurnOff.
  ///
  /// In es, this message translates to:
  /// **'Apagar temporizador'**
  String get sleepTurnOff;

  /// No description provided for @trackAddToPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Añadir a una lista'**
  String get trackAddToPlaylist;

  /// No description provided for @trackAddToQueue.
  ///
  /// In es, this message translates to:
  /// **'Añadir a la cola'**
  String get trackAddToQueue;

  /// No description provided for @trackAddToQueueDone.
  ///
  /// In es, this message translates to:
  /// **'Añadida al final de la cola'**
  String get trackAddToQueueDone;

  /// No description provided for @trackArtistRadio.
  ///
  /// In es, this message translates to:
  /// **'Radio de {artist}'**
  String trackArtistRadio(String artist);

  /// No description provided for @trackCancelDownload.
  ///
  /// In es, this message translates to:
  /// **'Cancelar descarga'**
  String get trackCancelDownload;

  /// No description provided for @trackDeleteDownload.
  ///
  /// In es, this message translates to:
  /// **'Borrar descarga'**
  String get trackDeleteDownload;

  /// No description provided for @trackDeleteDownloadHint.
  ///
  /// In es, this message translates to:
  /// **'Seguirá sonando por internet'**
  String get trackDeleteDownloadHint;

  /// No description provided for @trackDownload.
  ///
  /// In es, this message translates to:
  /// **'Descargar'**
  String get trackDownload;

  /// No description provided for @trackDownloadDeleted.
  ///
  /// In es, this message translates to:
  /// **'Descarga borrada'**
  String get trackDownloadDeleted;

  /// No description provided for @trackDownloadError.
  ///
  /// In es, this message translates to:
  /// **'Error'**
  String get trackDownloadError;

  /// No description provided for @trackDownloaded.
  ///
  /// In es, this message translates to:
  /// **'Descargada'**
  String get trackDownloaded;

  /// No description provided for @trackDownloading.
  ///
  /// In es, this message translates to:
  /// **'Descargando \"{title}\"'**
  String trackDownloading(String title);

  /// No description provided for @trackGenre.
  ///
  /// In es, this message translates to:
  /// **'Género'**
  String get trackGenre;

  /// No description provided for @trackLabelFullAlbum.
  ///
  /// In es, this message translates to:
  /// **'Álbum completo'**
  String get trackLabelFullAlbum;

  /// No description provided for @trackLabelLive.
  ///
  /// In es, this message translates to:
  /// **'En vivo'**
  String get trackLabelLive;

  /// No description provided for @trackLike.
  ///
  /// In es, this message translates to:
  /// **'Me gusta'**
  String get trackLike;

  /// No description provided for @trackLiked.
  ///
  /// In es, this message translates to:
  /// **'Añadida a Tus me gusta'**
  String get trackLiked;

  /// No description provided for @trackMoreFrom.
  ///
  /// In es, this message translates to:
  /// **'Buscar más de {artist}'**
  String trackMoreFrom(String artist);

  /// No description provided for @trackMoreOptions.
  ///
  /// In es, this message translates to:
  /// **'Más opciones'**
  String get trackMoreOptions;

  /// No description provided for @trackNoGenre.
  ///
  /// In es, this message translates to:
  /// **'Sin género'**
  String get trackNoGenre;

  /// No description provided for @trackPlayNext.
  ///
  /// In es, this message translates to:
  /// **'Reproducir después'**
  String get trackPlayNext;

  /// No description provided for @trackPlayNextDone.
  ///
  /// In es, this message translates to:
  /// **'Sonará después de la actual'**
  String get trackPlayNextDone;

  /// No description provided for @trackPreparing.
  ///
  /// In es, this message translates to:
  /// **'Preparando'**
  String get trackPreparing;

  /// No description provided for @trackPreparingAudio.
  ///
  /// In es, this message translates to:
  /// **'Preparando audio… {seconds} s'**
  String trackPreparingAudio(int seconds);

  /// No description provided for @trackUpdatingEngine.
  ///
  /// In es, this message translates to:
  /// **'Actualizando motor de YouTube…'**
  String get trackUpdatingEngine;

  /// No description provided for @trackQueued.
  ///
  /// In es, this message translates to:
  /// **'En cola'**
  String get trackQueued;

  /// No description provided for @trackRemoveFromPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Quitar de esta lista'**
  String get trackRemoveFromPlaylist;

  /// No description provided for @trackRetryDownload.
  ///
  /// In es, this message translates to:
  /// **'Reintentar descarga'**
  String get trackRetryDownload;

  /// No description provided for @trackSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando'**
  String get trackSaving;

  /// No description provided for @trackStartRadio.
  ///
  /// In es, this message translates to:
  /// **'Iniciar radio'**
  String get trackStartRadio;

  /// No description provided for @trackStartRadioHint.
  ///
  /// In es, this message translates to:
  /// **'Esta canción y otras parecidas, sin fin'**
  String get trackStartRadioHint;

  /// No description provided for @trackUnlike.
  ///
  /// In es, this message translates to:
  /// **'Quitar de Tus me gusta'**
  String get trackUnlike;

  /// No description provided for @trackUnliked.
  ///
  /// In es, this message translates to:
  /// **'Quitada de Tus me gusta'**
  String get trackUnliked;

  /// No description provided for @updateCheck.
  ///
  /// In es, this message translates to:
  /// **'Buscar actualizaciones'**
  String get updateCheck;

  /// No description provided for @updateCheckFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo revisar: {error}'**
  String updateCheckFailed(String error);

  /// No description provided for @updateChecking.
  ///
  /// In es, this message translates to:
  /// **'Buscando…'**
  String get updateChecking;

  /// No description provided for @updateDownloadApk.
  ///
  /// In es, this message translates to:
  /// **'Descargar APK'**
  String get updateDownloadApk;

  /// No description provided for @updateDownloadApkSize.
  ///
  /// In es, this message translates to:
  /// **'Descargar APK ({mb} MB)'**
  String updateDownloadApkSize(int mb);

  /// No description provided for @updateHttpError.
  ///
  /// In es, this message translates to:
  /// **'GitHub respondió {code}. Intenta más tarde.'**
  String updateHttpError(int code);

  /// No description provided for @updateInstallHint.
  ///
  /// In es, this message translates to:
  /// **'Al descargar, abre el APK desde las notificaciones o la carpeta Descargas para instalarlo. Tus me gusta, listas y descargas se conservan.'**
  String get updateInstallHint;

  /// No description provided for @updateLater.
  ///
  /// In es, this message translates to:
  /// **'Más tarde'**
  String get updateLater;

  /// No description provided for @updateNews.
  ///
  /// In es, this message translates to:
  /// **'Novedades'**
  String get updateNews;

  /// No description provided for @updateNoNotes.
  ///
  /// In es, this message translates to:
  /// **'Sin descripción.'**
  String get updateNoNotes;

  /// No description provided for @updateNoReleases.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay versiones publicadas.'**
  String get updateNoReleases;

  /// No description provided for @updateNoRepo.
  ///
  /// In es, this message translates to:
  /// **'Las actualizaciones llegarán cuando se publique el repositorio en GitHub.'**
  String get updateNoRepo;

  /// No description provided for @updateOffline.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión a internet.'**
  String get updateOffline;

  /// No description provided for @updateTimeout.
  ///
  /// In es, this message translates to:
  /// **'GitHub no respondió. Intenta más tarde.'**
  String get updateTimeout;

  /// No description provided for @updateTitle.
  ///
  /// In es, this message translates to:
  /// **'Hay una nueva versión'**
  String get updateTitle;

  /// No description provided for @updateUpToDate.
  ///
  /// In es, this message translates to:
  /// **'Tienes la última versión ({current}).'**
  String updateUpToDate(String current);

  /// No description provided for @updateVersionLine.
  ///
  /// In es, this message translates to:
  /// **'Versión {version} · tienes la {current}'**
  String updateVersionLine(String version, String current);

  /// No description provided for @updateViewGithub.
  ///
  /// In es, this message translates to:
  /// **'Ver en GitHub'**
  String get updateViewGithub;

  /// No description provided for @welcomeLyricsText.
  ///
  /// In es, this message translates to:
  /// **'Letras sincronizadas que avanzan con la canción.'**
  String get welcomeLyricsText;

  /// No description provided for @welcomeLyricsTitle.
  ///
  /// In es, this message translates to:
  /// **'Letras y karaoke'**
  String get welcomeLyricsTitle;

  /// No description provided for @welcomeNameHint.
  ///
  /// In es, this message translates to:
  /// **'Tu nombre (opcional)'**
  String get welcomeNameHint;

  /// No description provided for @welcomeNameLabel.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo quieres que te saludemos?'**
  String get welcomeNameLabel;

  /// No description provided for @welcomeNamePrivacy.
  ///
  /// In es, this message translates to:
  /// **'Tu nombre solo se guarda en este celular.'**
  String get welcomeNamePrivacy;

  /// No description provided for @welcomeRadioText.
  ///
  /// In es, this message translates to:
  /// **'Gira el globo y escucha emisoras en vivo de cualquier ciudad.'**
  String get welcomeRadioText;

  /// No description provided for @welcomeRadioTitle.
  ///
  /// In es, this message translates to:
  /// **'Radio de todo el mundo'**
  String get welcomeRadioTitle;

  /// No description provided for @welcomeStart.
  ///
  /// In es, this message translates to:
  /// **'Empezar'**
  String get welcomeStart;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Gratis, sin anuncios y de código abierto.'**
  String get welcomeSubtitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'Te damos la bienvenida a BunkerAudio'**
  String get welcomeTitle;

  /// No description provided for @welcomeYtText.
  ///
  /// In es, this message translates to:
  /// **'Busca, escucha y descarga para oír sin internet.'**
  String get welcomeYtText;

  /// No description provided for @welcomeYtTitle.
  ///
  /// In es, this message translates to:
  /// **'Música de YouTube'**
  String get welcomeYtTitle;

  /// No description provided for @worldAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get worldAll;

  /// No description provided for @worldByCountry.
  ///
  /// In es, this message translates to:
  /// **'Radios por país'**
  String get worldByCountry;

  /// No description provided for @worldContinentAfrica.
  ///
  /// In es, this message translates to:
  /// **'África'**
  String get worldContinentAfrica;

  /// No description provided for @worldContinentAsia.
  ///
  /// In es, this message translates to:
  /// **'Asia'**
  String get worldContinentAsia;

  /// No description provided for @worldContinentCentralAmerica.
  ///
  /// In es, this message translates to:
  /// **'Centroamérica y el Caribe'**
  String get worldContinentCentralAmerica;

  /// No description provided for @worldContinentEurope.
  ///
  /// In es, this message translates to:
  /// **'Europa'**
  String get worldContinentEurope;

  /// No description provided for @worldContinentNorthAmerica.
  ///
  /// In es, this message translates to:
  /// **'Norteamérica'**
  String get worldContinentNorthAmerica;

  /// No description provided for @worldContinentOceania.
  ///
  /// In es, this message translates to:
  /// **'Oceanía'**
  String get worldContinentOceania;

  /// No description provided for @worldContinentOther.
  ///
  /// In es, this message translates to:
  /// **'Otros'**
  String get worldContinentOther;

  /// No description provided for @worldContinentSouthAmerica.
  ///
  /// In es, this message translates to:
  /// **'Sudamérica'**
  String get worldContinentSouthAmerica;

  /// No description provided for @worldCountries.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 país} other{{count} países}}'**
  String worldCountries(int count);

  /// No description provided for @worldCountriesError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la lista de países.'**
  String get worldCountriesError;

  /// No description provided for @worldMostPlayed.
  ///
  /// In es, this message translates to:
  /// **'Las más escuchadas de {name} ({count})'**
  String worldMostPlayed(String name, int count);

  /// No description provided for @worldNoMatch.
  ///
  /// In es, this message translates to:
  /// **'Ningún país coincide.'**
  String get worldNoMatch;

  /// No description provided for @worldNoStations.
  ///
  /// In es, this message translates to:
  /// **'No hay emisoras de este país.'**
  String get worldNoStations;

  /// No description provided for @worldNowYourCountry.
  ///
  /// In es, this message translates to:
  /// **'{name} es ahora tu país en Radio.'**
  String worldNowYourCountry(String name);

  /// No description provided for @worldRandomStation.
  ///
  /// In es, this message translates to:
  /// **'Emisora al azar'**
  String get worldRandomStation;

  /// No description provided for @worldSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar país ({countries}, {stations})'**
  String worldSearchHint(String countries, String stations);

  /// formatted es el número con separador de miles.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 emisora} other{{formatted} emisoras}}'**
  String worldStations(int count, String formatted);

  /// No description provided for @worldSurprise.
  ///
  /// In es, this message translates to:
  /// **'Sorpréndeme'**
  String get worldSurprise;

  /// No description provided for @worldSurpriseError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo buscar emisoras. Revisa tu conexión.'**
  String get worldSurpriseError;

  /// No description provided for @worldTitle.
  ///
  /// In es, this message translates to:
  /// **'Explorar el mundo'**
  String get worldTitle;

  /// No description provided for @worldUseAsMyCountry.
  ///
  /// In es, this message translates to:
  /// **'Usar como mi país'**
  String get worldUseAsMyCountry;

  /// No description provided for @worldYourCountry.
  ///
  /// In es, this message translates to:
  /// **'Tu país'**
  String get worldYourCountry;

  /// No description provided for @ytAlbumsAndSingles.
  ///
  /// In es, this message translates to:
  /// **'Álbumes y sencillos'**
  String get ytAlbumsAndSingles;

  /// No description provided for @ytAlreadyLatest.
  ///
  /// In es, this message translates to:
  /// **'Ya tienes la última versión'**
  String get ytAlreadyLatest;

  /// No description provided for @ytEmptyPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Lista vacía'**
  String get ytEmptyPlaylist;

  /// No description provided for @ytEmptyPlaylistText.
  ///
  /// In es, this message translates to:
  /// **'Esta lista no tiene canciones disponibles.'**
  String get ytEmptyPlaylistText;

  /// No description provided for @ytErrorNetwork.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión a internet. Revisa tu Wi-Fi o tus datos e intenta de nuevo.'**
  String get ytErrorNetwork;

  /// No description provided for @ytErrorRejected.
  ///
  /// In es, this message translates to:
  /// **'YouTube rechazó la solicitud. Prueba \"Actualizar YouTube (yt-dlp)\" en Ajustes.'**
  String get ytErrorRejected;

  /// No description provided for @ytErrorUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Este video no está disponible.'**
  String get ytErrorUnavailable;

  /// No description provided for @ytPlaylistKind.
  ///
  /// In es, this message translates to:
  /// **'Lista de YouTube'**
  String get ytPlaylistKind;

  /// No description provided for @ytSongs.
  ///
  /// In es, this message translates to:
  /// **'Canciones'**
  String get ytSongs;

  /// No description provided for @ytSourceDownloaded.
  ///
  /// In es, this message translates to:
  /// **'descargada'**
  String get ytSourceDownloaded;

  /// No description provided for @ytSourceMemory.
  ///
  /// In es, this message translates to:
  /// **'guardado'**
  String get ytSourceMemory;

  /// No description provided for @ytSourcePhone.
  ///
  /// In es, this message translates to:
  /// **'del celular'**
  String get ytSourcePhone;

  /// No description provided for @ytSourcePrefetched.
  ///
  /// In es, this message translates to:
  /// **'precargado'**
  String get ytSourcePrefetched;

  /// No description provided for @ytSourcePrefetching.
  ///
  /// In es, this message translates to:
  /// **'precarga en curso'**
  String get ytSourcePrefetching;

  /// No description provided for @ytSourceRadio.
  ///
  /// In es, this message translates to:
  /// **'radio'**
  String get ytSourceRadio;

  /// No description provided for @ytStartRadio.
  ///
  /// In es, this message translates to:
  /// **'Iniciar radio'**
  String get ytStartRadio;

  /// No description provided for @ytUpdateFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo actualizar'**
  String get ytUpdateFailed;

  /// No description provided for @ytUpdatedTo.
  ///
  /// In es, this message translates to:
  /// **'Actualizado a {version}'**
  String ytUpdatedTo(String version);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
