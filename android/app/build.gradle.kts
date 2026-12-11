import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firma de la versión release (ADR 0010). android/key.properties NO se
// versiona (.gitignore) y apunta a una llave guardada fuera del repo.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) FileInputStream(file).use { load(it) }
}
val hasReleaseKey = keystoreProperties.getProperty("storeFile") != null

// Solo para comprobar la compilación release en esta Mac sin la llave real:
// GAINZWARE_DEBUG_SIGNING=1. Nunca instales en el teléfono un APK así: al
// cambiar luego a la llave real habría que desinstalar y se borrarían los datos.
val allowDebugSigning = System.getenv("GAINZWARE_DEBUG_SIGNING") == "1"

android {
    namespace = "dev.gainzware.gainzware"
    // Health Connect (paquete health 14) exige compilar con la API 37.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Lo pide flutter_local_notifications para las notificaciones programadas.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Identidad de la app para Android: NO se cambia nunca. Otro id = otra app
        // (los datos cifrados de esta no pasarían a la nueva).
        applicationId = "dev.gainzware.gainzware"
        // Health Connect (paquete health) necesita Android 8+. El Motorola usa Android 15.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // De `version:` en pubspec.yaml (1.0.0+1 → versionName 1.0.0, versionCode 1).
        // Cada APK que instales encima debe tener un versionCode mayor.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                // Admite "~/" para no escribir tu usuario en el archivo.
                storeFile = file(keystoreProperties.getProperty("storeFile").let {
                    if (it.startsWith("~/")) System.getProperty("user.home") + it.substring(1) else it
                })
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
        }
    }
}

// Sin llave real, una compilación release falla en vez de firmar con la de
// depuración: ese APK no se podría actualizar luego sin borrar los datos.
// Solo afecta a tareas release; `flutter run` (debug) sigue igual.
gradle.taskGraph.whenReady {
    val wantsRelease = allTasks.any { it.project == project && it.name.endsWith("Release") }
    if (wantsRelease && !hasReleaseKey && !allowDebugSigning) {
        throw GradleException(
            "Falta android/key.properties. Sigue docs/instalar-en-android.md para crear la llave de firma."
        )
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
