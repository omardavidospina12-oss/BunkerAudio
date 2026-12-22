// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get aboutBreBKey => 'Chave Bre-B (Colômbia)';

  @override
  String get aboutCode => 'Código no GitHub';

  @override
  String get aboutCodeSoon => 'Código no GitHub (em breve)';

  @override
  String get aboutCopyKey => 'Copiar chave';

  @override
  String get aboutDonateBody =>
      'O BunkerAudio é e continuará sendo grátis, sem anúncios e sem funções pagas. Se você gosta e quer apoiar o desenvolvimento, pode me pagar um café. É totalmente voluntário.';

  @override
  String get aboutDonateButton => 'Me paga um café';

  @override
  String get aboutDonateTitle => 'Me paga um café ☕';

  @override
  String get aboutKeyCopied => 'Chave copiada';

  @override
  String get aboutKofi => 'Apoiar no Ko-fi';

  @override
  String get aboutLegal => 'Aviso legal';

  @override
  String get aboutLibraries => 'Licenças das bibliotecas';

  @override
  String get aboutLicense => 'Licença';

  @override
  String aboutLicenseText(String author) {
    return '© 2026 $author. Software livre sob a licença GNU GPL-3.0: você pode usar, estudar, modificar e compartilhar, desde que as versões que você distribuir continuem sendo GPL-3.0 e incluam o código-fonte.\n\nUsa yt-dlp (Unlicense) por meio do youtubedl-android (GPL-3.0), com Python e QuickJS.';
  }

  @override
  String get aboutMadeBy =>
      'Baseado no DR Music Free, de Código Dan · Versão modificada, gratuita e de código aberto';

  @override
  String get aboutTitle => 'Sobre';

  @override
  String aboutVersion(String version) {
    return 'Versão $version · Android';
  }

  @override
  String get backupExportSubtitle =>
      'Salva em um arquivo suas curtidas, playlists, histórico, rádios favoritas, letras corrigidas e ajustes. Não inclui os arquivos de música.';

  @override
  String get backupExportTitle => 'Exportar backup';

  @override
  String backupFileName(String date) {
    return 'bunkeraudio-backup-$date.json';
  }

  @override
  String get backupImport => 'Importar';

  @override
  String backupImportBody(String summary) {
    return 'Backup com $summary.\n\nSubstitui suas curtidas, playlists, histórico, rádios favoritas e ajustes atuais. As músicas baixadas neste celular são mantidas.';
  }

  @override
  String backupImportBodyDated(String date, String summary) {
    return 'Backup de $date com $summary.\n\nSubstitui suas curtidas, playlists, histórico, rádios favoritas e ajustes atuais. As músicas baixadas neste celular são mantidas.';
  }

  @override
  String backupImportFailed(String error) {
    return 'Não foi possível importar: $error';
  }

  @override
  String get backupImportSubtitle =>
      'Recupera tudo de um arquivo exportado (neste ou em outro celular).';

  @override
  String get backupImportTileTitle => 'Importar backup';

  @override
  String get backupImportTitle => 'Importar este backup?';

  @override
  String backupImported(String summary) {
    return 'Backup importado: $summary';
  }

  @override
  String get backupNotBackup => 'O arquivo não é um backup do BunkerAudio.';

  @override
  String backupSaveFailed(String error) {
    return 'Não foi possível salvar o backup: $error';
  }

  @override
  String backupSaved(String summary) {
    return 'Backup salvo: $summary';
  }

  @override
  String backupSumLiked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count curtidas',
      one: '1 curtida',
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
      other: '$count reproduções no histórico',
      one: '1 reprodução no histórico',
    );
    return '$_temp0';
  }

  @override
  String backupSumStations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rádios favoritas',
      one: '1 rádio favorita',
    );
    return '$_temp0';
  }

  @override
  String get backupTooNew =>
      'O backup é de uma versão mais nova do app. Atualize o app primeiro.';

  @override
  String get batteryAllow => 'Permitir';

  @override
  String get batteryAutostartDone => 'Já ativei';

  @override
  String get batteryAutostartText =>
      'Procure \"BunkerAudio\" na lista e ative a chave. O Android não deixa verificar isso, então marque aqui quando tiver feito.';

  @override
  String get batteryAutostartTitle => 'Ativar inicialização automática';

  @override
  String get batteryDone => 'Pronto';

  @override
  String get batteryIntro =>
      'Com estes passos a música continua tocando com a tela desligada.';

  @override
  String batteryIntroXiaomi(String manufacturer, String model) {
    return 'Seu $manufacturer ($model) com HyperOS fecha os apps em segundo plano para economizar bateria. Com estes passos a música continua tocando com a tela desligada.';
  }

  @override
  String get batteryNotifText =>
      'Os controles da música aparecem na notificação e na tela de bloqueio.';

  @override
  String get batteryNotifTitle => 'Permitir notificações';

  @override
  String get batteryOpenAutostart => 'Abrir inicialização automática';

  @override
  String get batteryRemoveRestriction => 'Remover restrição';

  @override
  String get batteryRestrictText =>
      'Toque em \"Remover restrição\" e aceite \"Permitir\".';

  @override
  String get batteryRestrictTextXiaomi =>
      'Toque em \"Remover restrição\" e aceite. Se o aviso não aparecer, entre em \"Ajustes de bateria\" e escolha \"Sem restrições\".';

  @override
  String get batteryRestrictTitle => 'Bateria: Sem restrições';

  @override
  String get batterySettings => 'Ajustes de bateria';

  @override
  String get batteryTip =>
      'Dica extra: em Recentes, mantenha pressionado o cartão do BunkerAudio e toque no cadeado. Assim o HyperOS não o fecha ao limpar a memória.';

  @override
  String get batteryTitle => 'Música sem cortes';

  @override
  String get bgAurora => 'Aurora';

  @override
  String get bgBlack => 'Preto (economiza bateria)';

  @override
  String get bgBlue => 'Azul DR';

  @override
  String get bgCover => 'Cores da capa';

  @override
  String get bgNight => 'Noite violeta';

  @override
  String get bgPickerHint => 'Vale para todo o app.';

  @override
  String get bgSunset => 'Pôr do sol';

  @override
  String get collAddAllToList => 'Adicionar tudo a uma playlist';

  @override
  String get collAlbum => 'Álbum';

  @override
  String get collAlbums => 'Álbuns';

  @override
  String get collAlbumsEmpty =>
      'São preenchidos com músicas oficiais do YouTube Music que você curtiu ou baixou.';

  @override
  String get collAllDownloaded => 'Tudo baixado';

  @override
  String get collArtist => 'Artista';

  @override
  String get collArtists => 'Artistas';

  @override
  String get collArtistsEmpty => 'Aparecem quando você curte ou baixa músicas.';

  @override
  String get collAutoList => 'Playlist automática';

  @override
  String collDownloadSongs(String songs) {
    return 'Baixar $songs';
  }

  @override
  String collDownloadingSnack(String songs) {
    return 'Baixando $songs. Veja o progresso em Downloads.';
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
  String get collEmptyTitle => 'Nada por aqui ainda';

  @override
  String get collGenre => 'Gênero';

  @override
  String get collGenreEmptyText =>
      'Abra o menu ⋮ de uma música e escolha \"Gênero\".';

  @override
  String get collGenreEmptyTitle => 'Nenhuma música neste gênero';

  @override
  String get collGenreRemove => 'Remover deste gênero';

  @override
  String get collGenres => 'Gêneros';

  @override
  String get collLiked => 'Músicas curtidas';

  @override
  String get collLikedEmptyText =>
      'Toque no coração em uma música, em \"Tocando agora\" ou na notificação.';

  @override
  String get collLikedEmptyTitle => 'Você ainda não tem favoritas';

  @override
  String get collLikedRemove => 'Remover das Músicas curtidas';

  @override
  String collMixKind(String subtitle) {
    return 'Mix · $subtitle';
  }

  @override
  String get collMoreOptions => 'Mais opções';

  @override
  String get collNewGenre => 'Novo gênero';

  @override
  String get collStartRadio => 'Iniciar rádio';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonClose => 'Fechar';

  @override
  String get commonCreate => 'Criar';

  @override
  String get commonDelete => 'Excluir';

  @override
  String get commonOk => 'OK';

  @override
  String get commonPlay => 'Tocar';

  @override
  String get commonRename => 'Renomear';

  @override
  String get commonRetry => 'Tentar de novo';

  @override
  String get commonSave => 'Salvar';

  @override
  String get commonShuffle => 'Aleatório';

  @override
  String commonSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '1 música',
      zero: 'Nenhuma música',
    );
    return '$_temp0';
  }

  @override
  String get commonUnknownArtist => 'Artista desconhecido';

  @override
  String get coreNotificationChannel => 'Reprodução';

  @override
  String get coreNotificationChannelDescription =>
      'Controles da música que está tocando';

  @override
  String get dlCancelAll => 'Cancelar todos';

  @override
  String get dlCancelText => 'Cancelar todos os downloads pendentes?';

  @override
  String get dlCancelTitle => 'Cancelar downloads';

  @override
  String get dlClearFailed => 'Remover os que falharam';

  @override
  String dlDoneMessage(String title) {
    return 'Baixada: $title';
  }

  @override
  String get dlDownloaded => 'Baixadas';

  @override
  String get dlEmptyText =>
      'Abra o menu ⋮ de uma música e toque em \"Baixar\". Elas são salvas em M4A com capa na pasta Música/BunkerAudio.';

  @override
  String get dlEmptyTitle => 'Ainda não há downloads';

  @override
  String get dlError => 'Erro';

  @override
  String dlFailedMessage(String title, String error) {
    return 'Não foi possível baixar \"$title\": $error';
  }

  @override
  String get dlFolder => 'Música/BunkerAudio';

  @override
  String dlNotification(int current, int total, String title) {
    return '$current de $total · $title';
  }

  @override
  String get dlOffline => 'Tocam sem internet';

  @override
  String get dlPreparing => 'Preparando (yt-dlp)…';

  @override
  String dlProgress(int percent) {
    return 'Baixando $percent%';
  }

  @override
  String dlQueueHeader(String songs) {
    return 'Baixando · $songs na fila';
  }

  @override
  String get dlQueued => 'Na fila';

  @override
  String get dlRemove => 'Remover';

  @override
  String get dlSaving => 'Salvando com capa…';

  @override
  String get dlTitle => 'Downloads';

  @override
  String get dlWithErrors => 'Com erros';

  @override
  String get filtAllGenres => 'Todos os gêneros';

  @override
  String get filtClear => 'Limpar filtro';

  @override
  String get filtGenreTitle => 'Gênero';

  @override
  String get filtHintHere => 'Filtrar nesta lista';

  @override
  String get filtHintLibrary => 'Filtrar na sua biblioteca';

  @override
  String get filtNoResultsText => 'Nenhuma música corresponde ao filtro.';

  @override
  String get filtNoResultsTitle => 'Nenhum resultado';

  @override
  String get filtSortArtist => 'Artista';

  @override
  String get filtSortMostPlayed => 'Mais ouvidas';

  @override
  String get filtSortName => 'Nome';

  @override
  String get filtSortOriginal => 'Padrão';

  @override
  String get filtSortRecent => 'Recentes';

  @override
  String get filtSortTitle => 'Ordenar por';

  @override
  String get fmtGoodAfternoon => 'Boa tarde';

  @override
  String get fmtGoodEvening => 'Boa noite';

  @override
  String get fmtGoodMorning => 'Bom dia';

  @override
  String globeBannerCount(int stations, int places) {
    return 'Gire o mundo: $stations emissoras em $places lugares';
  }

  @override
  String get globeBannerEmpty =>
      'Gire o mundo e ouça emissoras ao vivo de qualquer cidade';

  @override
  String get globeGoToMyCountry => 'Ir para meu país';

  @override
  String globeHint(int stations, int places) {
    return 'Gire o globo e coloque um ponto na mira, ou toque nele para ouvir. $stations emissoras em $places lugares.';
  }

  @override
  String get globeListen => 'Ouvir';

  @override
  String get globeLoadError =>
      'Não foi possível carregar as emissoras. Verifique sua conexão.';

  @override
  String get globeLoading => 'Carregando emissoras do mundo…';

  @override
  String get globeNoName => 'Sem nome';

  @override
  String get globePreparing => 'Preparando o globo…';

  @override
  String get globeTitle => 'Globo de rádios';

  @override
  String get globeZoomIn => 'Aproximar';

  @override
  String get globeZoomOut => 'Afastar';

  @override
  String get histClear => 'Limpar histórico';

  @override
  String get histClearText =>
      'Todas as reproduções e contagens serão apagadas. Os mixes vão começar do zero.';

  @override
  String histDate(int day, String month) {
    return '$day $month';
  }

  @override
  String histDateYear(int day, String month, int year) {
    return '$day $month $year';
  }

  @override
  String get histEmptyText => 'Aqui aparecem as músicas que você ouve.';

  @override
  String get histEmptyTitle => 'Histórico vazio';

  @override
  String get histMonths => 'jan,fev,mar,abr,mai,jun,jul,ago,set,out,nov,dez';

  @override
  String get histSkipped => 'pulada';

  @override
  String get histTitle => 'Histórico';

  @override
  String get histToday => 'Hoje';

  @override
  String get histYesterday => 'Ontem';

  @override
  String get homeBatteryBody =>
      'Seu Xiaomi fecha apps em segundo plano. Ajuste em 1 minuto.';

  @override
  String get homeBatteryTitle => 'Evite que a música pare';

  @override
  String get homeExplore => 'Explorar';

  @override
  String get homeForYou => 'Para você';

  @override
  String homeForYouBecause(String names) {
    return 'Porque você ouve $names';
  }

  @override
  String get homeForYouError =>
      'Não foi possível buscar recomendações. Verifique sua conexão.';

  @override
  String get homeForYouLoading => 'Buscando músicas para você…';

  @override
  String get homeForYouTopPlayed => 'Com base no que você mais ouve';

  @override
  String get homeGenreSpanishRock => 'Rock em espanhol';

  @override
  String homeGreetingName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String homeListAnd(String first, String last) {
    return '$first e $last';
  }

  @override
  String homeMixesHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ouça mais $count músicas (pelo menos 30 s cada), baixe ou curta para ter seu primeiro mix.',
      one: 'Ouça mais 1 música (pelo menos 30 s), baixe ou curta para ter seu primeiro mix.',
    );
    return '$_temp0';
  }

  @override
  String get homeOtherRecommendations => 'Outras recomendações';

  @override
  String get homePlayAll => 'Tocar tudo';

  @override
  String get homeRecentSearches => 'Buscas recentes';

  @override
  String get homeRecentlyPlayed => 'Ouvidas recentemente';

  @override
  String get homeYourMixes => 'Seus mixes';

  @override
  String get karaokeExit => 'Sair do karaokê';

  @override
  String get karaokeMode => 'Modo karaokê';

  @override
  String get karaokeNothingPlaying => 'Nada tocando';

  @override
  String get languageSystem => 'Idioma do celular';

  @override
  String get languageTitle => 'Idioma';

  @override
  String get legalAccept => 'Entendi';

  @override
  String get legalPoint1 =>
      'O BunkerAudio é um projeto pessoal e educativo, sem fins lucrativos. Não tem anúncios, não cobra nada e não coleta seus dados.';

  @override
  String get legalPoint2 =>
      'Respeite os direitos autorais de artistas e gravadoras. Não baixe nem compartilhe conteúdo protegido sem permissão.';

  @override
  String get legalPoint3 =>
      'Respeite os Termos de Serviço do YouTube. Você é responsável pelo uso que fizer do app.';

  @override
  String get legalPoint4 =>
      'As letras vêm do LRCLIB e pertencem aos seus autores; são exibidas só para uso pessoal.';

  @override
  String get legalPoint5 =>
      'Não é afiliado, patrocinado nem endossado pelo YouTube ou pelo Google.';

  @override
  String get legalTitle => 'Antes de começar';

  @override
  String get libAllowAccess => 'Permitir acesso';

  @override
  String libDownloadingCount(int count) {
    return 'Baixando $count…';
  }

  @override
  String libListSubtitle(String songs) {
    return 'Playlist · $songs';
  }

  @override
  String get libListsEmpty =>
      'Crie uma playlist com \"Nova\" ou pelo menu ⋮ de qualquer música.';

  @override
  String get libNew => 'Nova';

  @override
  String get libFolders => 'Pastas';

  @override
  String get collFolder => 'Pasta';

  @override
  String get libOnPhone => 'No seu celular';

  @override
  String get libOpenSettings => 'Abrir configurações';

  @override
  String get libPermBlocked =>
      'O Android bloqueou a permissão. Abra as configurações do app, entre em Permissões e ative \"Música e áudio\".';

  @override
  String get libPermText =>
      'O BunkerAudio precisa de permissão para ler seus arquivos de áudio. Ele só os lê para tocá-los: não envia para lugar nenhum nem os altera.';

  @override
  String get libPermTitle => 'Ouça as músicas do seu celular';

  @override
  String get libPhoneEmptyText =>
      'Aqui aparecem seus MP3, M4A, FLAC… e as músicas que você baixar com o BunkerAudio.';

  @override
  String get libPhoneEmptyTitle => 'Nenhuma música no celular';

  @override
  String libPhoneReadError(String error) {
    return 'Não foi possível ler as músicas: $error';
  }

  @override
  String libPhoneSummary(String local, String downloaded) {
    return '$local do celular · $downloaded baixadas com o BunkerAudio';
  }

  @override
  String get libRescan => 'Buscar músicas de novo';

  @override
  String get libTitle => 'Sua biblioteca';

  @override
  String get libYourLists => 'Suas playlists';

  @override
  String get lyricsAdjustSync => 'Ajustar sincronia';

  @override
  String get lyricsAdvanceButton => 'Adiantar 0,5 s';

  @override
  String lyricsAdvanced(String seconds) {
    return 'Letra adiantada $seconds s';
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
      'A busca de letras está desligada. Você pode ativá-la em Ajustes.';

  @override
  String get lyricsFailed => 'Não foi possível buscar a letra.';

  @override
  String get lyricsFetchAgain => 'Buscar a letra de novo';

  @override
  String get lyricsFieldArtist => 'Artista (opcional)';

  @override
  String get lyricsFieldTitle => 'Título';

  @override
  String get lyricsGoSettings => 'Ir para Ajustes';

  @override
  String get lyricsInstrumental => 'É uma música instrumental: não tem letra.';

  @override
  String get lyricsKindInstrumental => 'Instrumental';

  @override
  String get lyricsKindPlain => 'Só texto';

  @override
  String get lyricsKindSynced => 'Sincronizada';

  @override
  String get lyricsManualError =>
      'Não foi possível buscar no LRCLIB. Verifique sua conexão.';

  @override
  String get lyricsManualHelp =>
      'Corrija o título ou o artista e escolha a letra certa. Isso será lembrado para esta música.';

  @override
  String get lyricsMinusTenth => '−0,1 s';

  @override
  String get lyricsNoResults =>
      'Nenhum resultado. Tente com menos palavras ou sem o artista.';

  @override
  String get lyricsNoSong => 'Toque uma música para ver a letra.';

  @override
  String get lyricsNone => 'Não encontramos a letra desta música.';

  @override
  String get lyricsOffline =>
      'Sem conexão com a internet. A letra será buscada quando a conexão voltar.';

  @override
  String get lyricsOriginal => 'Original';

  @override
  String get lyricsPlusTenth => '+0,1 s';

  @override
  String get lyricsSameDuration => 'mesma duração';

  @override
  String get lyricsSaved => 'Letra salva para esta música';

  @override
  String get lyricsSearchAgain => 'Buscar de novo';

  @override
  String get lyricsSearchLrclib => 'Buscar no LRCLIB';

  @override
  String get lyricsSearchManual => 'Buscar letra';

  @override
  String get lyricsSearching => 'Buscando a letra…';

  @override
  String get lyricsSearchingShort => 'Buscando…';

  @override
  String get lyricsSource => 'Letra: LRCLIB';

  @override
  String get lyricsSyncHelp =>
      'Se a letra aparece antes ou depois do que é cantado, ajuste. Fica salvo para esta música.';

  @override
  String get lyricsSyncOriginal => 'Sincronia original';

  @override
  String get lyricsTitle => 'Letra';

  @override
  String get lyricsUnavailable =>
      'O serviço de letras não está respondendo agora. Tente de novo daqui a pouco.';

  @override
  String get lyricsUnsynced => 'Letra sem sincronia';

  @override
  String get lyricsWrong => 'Letra errada? Buscar manualmente';

  @override
  String mixArtistSubtitle(String name) {
    return '$name e mais';
  }

  @override
  String mixArtistTitle(String name) {
    return 'Mix de $name';
  }

  @override
  String mixDailySubtitle(String day, String month) {
    return 'Muda todo dia · $day/$month';
  }

  @override
  String get mixDailyTitle => 'Mix diário';

  @override
  String mixGenreSubtitle(String genre) {
    return 'Suas músicas de $genre';
  }

  @override
  String mixGenreTitle(String genre) {
    return 'Mix de $genre';
  }

  @override
  String get mixMonthSubtitle => 'Seus últimos 30 dias';

  @override
  String get mixMonthTitle => 'As mais ouvidas do mês';

  @override
  String get mixTopSubtitle => 'As que você mais ouviu';

  @override
  String get mixTopTitle => 'Suas favoritas de sempre';

  @override
  String get playAddToPlaylist => 'Adicionar à playlist';

  @override
  String get playFavoriteStation => 'Rádio favorita';

  @override
  String get playLive => 'AO VIVO';

  @override
  String get playLiveRadio => 'RÁDIO AO VIVO';

  @override
  String get playShowSong => 'Música';

  @override
  String get playShowVideo => 'Vídeo';

  @override
  String get playVideoFullscreen => 'Tela cheia';

  @override
  String get playVideoExit => 'Sair da tela cheia';

  @override
  String get playVideoNone => 'Esta música não tem vídeo';

  @override
  String get playVideoFailed => 'Não foi possível carregar o vídeo. Toque para tentar de novo.';

  @override
  String get playMore => 'Mais';

  @override
  String get playNext => 'Próxima';

  @override
  String get playNextStation => 'Próxima rádio';

  @override
  String get playNowPlayingUpper => 'TOCANDO AGORA';

  @override
  String get playPause => 'Pausar';

  @override
  String get playPrevStation => 'Rádio anterior';

  @override
  String get playPrevious => 'Anterior';

  @override
  String get playRepeatAll => 'Repetir: todas';

  @override
  String get playRepeatOff => 'Repetir: não';

  @override
  String get playRepeatOne => 'Repetir: uma';

  @override
  String get playShuffleOff => 'Aleatório: não';

  @override
  String get playShuffleOn => 'Aleatório: sim';

  @override
  String get playUnfavoriteStation => 'Remover das rádios favoritas';

  @override
  String get playerFavoriteStation => 'Rádio favorita';

  @override
  String playerInterrupted(String title) {
    return '\"$title\" foi interrompida. Verifique sua conexão.';
  }

  @override
  String get playerLike => 'Curtir';

  @override
  String playerLocalMissing(String title) {
    return '\"$title\" não está mais no celular.';
  }

  @override
  String playerPlayError(String title, String error) {
    return 'Não foi possível tocar \"$title\": $error';
  }

  @override
  String get playerRadioCut => 'A rádio caiu. Verifique sua conexão.';

  @override
  String playerStationError(String name) {
    return 'Não foi possível conectar a \"$name\". Tente outra rádio.';
  }

  @override
  String get playerUnfavoriteStation => 'Remover das rádios favoritas';

  @override
  String get playerUnlike => 'Remover das Curtidas';

  @override
  String get playlistAddTitle => 'Adicionar a uma playlist';

  @override
  String playlistAdded(String name) {
    return 'Adicionada a \"$name\"';
  }

  @override
  String playlistAddedMany(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas adicionadas a \"$name\"',
      one: '1 música adicionada a \"$name\"',
    );
    return '$_temp0';
  }

  @override
  String playlistAlreadyIn(String name) {
    return 'Já estava em \"$name\"';
  }

  @override
  String get playlistDeleteAction => 'Apagar';

  @override
  String playlistDeleteText(String name) {
    return 'Apagar \"$name\"? As músicas não são apagadas da sua biblioteca nem dos Downloads.';
  }

  @override
  String get playlistDeleteTitle => 'Apagar playlist';

  @override
  String get playlistEmptyText =>
      'Busque uma música, abra o menu ⋮ e escolha \"Adicionar a uma playlist\".';

  @override
  String get playlistEmptyTitle => 'Playlist vazia';

  @override
  String get playlistGone => 'Esta playlist não existe mais';

  @override
  String get playlistKind => 'Playlist';

  @override
  String get playlistNameHint => 'Nome';

  @override
  String get playlistNew => 'Nova playlist';

  @override
  String get playlistOptions => 'Opções da playlist';

  @override
  String get playlistRemoveGenre => 'Remover gênero';

  @override
  String playlistRemoved(String title) {
    return 'Removida: $title';
  }

  @override
  String get playlistRename => 'Renomear';

  @override
  String get playlistRenameTitle => 'Renomear playlist';

  @override
  String get playlistReorderHint =>
      'Mantenha ≡ pressionado para mudar a ordem. Deslize para remover.';

  @override
  String get playlistUndo => 'Desfazer';

  @override
  String get queueAutoplayHeader => 'Reprodução automática: parecidas';

  @override
  String get queueAutoplayOff =>
      'A reprodução automática está desligada (Ajustes).';

  @override
  String get queueAutoplayOn =>
      'Quando acabar, vai continuar com músicas parecidas (reprodução automática).';

  @override
  String queueRadioFills(String name) {
    return '$name · se enche sozinha';
  }

  @override
  String get queueTitle => 'A seguir';

  @override
  String get radioAddFavorite => 'Emissora favorita';

  @override
  String radioArtistNoSongs(String name) {
    return 'Nenhuma música de $name encontrada.';
  }

  @override
  String get radioClear => 'Limpar';

  @override
  String get radioCountry => 'País';

  @override
  String get radioEmptyHint =>
      'Toque em uma emissora para ouvir. Com o coração ♡ você salva nas suas favoritas.';

  @override
  String get radioFavorites => 'Emissoras favoritas';

  @override
  String get radioGenre80s => 'Anos 80';

  @override
  String get radioGenre90s => 'Anos 90';

  @override
  String get radioGenreBallads => 'Baladas';

  @override
  String get radioGenreChristian => 'Cristã';

  @override
  String get radioGenreClassicRock => 'Rock clássico';

  @override
  String get radioGenreClassical => 'Clássica';

  @override
  String get radioGenreElectronic => 'Eletrônica';

  @override
  String get radioGenreNews => 'Notícias';

  @override
  String get radioGenrePopular => 'Popular';

  @override
  String get radioGenreRancheras => 'Rancheiras';

  @override
  String get radioGenreReggaeton => 'Reggaeton';

  @override
  String get radioGenreSoulRnb => 'Soul e R&B';

  @override
  String get radioGenreWorldNews => 'Notícias do mundo';

  @override
  String get radioLive => 'Rádio ao vivo';

  @override
  String get radioLoadError =>
      'Não foi possível carregar o rádio. Verifique sua conexão.';

  @override
  String get radioLoadErrorRetry => 'Não foi possível carregar. Tentar de novo';

  @override
  String radioNoConnection(String error) {
    return 'Sem conexão com o Radio Browser ($error)';
  }

  @override
  String get radioNoCountryStations => 'Não há emissoras para este país.';

  @override
  String get radioNoResults =>
      'Nenhuma emissora encontrada. Tente em \"Mundo todo\".';

  @override
  String radioOfName(String name) {
    return 'Rádio de $name';
  }

  @override
  String radioOnlyIn(String country) {
    return 'Só $country';
  }

  @override
  String get radioPlaying => 'Tocando';

  @override
  String radioPopularIn(String country) {
    return 'Populares em $country';
  }

  @override
  String radioPreparingArtist(String name) {
    return 'Preparando a rádio de $name…';
  }

  @override
  String get radioRecent => 'Ouvidas recentemente';

  @override
  String get radioRemoveFavorite => 'Remover das favoritas';

  @override
  String get radioSearchCountry => 'Buscar país';

  @override
  String get radioSearchHint => 'Emissora ou gênero (salsa, notícias…)';

  @override
  String get radioStart => 'Iniciar rádio';

  @override
  String get radioStartArtistSubtitle =>
      'As músicas do artista e outras parecidas, sem fim';

  @override
  String radioStartError(String error) {
    return 'Não foi possível iniciar a rádio: $error';
  }

  @override
  String radioStationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emissoras',
      one: '1 emissora',
    );
    return '$_temp0';
  }

  @override
  String radioTrackStarted(String title) {
    return 'Rádio de \"$title\": vai se enchendo com músicas parecidas';
  }

  @override
  String get radioViewArtist => 'Ver artista';

  @override
  String get radioWorldwide => 'Mundo todo';

  @override
  String get searchAlbum => 'Álbum';

  @override
  String searchAlbumsOf(String name) {
    return 'Álbuns de $name';
  }

  @override
  String get searchClear => 'Limpar';

  @override
  String get searchEmptyText => 'Os resultados vêm do YouTube.';

  @override
  String get searchEmptyTitle => 'Busque músicas, artistas ou álbuns';

  @override
  String searchEndCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas · não há mais resultados',
      one: '1 música · não há mais resultados',
    );
    return '$_temp0';
  }

  @override
  String get searchFailed => 'Não foi possível buscar';

  @override
  String get searchFromYoutube => 'No YouTube';

  @override
  String get searchHint => 'O que você quer ouvir?';

  @override
  String get searchInYourMusic => 'Nas suas músicas';

  @override
  String get searchLoadMoreFailed =>
      'Não foi possível carregar mais. Tentar de novo';

  @override
  String get searchLoadingMore => 'Carregando mais músicas…';

  @override
  String get searchLongVideos => 'Álbuns completos e ao vivo (um só vídeo)';

  @override
  String get searchMineHint => 'Busque nas suas músicas';

  @override
  String get searchMineNoneText =>
      'Tente outras palavras ou procure no YouTube.';

  @override
  String get searchMineNoneTitle => 'Não está nas suas músicas';

  @override
  String get searchMineOnYoutube => 'Buscar no YouTube';

  @override
  String get searchMineStartText =>
      'Músicas do celular, downloads, curtidas e playlists. Na hora e sem internet.';

  @override
  String get searchMineStartTitle => 'Busque no que é seu';

  @override
  String get searchMoreOptions => 'Mais opções';

  @override
  String get searchNoAlbums => 'Nenhum álbum';

  @override
  String get searchNoAlbumsText =>
      'Busque o nome de um artista para ver os álbuns dele.';

  @override
  String get searchNoArtists => 'Nenhum artista';

  @override
  String get searchNoPlaylists => 'Nenhuma playlist';

  @override
  String get searchNoResults => 'Nenhum resultado';

  @override
  String get searchPlaylist => 'Playlist';

  @override
  String get searchRecent => 'Buscas recentes';

  @override
  String get searchRemove => 'Remover';

  @override
  String get searchScopeAll => 'Tudo';

  @override
  String get searchScopeMine => 'Minhas músicas';

  @override
  String get searchScopeYoutube => 'YouTube';

  @override
  String get searchSearching => 'Buscando no YouTube…';

  @override
  String searchSeeAllMine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver as $count',
      one: 'Ver 1 música',
    );
    return '$_temp0';
  }

  @override
  String get searchSwipeForMore => 'Deslize para ver mais';

  @override
  String get searchTabAlbums => 'Álbuns';

  @override
  String get searchTabArtists => 'Artistas';

  @override
  String get searchTabPlaylists => 'Playlists';

  @override
  String get searchTabSongs => 'Músicas';

  @override
  String get searchTryOtherWords => 'Tente com outras palavras.';

  @override
  String get setAboutSubtitle => 'Versão, licença e uso responsável';

  @override
  String get setAboutTitle => 'Sobre e aviso legal';

  @override
  String get setAllReady => 'Tudo pronto';

  @override
  String get setAutoGenresSubtitle =>
      'Busca o gênero das suas músicas no Deezer e no iTunes. O que você escolher ou o que vier no arquivo é respeitado.';

  @override
  String get setAutoGenresTitle => 'Gêneros automáticos';

  @override
  String get setAutoplaySubtitle =>
      'Quando a fila acaba, continua com músicas parecidas com a última (como no YouTube). Não repete o que você ouviu nos últimos 7 dias.';

  @override
  String get setAutoplayTitle => 'Reprodução automática';

  @override
  String get setBackgroundTitle => 'Fundo';

  @override
  String get setBatteryAutostartPending =>
      'Falta ajustar a bateria ou a inicialização automática';

  @override
  String get setBatteryPending => 'Falta ajustar a bateria';

  @override
  String get setChecking => 'Verificando…';

  @override
  String get setCoversEmbedDialogBody =>
      'As capas encontradas na internet serão salvas dentro de cada arquivo de música (com FFmpeg), para que também apareçam em outros players e no PC.\n\nIsso modifica seus arquivos. O Android vai pedir permissão antes de alterá-los; o áudio não é alterado.';

  @override
  String get setCoversEmbedDialogTitle => 'Salvar capas nos arquivos?';

  @override
  String get setCoversEnable => 'Ativar';

  @override
  String get setCoversNoneChanged => 'Nenhum arquivo foi modificado.';

  @override
  String get setCoversNonePending =>
      'Não há capas pendentes: serão salvas quando novas forem encontradas.';

  @override
  String setCoversSaveFailed(String error) {
    return 'Não foi possível salvar: $error';
  }

  @override
  String setCoversSaveNow(int count) {
    return 'Salvar agora ($count pendentes)';
  }

  @override
  String setCoversSaved(int ok) {
    String _temp0 = intl.Intl.pluralLogic(
      ok,
      locale: localeName,
      other: 'Capas salvas em $ok arquivos.',
      one: 'Capas salvas em 1 arquivo.',
    );
    return '$_temp0';
  }

  @override
  String setCoversSavedSomeFailed(int ok, int failed) {
    return 'Capas salvas em $ok arquivos; $failed não puderam ser salvas (formato incompatível ou arquivo protegido).';
  }

  @override
  String get setCoversSaving => 'Salvando capas…';

  @override
  String get setEmbedCoversSubtitle =>
      'Coloca as capas dentro de cada música para aparecerem também em outros players. Pede confirmação antes de modificar os arquivos.';

  @override
  String get setEmbedCoversTitle => 'Salvar capas nos arquivos';

  @override
  String get setHeaderBackground => 'Reprodução em segundo plano';

  @override
  String get setHeaderBackup => 'Backup';

  @override
  String get setHeaderCovers => 'Capas da sua música';

  @override
  String get setHeaderInfo => 'Informações';

  @override
  String get setHeaderLyrics => 'Letras';

  @override
  String get setHeaderPerformance => 'Desempenho';

  @override
  String get setHeaderPersonal => 'Personalização';

  @override
  String get setHeaderPlayback => 'Reprodução';

  @override
  String setLastTiming(String seconds) {
    return 'Último: $seconds s';
  }

  @override
  String get setLyricsSubtitle =>
      'Letras sincronizadas do LRCLIB (lrclib.net) para a tela de letra e o karaokê. As já salvas aparecem mesmo com isto desligado e sem internet.';

  @override
  String get setLyricsTitle => 'Buscar letras na internet';

  @override
  String get setNameEmpty => 'Sem nome: a saudação é só \"Boa tarde\"';

  @override
  String get setNameHint => 'Como você quer que a gente te cumprimente';

  @override
  String get setNameTitle => 'Seu nome';

  @override
  String get setNoCutsTitle => 'Que a música não pare';

  @override
  String get setNoDataYet => 'Ainda não há dados';

  @override
  String get setOnlineCoversSubtitle =>
      'Para a música do celular sem capa: as capas são buscadas por título e artista (Deezer, iTunes ou YouTube) e salvas para ver sem internet.';

  @override
  String get setOnlineCoversTitle => 'Buscar capas na internet';

  @override
  String get setPrefetchSubtitle =>
      'Ao pesquisar, prepara o primeiro resultado em segundo plano para que comece mais rápido. Usa um pouco mais de bateria e dados.';

  @override
  String get setPrefetchTitle => 'Pré-carregar o primeiro resultado';

  @override
  String get setStartTimes => 'Tempos de início';

  @override
  String get setTitle => 'Ajustes';

  @override
  String setYtInfo(String when) {
    return 'O YouTube muda com frequência. Se algo parar de tocar, atualize.\nÚltima verificação: $when';
  }

  @override
  String get setYtNever => 'nunca';

  @override
  String get setYtUpdate => 'Atualizar YouTube (yt-dlp)';

  @override
  String setYtUpdateFailed(String error) {
    return 'Não foi possível atualizar: $error';
  }

  @override
  String get setYtUpdating => 'Atualizando…';

  @override
  String get shellAdjust => 'Ajustar';

  @override
  String get shellBatteryText =>
      'O HyperOS pode fechar o BunkerAudio para economizar bateria e cortar a música. Ajuste em 1 minuto para isso não acontecer.';

  @override
  String get shellBatteryTitle => 'Você ouve com a tela desligada?';

  @override
  String get shellHome => 'Início';

  @override
  String get shellLibrary => 'Biblioteca';

  @override
  String get shellNotNow => 'Agora não';

  @override
  String get shellRadio => 'Rádio';

  @override
  String get shellSearch => 'Buscar';

  @override
  String get shellSettings => 'Ajustes';

  @override
  String get sleepEnd => 'Fim';

  @override
  String get sleepEndOfTrack => 'Quando a música terminar';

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
  String get sleepOff => 'Timer desligado';

  @override
  String get sleepPausesAtEnd => 'A música vai pausar quando a música terminar';

  @override
  String sleepPausesIn(int minutes) {
    return 'A música vai pausar em $minutes min';
  }

  @override
  String get sleepSubtitle =>
      'O volume diminui aos poucos nos últimos 30 segundos e depois pausa.';

  @override
  String get sleepTitle => 'Timer para dormir';

  @override
  String get sleepTooltipEnd => 'Vai pausar quando a música terminar';

  @override
  String sleepTooltipIn(String time) {
    return 'Vai pausar em $time';
  }

  @override
  String get sleepTurnOff => 'Desligar timer';

  @override
  String get trackAddToPlaylist => 'Adicionar a uma playlist';

  @override
  String get trackAddToQueue => 'Adicionar à fila';

  @override
  String get trackAddToQueueDone => 'Adicionada ao fim da fila';

  @override
  String trackArtistRadio(String artist) {
    return 'Rádio de $artist';
  }

  @override
  String get trackCancelDownload => 'Cancelar download';

  @override
  String get trackDeleteDownload => 'Apagar download';

  @override
  String get trackDeleteDownloadHint => 'Vai continuar tocando pela internet';

  @override
  String get trackDownload => 'Baixar';

  @override
  String get trackDownloadDeleted => 'Download apagado';

  @override
  String get trackDownloadError => 'Erro';

  @override
  String get trackDownloaded => 'Baixada';

  @override
  String trackDownloading(String title) {
    return 'Baixando \"$title\"';
  }

  @override
  String get trackGenre => 'Gênero';

  @override
  String get trackLabelFullAlbum => 'Álbum completo';

  @override
  String get trackLabelLive => 'Ao vivo';

  @override
  String get trackLike => 'Curtir';

  @override
  String get trackLiked => 'Adicionada às Curtidas';

  @override
  String trackMoreFrom(String artist) {
    return 'Buscar mais de $artist';
  }

  @override
  String get trackMoreOptions => 'Mais opções';

  @override
  String get trackNoGenre => 'Sem gênero';

  @override
  String get trackPlayNext => 'Tocar em seguida';

  @override
  String get trackPlayNextDone => 'Vai tocar depois da atual';

  @override
  String get trackPreparing => 'Preparando';

  @override
  String trackPreparingAudio(int seconds) {
    return 'Preparando áudio… $seconds s';
  }

  @override
  String get trackUpdatingEngine => 'Atualizando o motor do YouTube…';

  @override
  String get trackQueued => 'Na fila';

  @override
  String get trackRemoveFromPlaylist => 'Remover desta playlist';

  @override
  String get trackRetryDownload => 'Tentar baixar de novo';

  @override
  String get trackSaving => 'Salvando';

  @override
  String get trackStartRadio => 'Iniciar rádio';

  @override
  String get trackStartRadioHint => 'Esta música e outras parecidas, sem fim';

  @override
  String get trackUnlike => 'Remover das Curtidas';

  @override
  String get trackUnliked => 'Removida das Curtidas';

  @override
  String get updateCheck => 'Buscar atualizações';

  @override
  String updateCheckFailed(String error) {
    return 'Não foi possível verificar: $error';
  }

  @override
  String get updateChecking => 'Buscando…';

  @override
  String get updateDownloadApk => 'Baixar APK';

  @override
  String updateDownloadApkSize(int mb) {
    return 'Baixar APK ($mb MB)';
  }

  @override
  String updateHttpError(int code) {
    return 'O GitHub respondeu $code. Tente mais tarde.';
  }

  @override
  String get updateInstallHint =>
      'Depois de baixar, abra o APK pelas notificações ou pela pasta Downloads para instalar. Suas curtidas, playlists e downloads são mantidos.';

  @override
  String get updateLater => 'Mais tarde';

  @override
  String get updateNews => 'Novidades';

  @override
  String get updateNoNotes => 'Sem descrição.';

  @override
  String get updateNoReleases => 'Ainda não há versões publicadas.';

  @override
  String get updateNoRepo =>
      'As atualizações chegarão quando o repositório for publicado no GitHub.';

  @override
  String get updateOffline => 'Sem conexão com a internet.';

  @override
  String get updateTimeout => 'O GitHub não respondeu. Tente mais tarde.';

  @override
  String get updateTitle => 'Há uma nova versão';

  @override
  String updateUpToDate(String current) {
    return 'Você tem a versão mais recente ($current).';
  }

  @override
  String updateVersionLine(String version, String current) {
    return 'Versão $version · você tem a $current';
  }

  @override
  String get updateViewGithub => 'Ver no GitHub';

  @override
  String get welcomeLyricsText =>
      'Letras sincronizadas que avançam com a música.';

  @override
  String get welcomeLyricsTitle => 'Letras e karaokê';

  @override
  String get welcomeNameHint => 'Seu nome (opcional)';

  @override
  String get welcomeNameLabel => 'Como você quer que a gente te cumprimente?';

  @override
  String get welcomeNamePrivacy => 'Seu nome fica salvo só neste celular.';

  @override
  String get welcomeRadioText =>
      'Gire o globo e ouça rádios ao vivo de qualquer cidade.';

  @override
  String get welcomeRadioTitle => 'Rádio do mundo todo';

  @override
  String get welcomeStart => 'Começar';

  @override
  String get welcomeSubtitle => 'Grátis, sem anúncios e de código aberto.';

  @override
  String get welcomeTitle => 'Boas-vindas ao BunkerAudio';

  @override
  String get welcomeYtText => 'Pesquise, ouça e baixe para ouvir sem internet.';

  @override
  String get welcomeYtTitle => 'Música do YouTube';

  @override
  String get worldAll => 'Todos';

  @override
  String get worldByCountry => 'Rádios por país';

  @override
  String get worldContinentAfrica => 'África';

  @override
  String get worldContinentAsia => 'Ásia';

  @override
  String get worldContinentCentralAmerica => 'América Central e Caribe';

  @override
  String get worldContinentEurope => 'Europa';

  @override
  String get worldContinentNorthAmerica => 'América do Norte';

  @override
  String get worldContinentOceania => 'Oceania';

  @override
  String get worldContinentOther => 'Outros';

  @override
  String get worldContinentSouthAmerica => 'América do Sul';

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
  String get worldCountriesError =>
      'Não foi possível carregar a lista de países.';

  @override
  String worldMostPlayed(String name, int count) {
    return 'As mais ouvidas de $name ($count)';
  }

  @override
  String get worldNoMatch => 'Nenhum país encontrado.';

  @override
  String get worldNoStations => 'Não há emissoras deste país.';

  @override
  String worldNowYourCountry(String name) {
    return '$name agora é seu país no Rádio.';
  }

  @override
  String get worldRandomStation => 'Emissora aleatória';

  @override
  String worldSearchHint(String countries, String stations) {
    return 'Buscar país ($countries, $stations)';
  }

  @override
  String worldStations(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted emissoras',
      one: '1 emissora',
    );
    return '$_temp0';
  }

  @override
  String get worldSurprise => 'Me surpreenda';

  @override
  String get worldSurpriseError =>
      'Não foi possível buscar emissoras. Verifique sua conexão.';

  @override
  String get worldTitle => 'Explorar o mundo';

  @override
  String get worldUseAsMyCountry => 'Usar como meu país';

  @override
  String get worldYourCountry => 'Seu país';

  @override
  String get ytAlbumsAndSingles => 'Álbuns e singles';

  @override
  String get ytAlreadyLatest => 'Você já tem a versão mais recente';

  @override
  String get ytEmptyPlaylist => 'Playlist vazia';

  @override
  String get ytEmptyPlaylistText =>
      'Esta playlist não tem músicas disponíveis.';

  @override
  String get ytErrorNetwork =>
      'Sem conexão com a internet. Verifique seu Wi-Fi ou seus dados móveis e tente de novo.';

  @override
  String get ytErrorRejected =>
      'O YouTube recusou a solicitação. Tente \"Atualizar YouTube (yt-dlp)\" nas Configurações.';

  @override
  String get ytErrorUnavailable => 'Este vídeo não está disponível.';

  @override
  String get ytPlaylistKind => 'Playlist do YouTube';

  @override
  String get ytSongs => 'Músicas';

  @override
  String get ytSourceDownloaded => 'baixada';

  @override
  String get ytSourceMemory => 'salvo';

  @override
  String get ytSourcePhone => 'do celular';

  @override
  String get ytSourcePrefetched => 'pré-carregado';

  @override
  String get ytSourcePrefetching => 'pré-carregando';

  @override
  String get ytSourceRadio => 'rádio';

  @override
  String get ytStartRadio => 'Iniciar rádio';

  @override
  String get ytUpdateFailed => 'Não foi possível atualizar';

  @override
  String ytUpdatedTo(String version) {
    return 'Atualizado para $version';
  }
}
