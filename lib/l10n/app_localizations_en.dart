// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get aboutBreBKey => 'Bre-B key (Colombia)';

  @override
  String get aboutCode => 'Code on GitHub';

  @override
  String get aboutCodeSoon => 'Code on GitHub (coming soon)';

  @override
  String get aboutCopyKey => 'Copy key';

  @override
  String get aboutDonateBody =>
      'BunkerAudio is and will stay free, with no ads and no paid features. If you like it and want to support its development, you can buy me a coffee. It\'s completely optional.';

  @override
  String get aboutDonateButton => 'Buy me a coffee';

  @override
  String get aboutDonateTitle => 'Buy me a coffee ☕';

  @override
  String get aboutKeyCopied => 'Key copied';

  @override
  String get aboutKofi => 'Support on Ko-fi';

  @override
  String get aboutLegal => 'Legal notice';

  @override
  String get aboutLibraries => 'Library licenses';

  @override
  String get aboutLicense => 'License';

  @override
  String aboutLicenseText(String author) {
    return '© 2026 $author. Free software under the GNU GPL-3.0 license: you can use, study, modify and share it, as long as the versions you distribute stay GPL-3.0 and include their source code.\n\nUses yt-dlp (Unlicense) through youtubedl-android (GPL-3.0), with Python and QuickJS.';
  }

  @override
  String get aboutMadeBy =>
      'Based on DR Music Free by Código Dan · A modified, free and open-source version';

  @override
  String get aboutTitle => 'About';

  @override
  String aboutVersion(String version) {
    return 'Version $version · Android';
  }

  @override
  String get backupExportSubtitle =>
      'Saves your likes, playlists, history, favorite stations, corrected lyrics and settings to a file. Music files aren\'t included.';

  @override
  String get backupExportTitle => 'Export backup';

  @override
  String backupFileName(String date) {
    return 'bunkeraudio-backup-$date.json';
  }

  @override
  String get backupImport => 'Import';

  @override
  String backupImportBody(String summary) {
    return 'Backup with $summary.\n\nIt replaces your current likes, playlists, history, favorite stations and settings. Songs downloaded on this phone are kept.';
  }

  @override
  String backupImportBodyDated(String date, String summary) {
    return 'Backup from $date with $summary.\n\nIt replaces your current likes, playlists, history, favorite stations and settings. Songs downloaded on this phone are kept.';
  }

  @override
  String backupImportFailed(String error) {
    return 'Couldn\'t import: $error';
  }

  @override
  String get backupImportSubtitle =>
      'Restores everything from an exported file (from this or another phone).';

  @override
  String get backupImportTileTitle => 'Import backup';

  @override
  String get backupImportTitle => 'Import this backup?';

  @override
  String backupImported(String summary) {
    return 'Backup imported: $summary';
  }

  @override
  String get backupNotBackup => 'This file isn\'t a BunkerAudio backup.';

  @override
  String backupSaveFailed(String error) {
    return 'Couldn\'t save the backup: $error';
  }

  @override
  String backupSaved(String summary) {
    return 'Backup saved: $summary';
  }

  @override
  String backupSumLiked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count likes',
      one: '1 like',
    );
    return '$_temp0';
  }

  @override
  String backupSumPlaylists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '1 playlist',
    );
    return '$_temp0';
  }

  @override
  String backupSumPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plays in history',
      one: '1 play in history',
    );
    return '$_temp0';
  }

  @override
  String backupSumStations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favorite stations',
      one: '1 favorite station',
    );
    return '$_temp0';
  }

  @override
  String get backupTooNew =>
      'This backup is from a newer version of the app. Update the app first.';

  @override
  String get batteryAllow => 'Allow';

  @override
  String get batteryAutostartDone => 'I turned it on';

  @override
  String get batteryAutostartText =>
      'Find \"BunkerAudio\" in the list and turn the switch on. Android doesn\'t let us check this, so tick it here once you\'ve done it.';

  @override
  String get batteryAutostartTitle => 'Turn on Autostart';

  @override
  String get batteryDone => 'Done';

  @override
  String get batteryIntro =>
      'With these steps the music keeps playing with the screen off.';

  @override
  String batteryIntroXiaomi(String manufacturer, String model) {
    return 'Your $manufacturer ($model) with HyperOS closes background apps to save battery. With these steps the music keeps playing with the screen off.';
  }

  @override
  String get batteryNotifText =>
      'The music controls show up in the notification and on the lock screen.';

  @override
  String get batteryNotifTitle => 'Allow notifications';

  @override
  String get batteryOpenAutostart => 'Open Autostart';

  @override
  String get batteryRemoveRestriction => 'Remove restriction';

  @override
  String get batteryRestrictText =>
      'Tap \"Remove restriction\" and accept \"Allow\".';

  @override
  String get batteryRestrictTextXiaomi =>
      'Tap \"Remove restriction\" and accept. If the prompt doesn\'t show up, go to \"Battery settings\" and choose \"Unrestricted\".';

  @override
  String get batteryRestrictTitle => 'Battery: Unrestricted';

  @override
  String get batterySettings => 'Battery settings';

  @override
  String get batteryTip =>
      'Extra tip: in Recents, press and hold the BunkerAudio card and tap the lock. That way HyperOS won\'t close it when clearing memory.';

  @override
  String get batteryTitle => 'Uninterrupted music';

  @override
  String get bgAurora => 'Aurora';

  @override
  String get bgBlack => 'Black (saves battery)';

  @override
  String get bgBlue => 'DR blue';

  @override
  String get bgCover => 'Cover colors';

  @override
  String get bgNight => 'Violet night';

  @override
  String get bgPickerHint => 'Applies to the whole app.';

  @override
  String get bgSunset => 'Sunset';

  @override
  String get collAddAllToList => 'Add all to a playlist';

  @override
  String get collAlbum => 'Album';

  @override
  String get collAlbums => 'Albums';

  @override
  String get collAlbumsEmpty =>
      'They fill up with official YouTube Music songs you have liked or downloaded.';

  @override
  String get collAllDownloaded => 'All downloaded';

  @override
  String get collArtist => 'Artist';

  @override
  String get collArtists => 'Artists';

  @override
  String get collArtistsEmpty =>
      'They show up when you like or download songs.';

  @override
  String get collAutoList => 'Automatic playlist';

  @override
  String collDownloadSongs(String songs) {
    return 'Download $songs';
  }

  @override
  String collDownloadingSnack(String songs) {
    return 'Downloading $songs. Check the progress in Downloads.';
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
  String get collEmptyTitle => 'Nothing here yet';

  @override
  String get collGenre => 'Genre';

  @override
  String get collGenreEmptyText =>
      'Open a song\'s ⋮ menu and choose \"Genre\".';

  @override
  String get collGenreEmptyTitle => 'No songs in this genre';

  @override
  String get collGenreRemove => 'Remove from this genre';

  @override
  String get collGenres => 'Genres';

  @override
  String get collLiked => 'Liked songs';

  @override
  String get collLikedEmptyText =>
      'Tap the heart on a song, in \"Now playing\" or in the notification.';

  @override
  String get collLikedEmptyTitle => 'No favorites yet';

  @override
  String get collLikedRemove => 'Remove from Liked songs';

  @override
  String collMixKind(String subtitle) {
    return 'Mix · $subtitle';
  }

  @override
  String get collMoreOptions => 'More options';

  @override
  String get collNewGenre => 'New genre';

  @override
  String get collStartRadio => 'Start radio';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonCreate => 'Create';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonOk => 'OK';

  @override
  String get commonPlay => 'Play';

  @override
  String get commonRename => 'Rename';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonSave => 'Save';

  @override
  String get commonShuffle => 'Shuffle';

  @override
  String commonSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'No songs',
    );
    return '$_temp0';
  }

  @override
  String get commonUnknownArtist => 'Unknown artist';

  @override
  String get coreNotificationChannel => 'Playback';

  @override
  String get coreNotificationChannelDescription =>
      'Controls for the music that\'s playing';

  @override
  String get dlCancelAll => 'Cancel all';

  @override
  String get dlCancelText => 'Cancel all pending downloads?';

  @override
  String get dlCancelTitle => 'Cancel downloads';

  @override
  String get dlClearFailed => 'Remove failed ones';

  @override
  String dlDoneMessage(String title) {
    return 'Downloaded: $title';
  }

  @override
  String get dlDownloaded => 'Downloaded';

  @override
  String get dlEmptyText =>
      'Open a song\'s ⋮ menu and tap \"Download\". They\'re saved as M4A with cover art in the Music/BunkerAudio folder.';

  @override
  String get dlEmptyTitle => 'No downloads yet';

  @override
  String get dlError => 'Error';

  @override
  String dlFailedMessage(String title, String error) {
    return 'Couldn\'t download \"$title\": $error';
  }

  @override
  String get dlFolder => 'Music/BunkerAudio';

  @override
  String dlNotification(int current, int total, String title) {
    return '$current of $total · $title';
  }

  @override
  String get dlOffline => 'Play without internet';

  @override
  String get dlPreparing => 'Preparing (yt-dlp)…';

  @override
  String dlProgress(int percent) {
    return 'Downloading $percent%';
  }

  @override
  String dlQueueHeader(String songs) {
    return 'Downloading · $songs in queue';
  }

  @override
  String get dlQueued => 'Queued';

  @override
  String get dlRemove => 'Remove';

  @override
  String get dlSaving => 'Saving with cover art…';

  @override
  String get dlTitle => 'Downloads';

  @override
  String get dlWithErrors => 'With errors';

  @override
  String get filtAllGenres => 'All genres';

  @override
  String get filtClear => 'Clear filter';

  @override
  String get filtGenreTitle => 'Genre';

  @override
  String get filtHintHere => 'Filter this list';

  @override
  String get filtHintLibrary => 'Filter your library';

  @override
  String get filtNoResultsText => 'No songs match the filter.';

  @override
  String get filtNoResultsTitle => 'No results';

  @override
  String get filtSortArtist => 'Artist';

  @override
  String get filtSortMostPlayed => 'Most played';

  @override
  String get filtSortName => 'Name';

  @override
  String get filtSortOriginal => 'Default';

  @override
  String get filtSortRecent => 'Recent';

  @override
  String get filtSortTitle => 'Sort by';

  @override
  String get fmtGoodAfternoon => 'Good afternoon';

  @override
  String get fmtGoodEvening => 'Good evening';

  @override
  String get fmtGoodMorning => 'Good morning';

  @override
  String globeBannerCount(int stations, int places) {
    return 'Spin the world: $stations stations in $places places';
  }

  @override
  String get globeBannerEmpty =>
      'Spin the world and listen to live stations from any city';

  @override
  String get globeGoToMyCountry => 'Go to my country';

  @override
  String globeHint(int stations, int places) {
    return 'Spin the globe and put a dot in the crosshair, or tap it to listen. $stations stations in $places places.';
  }

  @override
  String get globeListen => 'Listen';

  @override
  String get globeLoadError =>
      'Couldn\'t load the stations. Check your connection.';

  @override
  String get globeLoading => 'Loading stations from around the world…';

  @override
  String get globeNoName => 'Unnamed';

  @override
  String get globePreparing => 'Getting the globe ready…';

  @override
  String get globeTitle => 'Radio globe';

  @override
  String get globeZoomIn => 'Zoom in';

  @override
  String get globeZoomOut => 'Zoom out';

  @override
  String get histClear => 'Clear history';

  @override
  String get histClearText =>
      'All plays and counts will be deleted. Mixes will start from scratch.';

  @override
  String histDate(int day, String month) {
    return '$month $day';
  }

  @override
  String histDateYear(int day, String month, int year) {
    return '$month $day, $year';
  }

  @override
  String get histEmptyText => 'The songs you listen to show up here.';

  @override
  String get histEmptyTitle => 'History is empty';

  @override
  String get histMonths => 'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec';

  @override
  String get histSkipped => 'skipped';

  @override
  String get histTitle => 'History';

  @override
  String get histToday => 'Today';

  @override
  String get histYesterday => 'Yesterday';

  @override
  String get homeBatteryBody =>
      'Your Xiaomi closes apps in the background. Fix it in 1 minute.';

  @override
  String get homeBatteryTitle => 'Keep the music from stopping';

  @override
  String get homeExplore => 'Explore';

  @override
  String get homeForYou => 'For you';

  @override
  String homeForYouBecause(String names) {
    return 'Because you listen to $names';
  }

  @override
  String get homeForYouError =>
      'Couldn\'t get recommendations. Check your connection.';

  @override
  String get homeForYouLoading => 'Finding songs for you…';

  @override
  String get homeForYouTopPlayed => 'Based on what you play most';

  @override
  String get homeGenreSpanishRock => 'Spanish rock';

  @override
  String homeGreetingName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String homeListAnd(String first, String last) {
    return '$first and $last';
  }

  @override
  String homeMixesHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Play $count more songs (at least 30 s each), download them or like them to get your first mix.',
      one: 'Play 1 more song (at least 30 s), download it or like it to get your first mix.',
    );
    return '$_temp0';
  }

  @override
  String get homeOtherRecommendations => 'Other recommendations';

  @override
  String get homePlayAll => 'Play all';

  @override
  String get homeRecentSearches => 'Recent searches';

  @override
  String get homeRecentlyPlayed => 'Recently played';

  @override
  String get homeYourMixes => 'Your mixes';

  @override
  String get karaokeExit => 'Exit karaoke';

  @override
  String get karaokeMode => 'Karaoke mode';

  @override
  String get karaokeNothingPlaying => 'Nothing playing';

  @override
  String get languageSystem => 'Phone language';

  @override
  String get languageTitle => 'Language';

  @override
  String get legalAccept => 'Got it';

  @override
  String get legalPoint1 =>
      'BunkerAudio is a personal, educational, non-profit project. It has no ads, charges nothing and doesn\'t collect your data.';

  @override
  String get legalPoint2 =>
      'Respect the copyright of artists and labels. Don\'t download or share protected content without permission.';

  @override
  String get legalPoint3 =>
      'Respect YouTube\'s Terms of Service. You are responsible for how you use the app.';

  @override
  String get legalPoint4 =>
      'Lyrics come from LRCLIB and belong to their authors; they\'re only shown for personal use.';

  @override
  String get legalPoint5 =>
      'Not affiliated with, sponsored or endorsed by YouTube or Google.';

  @override
  String get legalTitle => 'Before you start';

  @override
  String get libAllowAccess => 'Allow access';

  @override
  String libDownloadingCount(int count) {
    return 'Downloading $count…';
  }

  @override
  String libListSubtitle(String songs) {
    return 'Playlist · $songs';
  }

  @override
  String get libListsEmpty =>
      'Create a playlist with \"New\" or from the ⋮ menu of any song.';

  @override
  String get libNew => 'New';

  @override
  String get libFolders => 'Folders';

  @override
  String get collFolder => 'Folder';

  @override
  String get libOnPhone => 'On your phone';

  @override
  String get libOpenSettings => 'Open settings';

  @override
  String get libPermBlocked =>
      'Android blocked the permission. Open the app settings, go to Permissions and turn on \"Music and audio\".';

  @override
  String get libPermText =>
      'BunkerAudio needs permission to read your audio files. It only reads them to play them: it never uploads or changes them.';

  @override
  String get libPermTitle => 'Listen to the music on your phone';

  @override
  String get libPhoneEmptyText =>
      'Your MP3, M4A, FLAC… files and the songs you download with BunkerAudio show up here.';

  @override
  String get libPhoneEmptyTitle => 'No music on the phone';

  @override
  String libPhoneReadError(String error) {
    return 'Couldn\'t read your music: $error';
  }

  @override
  String libPhoneSummary(String local, String downloaded) {
    return '$local from the phone · $downloaded downloaded with BunkerAudio';
  }

  @override
  String get libRescan => 'Scan for music again';

  @override
  String get libTitle => 'Your library';

  @override
  String get libYourLists => 'Your playlists';

  @override
  String get lyricsAdjustSync => 'Adjust sync';

  @override
  String get lyricsAdvanceButton => 'Advance 0.5 s';

  @override
  String lyricsAdvanced(String seconds) {
    return 'Lyrics ahead $seconds s';
  }

  @override
  String get lyricsDecimalSeparator => '.';

  @override
  String get lyricsDelayButton => 'Delay 0.5 s';

  @override
  String lyricsDelayed(String seconds) {
    return 'Lyrics delayed $seconds s';
  }

  @override
  String get lyricsDisabled =>
      'Lyrics search is off. You can turn it on in Settings.';

  @override
  String get lyricsFailed => 'Couldn\'t search for the lyrics.';

  @override
  String get lyricsFetchAgain => 'Search for the lyrics again';

  @override
  String get lyricsFieldArtist => 'Artist (optional)';

  @override
  String get lyricsFieldTitle => 'Title';

  @override
  String get lyricsGoSettings => 'Go to Settings';

  @override
  String get lyricsInstrumental =>
      'This is an instrumental song: it has no lyrics.';

  @override
  String get lyricsKindInstrumental => 'Instrumental';

  @override
  String get lyricsKindPlain => 'Text only';

  @override
  String get lyricsKindSynced => 'Synced';

  @override
  String get lyricsManualError =>
      'Couldn\'t search LRCLIB. Check your connection.';

  @override
  String get lyricsManualHelp =>
      'Fix the title or the artist and pick the right lyrics. It will be remembered for this song.';

  @override
  String get lyricsMinusTenth => '−0.1 s';

  @override
  String get lyricsNoResults =>
      'No results. Try fewer words or leave out the artist.';

  @override
  String get lyricsNoSong => 'Play a song to see its lyrics.';

  @override
  String get lyricsNone => 'We couldn\'t find the lyrics for this song.';

  @override
  String get lyricsOffline =>
      'No internet connection. The lyrics will be searched when you\'re back online.';

  @override
  String get lyricsOriginal => 'Original';

  @override
  String get lyricsPlusTenth => '+0.1 s';

  @override
  String get lyricsSameDuration => 'same length';

  @override
  String get lyricsSaved => 'Lyrics saved for this song';

  @override
  String get lyricsSearchAgain => 'Search again';

  @override
  String get lyricsSearchLrclib => 'Search LRCLIB';

  @override
  String get lyricsSearchManual => 'Search lyrics';

  @override
  String get lyricsSearching => 'Searching for lyrics…';

  @override
  String get lyricsSearchingShort => 'Searching…';

  @override
  String get lyricsSource => 'Lyrics: LRCLIB';

  @override
  String get lyricsSyncHelp =>
      'If the lyrics show up before or after they\'re sung, move them. It\'s saved for this song.';

  @override
  String get lyricsSyncOriginal => 'Original sync';

  @override
  String get lyricsTitle => 'Lyrics';

  @override
  String get lyricsUnavailable =>
      'The lyrics service isn\'t responding right now. Try again in a while.';

  @override
  String get lyricsUnsynced => 'Unsynced lyrics';

  @override
  String get lyricsWrong => 'Wrong lyrics? Search manually';

  @override
  String mixArtistSubtitle(String name) {
    return '$name and more';
  }

  @override
  String mixArtistTitle(String name) {
    return '$name Mix';
  }

  @override
  String mixDailySubtitle(String day, String month) {
    return 'Changes every day · $month/$day';
  }

  @override
  String get mixDailyTitle => 'Daily mix';

  @override
  String mixGenreSubtitle(String genre) {
    return 'Your $genre music';
  }

  @override
  String mixGenreTitle(String genre) {
    return '$genre Mix';
  }

  @override
  String get mixMonthSubtitle => 'Your last 30 days';

  @override
  String get mixMonthTitle => 'Most played this month';

  @override
  String get mixTopSubtitle => 'The ones you\'ve played the most';

  @override
  String get mixTopTitle => 'Your all-time favorites';

  @override
  String get playAddToPlaylist => 'Add to playlist';

  @override
  String get playFavoriteStation => 'Favorite station';

  @override
  String get playLive => 'LIVE';

  @override
  String get playLiveRadio => 'LIVE RADIO';

  @override
  String get playShowSong => 'Song';

  @override
  String get playShowVideo => 'Video';

  @override
  String get playVideoFullscreen => 'Full screen';

  @override
  String get playVideoExit => 'Exit full screen';

  @override
  String get playVideoNone => 'This song has no video';

  @override
  String get playVideoFailed => 'Could not load the video. Tap to retry.';

  @override
  String get playMore => 'More';

  @override
  String get playNext => 'Next';

  @override
  String get playNextStation => 'Next station';

  @override
  String get playNowPlayingUpper => 'NOW PLAYING';

  @override
  String get playPause => 'Pause';

  @override
  String get playPrevStation => 'Previous station';

  @override
  String get playPrevious => 'Previous';

  @override
  String get playRepeatAll => 'Repeat: all';

  @override
  String get playRepeatOff => 'Repeat: off';

  @override
  String get playRepeatOne => 'Repeat: one';

  @override
  String get playShuffleOff => 'Shuffle: off';

  @override
  String get playShuffleOn => 'Shuffle: on';

  @override
  String get playUnfavoriteStation => 'Remove from favorite stations';

  @override
  String get playerFavoriteStation => 'Favorite station';

  @override
  String playerInterrupted(String title) {
    return '\"$title\" was interrupted. Check your connection.';
  }

  @override
  String get playerLike => 'Like';

  @override
  String playerLocalMissing(String title) {
    return '\"$title\" is no longer on the phone.';
  }

  @override
  String playerPlayError(String title, String error) {
    return 'Couldn\'t play \"$title\": $error';
  }

  @override
  String get playerRadioCut => 'The radio cut out. Check your connection.';

  @override
  String playerStationError(String name) {
    return 'Couldn\'t connect to \"$name\". Try another station.';
  }

  @override
  String get playerUnfavoriteStation => 'Remove from favorite stations';

  @override
  String get playerUnlike => 'Remove from Liked songs';

  @override
  String get playlistAddTitle => 'Add to a playlist';

  @override
  String playlistAdded(String name) {
    return 'Added to \"$name\"';
  }

  @override
  String playlistAddedMany(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count songs to \"$name\"',
      one: 'Added 1 song to \"$name\"',
    );
    return '$_temp0';
  }

  @override
  String playlistAlreadyIn(String name) {
    return 'Already in \"$name\"';
  }

  @override
  String get playlistDeleteAction => 'Delete';

  @override
  String playlistDeleteText(String name) {
    return 'Delete \"$name\"? The songs stay in your library and in Downloads.';
  }

  @override
  String get playlistDeleteTitle => 'Delete playlist';

  @override
  String get playlistEmptyText =>
      'Search for a song, open its ⋮ menu and choose \"Add to a playlist\".';

  @override
  String get playlistEmptyTitle => 'Empty playlist';

  @override
  String get playlistGone => 'This playlist no longer exists';

  @override
  String get playlistKind => 'Playlist';

  @override
  String get playlistNameHint => 'Name';

  @override
  String get playlistNew => 'New playlist';

  @override
  String get playlistOptions => 'Playlist options';

  @override
  String get playlistRemoveGenre => 'Remove genre';

  @override
  String playlistRemoved(String title) {
    return 'Removed: $title';
  }

  @override
  String get playlistRename => 'Rename';

  @override
  String get playlistRenameTitle => 'Rename playlist';

  @override
  String get playlistReorderHint =>
      'Press and hold ≡ to reorder. Swipe to remove.';

  @override
  String get playlistUndo => 'Undo';

  @override
  String get queueAutoplayHeader => 'Autoplay: similar songs';

  @override
  String get queueAutoplayOff => 'Autoplay is off (Settings).';

  @override
  String get queueAutoplayOn =>
      'When it ends, similar songs will keep playing (autoplay).';

  @override
  String queueRadioFills(String name) {
    return '$name · fills itself';
  }

  @override
  String get queueTitle => 'Up next';

  @override
  String get radioAddFavorite => 'Favorite station';

  @override
  String radioArtistNoSongs(String name) {
    return 'No songs found for $name.';
  }

  @override
  String get radioClear => 'Clear';

  @override
  String get radioCountry => 'Country';

  @override
  String get radioEmptyHint =>
      'Tap a station to listen. Tap the heart ♡ to save it to your favorites.';

  @override
  String get radioFavorites => 'Favorite stations';

  @override
  String get radioGenre80s => '80s';

  @override
  String get radioGenre90s => '90s';

  @override
  String get radioGenreBallads => 'Ballads';

  @override
  String get radioGenreChristian => 'Christian';

  @override
  String get radioGenreClassicRock => 'Classic rock';

  @override
  String get radioGenreClassical => 'Classical';

  @override
  String get radioGenreElectronic => 'Electronic';

  @override
  String get radioGenreNews => 'News';

  @override
  String get radioGenrePopular => 'Popular';

  @override
  String get radioGenreRancheras => 'Rancheras';

  @override
  String get radioGenreReggaeton => 'Reggaeton';

  @override
  String get radioGenreSoulRnb => 'Soul & R&B';

  @override
  String get radioGenreWorldNews => 'World news';

  @override
  String get radioLive => 'Live radio';

  @override
  String get radioLoadError =>
      'Couldn\'t load the radio. Check your connection.';

  @override
  String get radioLoadErrorRetry => 'Couldn\'t load. Try again';

  @override
  String radioNoConnection(String error) {
    return 'Can\'t connect to Radio Browser ($error)';
  }

  @override
  String get radioNoCountryStations =>
      'There are no stations for this country.';

  @override
  String get radioNoResults => 'No stations found. Try \"Worldwide\".';

  @override
  String radioOfName(String name) {
    return '$name radio';
  }

  @override
  String radioOnlyIn(String country) {
    return 'Only $country';
  }

  @override
  String get radioPlaying => 'Playing';

  @override
  String radioPopularIn(String country) {
    return 'Popular in $country';
  }

  @override
  String radioPreparingArtist(String name) {
    return 'Getting $name radio ready…';
  }

  @override
  String get radioRecent => 'Recently played';

  @override
  String get radioRemoveFavorite => 'Remove from favorites';

  @override
  String get radioSearchCountry => 'Search country';

  @override
  String get radioSearchHint => 'Station or genre (salsa, news…)';

  @override
  String get radioStart => 'Start radio';

  @override
  String get radioStartArtistSubtitle =>
      'Their songs and similar ones, nonstop';

  @override
  String radioStartError(String error) {
    return 'Couldn\'t start the radio: $error';
  }

  @override
  String radioStationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stations',
      one: '1 station',
    );
    return '$_temp0';
  }

  @override
  String radioTrackStarted(String title) {
    return '\"$title\" radio: it will fill up with similar songs';
  }

  @override
  String get radioViewArtist => 'View artist';

  @override
  String get radioWorldwide => 'Worldwide';

  @override
  String get searchAlbum => 'Album';

  @override
  String searchAlbumsOf(String name) {
    return 'Albums by $name';
  }

  @override
  String get searchClear => 'Clear';

  @override
  String get searchEmptyText => 'Results come from YouTube.';

  @override
  String get searchEmptyTitle => 'Search for songs, artists or albums';

  @override
  String searchEndCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs · no more results',
      one: '1 song · no more results',
    );
    return '$_temp0';
  }

  @override
  String get searchFailed => 'Couldn\'t search';

  @override
  String get searchFromYoutube => 'On YouTube';

  @override
  String get searchHint => 'What do you want to listen to?';

  @override
  String get searchInYourMusic => 'In your music';

  @override
  String get searchLoadMoreFailed => 'Couldn\'t load more. Try again';

  @override
  String get searchLoadingMore => 'Loading more songs…';

  @override
  String get searchLongVideos => 'Full albums and live shows (one video)';

  @override
  String get searchMineHint => 'Search your music';

  @override
  String get searchMineNoneText =>
      'Try other words or search for it on YouTube.';

  @override
  String get searchMineNoneTitle => 'Not in your music';

  @override
  String get searchMineOnYoutube => 'Search on YouTube';

  @override
  String get searchMineStartText =>
      'Phone music, downloads, liked songs and playlists. Instant and offline.';

  @override
  String get searchMineStartTitle => 'Search your own music';

  @override
  String get searchMoreOptions => 'More options';

  @override
  String get searchNoAlbums => 'No albums';

  @override
  String get searchNoAlbumsText =>
      'Search for an artist\'s name to see their albums.';

  @override
  String get searchNoArtists => 'No artists';

  @override
  String get searchNoPlaylists => 'No playlists';

  @override
  String get searchNoResults => 'No results';

  @override
  String get searchPlaylist => 'Playlist';

  @override
  String get searchRecent => 'Recent searches';

  @override
  String get searchRemove => 'Remove';

  @override
  String get searchScopeAll => 'All';

  @override
  String get searchScopeMine => 'My music';

  @override
  String get searchScopeYoutube => 'YouTube';

  @override
  String get searchSearching => 'Searching YouTube…';

  @override
  String searchSeeAllMine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See all $count',
      one: 'See 1 song',
    );
    return '$_temp0';
  }

  @override
  String get searchSwipeForMore => 'Swipe to see more';

  @override
  String get searchTabAlbums => 'Albums';

  @override
  String get searchTabArtists => 'Artists';

  @override
  String get searchTabPlaylists => 'Playlists';

  @override
  String get searchTabSongs => 'Songs';

  @override
  String get searchTryOtherWords => 'Try other words.';

  @override
  String get setAboutSubtitle => 'Version, license and responsible use';

  @override
  String get setAboutTitle => 'About and legal notice';

  @override
  String get setAllReady => 'All set';

  @override
  String get setAutoGenresSubtitle =>
      'Looks up your songs\' genres on Deezer and iTunes. Genres you set yourself or that come in the file are kept.';

  @override
  String get setAutoGenresTitle => 'Automatic genres';

  @override
  String get setAutoplaySubtitle =>
      'When the queue ends, keeps going with songs similar to the last one (like on YouTube). It won\'t repeat what you heard in the last 7 days.';

  @override
  String get setAutoplayTitle => 'Autoplay';

  @override
  String get setBackgroundTitle => 'Background';

  @override
  String get setBatteryAutostartPending =>
      'Battery or autostart settings still need a change';

  @override
  String get setBatteryPending => 'Battery settings still need a change';

  @override
  String get setChecking => 'Checking…';

  @override
  String get setCoversEmbedDialogBody =>
      'Covers found online will be saved inside each music file (with FFmpeg), so they also show in other players and on your computer.\n\nThis changes your files. Android will ask for permission before changing them; the audio isn\'t touched.';

  @override
  String get setCoversEmbedDialogTitle => 'Save covers into the files?';

  @override
  String get setCoversEnable => 'Turn on';

  @override
  String get setCoversNoneChanged => 'No files were changed.';

  @override
  String get setCoversNonePending =>
      'No covers pending: they\'ll be saved when new ones are found.';

  @override
  String setCoversSaveFailed(String error) {
    return 'Couldn\'t save them: $error';
  }

  @override
  String setCoversSaveNow(int count) {
    return 'Save now ($count pending)';
  }

  @override
  String setCoversSaved(int ok) {
    String _temp0 = intl.Intl.pluralLogic(
      ok,
      locale: localeName,
      other: 'Covers saved in $ok files.',
      one: 'Covers saved in 1 file.',
    );
    return '$_temp0';
  }

  @override
  String setCoversSavedSomeFailed(int ok, int failed) {
    return 'Covers saved in $ok files; $failed couldn\'t be saved (unsupported format or protected file).';
  }

  @override
  String get setCoversSaving => 'Saving covers…';

  @override
  String get setEmbedCoversSubtitle =>
      'Puts them inside each song so other players show them too. Asks before changing the files.';

  @override
  String get setEmbedCoversTitle => 'Save covers into the files';

  @override
  String get setHeaderBackground => 'Background playback';

  @override
  String get setHeaderBackup => 'Backup';

  @override
  String get setHeaderCovers => 'Your music\'s covers';

  @override
  String get setHeaderInfo => 'Information';

  @override
  String get setHeaderLyrics => 'Lyrics';

  @override
  String get setHeaderPerformance => 'Performance';

  @override
  String get setHeaderPersonal => 'Personalization';

  @override
  String get setHeaderPlayback => 'Playback';

  @override
  String setLastTiming(String seconds) {
    return 'Last: $seconds s';
  }

  @override
  String get setLyricsSubtitle =>
      'Synced lyrics from LRCLIB (lrclib.net) for the lyrics screen and karaoke. Saved lyrics still show when this is off or you\'re offline.';

  @override
  String get setLyricsTitle => 'Find lyrics online';

  @override
  String get setNameEmpty => 'No name: the greeting is just \"Good afternoon\"';

  @override
  String get setNameHint => 'What should we call you?';

  @override
  String get setNameTitle => 'Your name';

  @override
  String get setNoCutsTitle => 'Keep the music playing';

  @override
  String get setNoDataYet => 'No data yet';

  @override
  String get setOnlineCoversSubtitle =>
      'For phone music without a cover: covers are searched by title and artist (Deezer, iTunes or YouTube) and saved so you can see them offline.';

  @override
  String get setOnlineCoversTitle => 'Find covers online';

  @override
  String get setPrefetchSubtitle =>
      'When you search, the first result is prepared in the background so it starts sooner. Uses a bit more battery and data.';

  @override
  String get setPrefetchTitle => 'Preload the first result';

  @override
  String get setStartTimes => 'Start times';

  @override
  String get setTitle => 'Settings';

  @override
  String setYtInfo(String when) {
    return 'YouTube changes often. If something stops playing, update.\nLast check: $when';
  }

  @override
  String get setYtNever => 'never';

  @override
  String get setYtUpdate => 'Update YouTube (yt-dlp)';

  @override
  String setYtUpdateFailed(String error) {
    return 'Couldn\'t update: $error';
  }

  @override
  String get setYtUpdating => 'Updating…';

  @override
  String get shellAdjust => 'Set up';

  @override
  String get shellBatteryText =>
      'HyperOS may close BunkerAudio to save battery and cut the music. Set it up in 1 minute so that doesn\'t happen.';

  @override
  String get shellBatteryTitle => 'Do you listen with the screen off?';

  @override
  String get shellHome => 'Home';

  @override
  String get shellLibrary => 'Library';

  @override
  String get shellNotNow => 'Not now';

  @override
  String get shellRadio => 'Radio';

  @override
  String get shellSearch => 'Search';

  @override
  String get shellSettings => 'Settings';

  @override
  String get sleepEnd => 'End';

  @override
  String get sleepEndOfTrack => 'When the song ends';

  @override
  String sleepMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get sleepOff => 'Timer off';

  @override
  String get sleepPausesAtEnd => 'Music will pause when the song ends';

  @override
  String sleepPausesIn(int minutes) {
    return 'Music will pause in $minutes min';
  }

  @override
  String get sleepSubtitle =>
      'The volume slowly fades out in the last 30 seconds, then it pauses.';

  @override
  String get sleepTitle => 'Sleep timer';

  @override
  String get sleepTooltipEnd => 'Will pause when the song ends';

  @override
  String sleepTooltipIn(String time) {
    return 'Will pause in $time';
  }

  @override
  String get sleepTurnOff => 'Turn off timer';

  @override
  String get trackAddToPlaylist => 'Add to a playlist';

  @override
  String get trackAddToQueue => 'Add to queue';

  @override
  String get trackAddToQueueDone => 'Added to the end of the queue';

  @override
  String trackArtistRadio(String artist) {
    return '$artist radio';
  }

  @override
  String get trackCancelDownload => 'Cancel download';

  @override
  String get trackDeleteDownload => 'Delete download';

  @override
  String get trackDeleteDownloadHint => 'It will still play over the internet';

  @override
  String get trackDownload => 'Download';

  @override
  String get trackDownloadDeleted => 'Download deleted';

  @override
  String get trackDownloadError => 'Error';

  @override
  String get trackDownloaded => 'Downloaded';

  @override
  String trackDownloading(String title) {
    return 'Downloading \"$title\"';
  }

  @override
  String get trackGenre => 'Genre';

  @override
  String get trackLabelFullAlbum => 'Full album';

  @override
  String get trackLabelLive => 'Live';

  @override
  String get trackLike => 'Like';

  @override
  String get trackLiked => 'Added to Liked songs';

  @override
  String trackMoreFrom(String artist) {
    return 'Search more by $artist';
  }

  @override
  String get trackMoreOptions => 'More options';

  @override
  String get trackNoGenre => 'No genre';

  @override
  String get trackPlayNext => 'Play next';

  @override
  String get trackPlayNextDone => 'Will play after the current song';

  @override
  String get trackPreparing => 'Preparing';

  @override
  String trackPreparingAudio(int seconds) {
    return 'Preparing audio… $seconds s';
  }

  @override
  String get trackUpdatingEngine => 'Updating YouTube engine…';

  @override
  String get trackQueued => 'Queued';

  @override
  String get trackRemoveFromPlaylist => 'Remove from this playlist';

  @override
  String get trackRetryDownload => 'Retry download';

  @override
  String get trackSaving => 'Saving';

  @override
  String get trackStartRadio => 'Start radio';

  @override
  String get trackStartRadioHint => 'This song and similar ones, endlessly';

  @override
  String get trackUnlike => 'Remove from Liked songs';

  @override
  String get trackUnliked => 'Removed from Liked songs';

  @override
  String get updateCheck => 'Check for updates';

  @override
  String updateCheckFailed(String error) {
    return 'Couldn\'t check: $error';
  }

  @override
  String get updateChecking => 'Checking…';

  @override
  String get updateDownloadApk => 'Download APK';

  @override
  String updateDownloadApkSize(int mb) {
    return 'Download APK ($mb MB)';
  }

  @override
  String updateHttpError(int code) {
    return 'GitHub answered $code. Try again later.';
  }

  @override
  String get updateInstallHint =>
      'Once downloaded, open the APK from the notifications or the Downloads folder to install it. Your likes, playlists and downloads are kept.';

  @override
  String get updateLater => 'Later';

  @override
  String get updateNews => 'What\'s new';

  @override
  String get updateNoNotes => 'No description.';

  @override
  String get updateNoReleases => 'No versions have been published yet.';

  @override
  String get updateNoRepo =>
      'Updates will arrive once the repository is published on GitHub.';

  @override
  String get updateOffline => 'No internet connection.';

  @override
  String get updateTimeout => 'GitHub didn\'t respond. Try again later.';

  @override
  String get updateTitle => 'A new version is available';

  @override
  String updateUpToDate(String current) {
    return 'You have the latest version ($current).';
  }

  @override
  String updateVersionLine(String version, String current) {
    return 'Version $version · you have $current';
  }

  @override
  String get updateViewGithub => 'View on GitHub';

  @override
  String get welcomeLyricsText =>
      'Synced lyrics that move along with the song.';

  @override
  String get welcomeLyricsTitle => 'Lyrics and karaoke';

  @override
  String get welcomeNameHint => 'Your name (optional)';

  @override
  String get welcomeNameLabel => 'What should we call you?';

  @override
  String get welcomeNamePrivacy => 'Your name is only saved on this phone.';

  @override
  String get welcomeRadioText =>
      'Spin the globe and listen to live stations from any city.';

  @override
  String get welcomeRadioTitle => 'Radio from around the world';

  @override
  String get welcomeStart => 'Get started';

  @override
  String get welcomeSubtitle => 'Free, no ads and open source.';

  @override
  String get welcomeTitle => 'Welcome to BunkerAudio';

  @override
  String get welcomeYtText => 'Search, listen and download to play offline.';

  @override
  String get welcomeYtTitle => 'Music from YouTube';

  @override
  String get worldAll => 'All';

  @override
  String get worldByCountry => 'Stations by country';

  @override
  String get worldContinentAfrica => 'Africa';

  @override
  String get worldContinentAsia => 'Asia';

  @override
  String get worldContinentCentralAmerica =>
      'Central America and the Caribbean';

  @override
  String get worldContinentEurope => 'Europe';

  @override
  String get worldContinentNorthAmerica => 'North America';

  @override
  String get worldContinentOceania => 'Oceania';

  @override
  String get worldContinentOther => 'Other';

  @override
  String get worldContinentSouthAmerica => 'South America';

  @override
  String worldCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count countries',
      one: '1 country',
    );
    return '$_temp0';
  }

  @override
  String get worldCountriesError => 'Couldn\'t load the list of countries.';

  @override
  String worldMostPlayed(String name, int count) {
    return 'Most played in $name ($count)';
  }

  @override
  String get worldNoMatch => 'No country matches.';

  @override
  String get worldNoStations => 'There are no stations from this country.';

  @override
  String worldNowYourCountry(String name) {
    return '$name is now your country in Radio.';
  }

  @override
  String get worldRandomStation => 'Random station';

  @override
  String worldSearchHint(String countries, String stations) {
    return 'Search country ($countries, $stations)';
  }

  @override
  String worldStations(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted stations',
      one: '1 station',
    );
    return '$_temp0';
  }

  @override
  String get worldSurprise => 'Surprise me';

  @override
  String get worldSurpriseError =>
      'Couldn\'t find stations. Check your connection.';

  @override
  String get worldTitle => 'Explore the world';

  @override
  String get worldUseAsMyCountry => 'Use as my country';

  @override
  String get worldYourCountry => 'Your country';

  @override
  String get ytAlbumsAndSingles => 'Albums and singles';

  @override
  String get ytAlreadyLatest => 'You already have the latest version';

  @override
  String get ytEmptyPlaylist => 'Empty playlist';

  @override
  String get ytEmptyPlaylistText => 'This playlist has no available songs.';

  @override
  String get ytErrorNetwork =>
      'No internet connection. Check your Wi-Fi or mobile data and try again.';

  @override
  String get ytErrorRejected =>
      'YouTube rejected the request. Try \"Update YouTube (yt-dlp)\" in Settings.';

  @override
  String get ytErrorUnavailable => 'This video isn\'t available.';

  @override
  String get ytPlaylistKind => 'YouTube playlist';

  @override
  String get ytSongs => 'Songs';

  @override
  String get ytSourceDownloaded => 'downloaded';

  @override
  String get ytSourceMemory => 'saved';

  @override
  String get ytSourcePhone => 'on the phone';

  @override
  String get ytSourcePrefetched => 'preloaded';

  @override
  String get ytSourcePrefetching => 'preloading';

  @override
  String get ytSourceRadio => 'radio';

  @override
  String get ytStartRadio => 'Start radio';

  @override
  String get ytUpdateFailed => 'Couldn\'t update';

  @override
  String ytUpdatedTo(String version) {
    return 'Updated to $version';
  }
}
