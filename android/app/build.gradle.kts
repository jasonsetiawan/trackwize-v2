import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing (M1). `android/key.properties` is gitignored and holds the
// path to the upload keystore and its passwords:
//
//   storeFile=C:/path/outside/the/repo/trackwize-upload.jks
//   storePassword=...
//   keyAlias=upload
//   keyPassword=...
//
// On the owner's machine the owner writes it; in CI, release.yml writes it from
// the repository secrets. Android only installs an update if it is signed with
// the same key as the installed app, so this key must never change or be lost.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKey = keystorePropertiesFile.exists()
if (hasReleaseKey) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    // The package for generated Kotlin/Java code (R, BuildConfig, MainActivity).
    namespace = "com.jasonsetiawan.trackwize"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // The app's identity on the phone (D13, final). Changing it makes a
        // different app: a fresh install with no data.
        applicationId = "com.jasonsetiawan.trackwize"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // From `version: X.Y.Z+N` in pubspec.yaml: versionName = X.Y.Z,
        // versionCode = N (must increase with every release).
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                // file() resolves a relative path against android/app/; an
                // absolute path (a keystore outside the repo) is used as is.
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without key.properties, fall back to the debug key so
            // `flutter run --release` still works on any machine. release.yml
            // refuses to build without the secrets, so a debug-signed APK never
            // reaches a GitHub Release.
            signingConfig =
                if (hasReleaseKey) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
        }
    }
}

flutter {
    source = "../.."
}
