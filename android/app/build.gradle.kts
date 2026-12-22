import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Llave de firma de release (la tuya; guárdala bien: sin ella no hay actualizaciones). Nunca va en git:
// - GitHub Actions: variables de entorno que vienen de los secretos del repositorio.
// - En el PC: android/key.properties (ignorado por git) con storeFile, storePassword,
//   keyAlias y keyPassword.
// Sin ninguna de las dos, el release se firma con la llave de depuración (solo para pruebas).
val keyProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) FileInputStream(f).use { load(it) }
}
fun signingValue(env: String, prop: String): String? =
    System.getenv(env)?.takeIf { it.isNotBlank() } ?: keyProperties.getProperty(prop)
val releaseStoreFile = signingValue("DRMUSIC_KEYSTORE_PATH", "storeFile")

android {
    namespace = "com.drmusic.free"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Id propio: se instala junto a DR Music Free, sin tocar sus datos. El namespace (las clases
        // de Kotlin) sigue siendo com.drmusic.free: no se ve desde fuera.
        applicationId = "com.bunkeraudio.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // yt-dlp (Python) solo se incluye para estas arquitecturas.
        // Prueba F1: solo arm64 (Redmi Note 15). En F5 se generan APK por arquitectura.
        ndk {
            // DRMUSIC_ABIS (solo pruebas): p. ej. "x86_64" para el emulador de GitHub Actions.
            abiFilters += (System.getenv("DRMUSIC_ABIS")?.split(",") ?: listOf("arm64-v8a"))
        }
        // DRMUSIC_ID_SUFFIX (solo pruebas): instala una copia aparte (p. ej. ".prueba") para probar
        // una instalación nueva sin tocar la app ni los datos de quien la usa.
        System.getenv("DRMUSIC_ID_SUFFIX")?.takeIf { it.isNotBlank() }?.let { applicationIdSuffix = it }
    }

    // youtubedl-android necesita que las librerías nativas (Python, QuickJS)
    // se extraigan al instalar la app.
    packaging {
        jniLibs {
            useLegacyPackaging = true
            // El módulo FFmpeg trae otras arquitecturas que abiFilters no quita.
            // Mientras se pruebe solo en arm64 se excluyen (en F5: un APK por arquitectura).
            val keep = System.getenv("DRMUSIC_ABIS")?.split(",") ?: listOf("arm64-v8a")
            excludes += listOf("armeabi-v7a", "x86_64", "x86", "arm64-v8a").filter { it !in keep }.map { "lib/$it/**" }
        }
    }

    signingConfigs {
        if (releaseStoreFile != null) {
            create("release") {
                storeFile = file(releaseStoreFile)
                storePassword = signingValue("DRMUSIC_KEYSTORE_PASSWORD", "storePassword")
                keyAlias = signingValue("DRMUSIC_KEY_ALIAS", "keyAlias")
                keyPassword = signingValue("DRMUSIC_KEY_PASSWORD", "keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (releaseStoreFile != null) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // R8: reglas propias para yt-dlp (ver proguard-rules.pro).
            isMinifyEnabled = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // yt-dlp + Python + QuickJS para Android (GPL-3.0)
    // https://github.com/yausername/youtubedl-android
    implementation("io.github.junkfood02.youtubedl-android:library:0.18.1")
    // FFmpeg para las descargas: M4A estándar con título, artista y carátula
    implementation("io.github.junkfood02.youtubedl-android:ffmpeg:0.18.1")
}
