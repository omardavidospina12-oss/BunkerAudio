/// Datos de la app y de su repositorio público.
library;

const appName = 'BunkerAudio';

/// Autor de DR Music Free, la app original en la que se basa esta (GPL-3.0: el crédito se conserva).
const appAuthor = 'Código Dan';

/// Código de la app original.
const originalName = 'DR Music Free';
const originalRepoUrl = 'https://github.com/codigodan/dr-music-android';

/// Repositorio propio de BunkerAudio en GitHub. Al publicarlo, poner aquí el dueño y el nombre, y
/// [_repoPublished] en true: vuelven el aviso de versiones nuevas y el enlace al código.
const githubOwner = 'TU-USUARIO';
const githubRepoName = 'bunkeraudio';

/// Repositorio público: la app busca actualizaciones en su último Release
/// (api.github.com/repos/…/releases/latest) y muestra el enlace al código.
const _repoPublished = false;

const String? _githubRepo = _repoPublished ? '$githubOwner/$githubRepoName' : null;

/// Solo para pruebas: --dart-define=UPDATE_REPO=usuario/repositorio.
const _repoForTests = String.fromEnvironment('UPDATE_REPO');

String? get githubRepo => _repoForTests.isNotEmpty ? _repoForTests : _githubRepo;

String? get repoUrl => githubRepo == null ? null : 'https://github.com/$githubRepo';

/// Donaciones voluntarias: botón "Invítame un café" en Acerca de (se oculta si ambos son null).
// ignore: unnecessary_nullable_for_final_variable_declarations
const String? koFiUrl = null;

/// Llave Bre-B tipo alias (nunca el número de celular).
const String? breBKey = null;

bool get donationsEnabled => koFiUrl != null || breBKey != null;
