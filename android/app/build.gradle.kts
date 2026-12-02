import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------------------------------------------------------------------------------------------
// Release signing
//
// If a release keystore is configured, `flutter build apk --release` signs with it. Otherwise the
// release APK is signed with the local *debug* key: that APK installs fine via sideloading, but
// (a) it is not suitable for publishing and (b) every machine has its own debug key, so an APK
// built on another machine cannot be installed as an update over it (uninstall first, which
// deletes the app data - export a backup before).
//
// Configuration, in this order of precedence per value:
//   1. android/key.properties (NOT checked in, see .gitignore), keys:
//        storeFile=/absolute/path/to/release.jks      (relative paths resolve against android/)
//        storePassword=...
//        keyAlias=...
//        keyPassword=...
//   2. environment variables NEXART_KEYSTORE_FILE, NEXART_KEYSTORE_PASSWORD, NEXART_KEY_ALIAS,
//      NEXART_KEY_PASSWORD (for CI).
// All four values must be present, otherwise the debug key is used.
// ---------------------------------------------------------------------------------------------
val keyProperties = Properties()
val keyPropertiesFile = rootProject.file("key.properties")
if (keyPropertiesFile.isFile) {
    FileInputStream(keyPropertiesFile).use { keyProperties.load(it) }
}

fun signingValue(propertyName: String, environmentName: String): String? =
    keyProperties.getProperty(propertyName)?.trim()?.takeIf { it.isNotEmpty() }
        ?: System.getenv(environmentName)?.trim()?.takeIf { it.isNotEmpty() }

val releaseStoreFile = signingValue("storeFile", "NEXART_KEYSTORE_FILE")
val releaseStorePassword = signingValue("storePassword", "NEXART_KEYSTORE_PASSWORD")
val releaseKeyAlias = signingValue("keyAlias", "NEXART_KEY_ALIAS")
val releaseKeyPassword = signingValue("keyPassword", "NEXART_KEY_PASSWORD")
val hasReleaseSigning =
    releaseStoreFile != null &&
        releaseStorePassword != null &&
        releaseKeyAlias != null &&
        releaseKeyPassword != null

android {
    namespace = "de.nexart.nexart_cook"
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
        applicationId = "de.nexart.nexart_cook"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // ABIs: intentionally NO `ndk { abiFilters ... }` here. The Flutter Gradle Plugin already
        // restricts every build type to arm64-v8a, armeabi-v7a and x86_64 (a plain
        // `flutter build apk --release` therefore yields one fat APK with exactly these ABIs and
        // drops the 32-bit x86 libraries of the Tesseract AAR). A second, explicit filter here
        // would conflict with `--split-per-abi` (AGP: "Conflicting configuration: abiFilters
        // cannot be present when splits abi filters are set").
    }

    packaging {
        jniLibs {
            // Store .so files uncompressed and page-aligned inside the APK instead of extracting
            // them at install time. Required for 16 KB page-size devices; the arm64-v8a and
            // x86_64 libraries of the Tesseract AAR are 16 KB aligned (see docs/android-build-notes.md).
            useLegacyPackaging = false
        }
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = rootProject.file(releaseStoreFile!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // R8/ProGuard stays off on purpose: the Tesseract AAR accesses Java fields from native
            // code (JNI, e.g. TessBaseAPI.mNativeData) and ships no consumer keep rules, so
            // minification would break OCR at runtime. These explicit values override the
            // `isMinifyEnabled = true` default that the Flutter Gradle Plugin sets for release.
            isMinifyEnabled = false
            isShrinkResources = false

            signingConfig =
                if (hasReleaseSigning) {
                    signingConfigs.getByName("release")
                } else {
                    if (gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }) {
                        logger.warn(
                            "neXart cook: no release keystore configured (android/key.properties or " +
                                "NEXART_KEYSTORE_* environment variables) - signing the release APK " +
                                "with the debug key.",
                        )
                    }
                    signingConfigs.getByName("debug")
                }
        }
    }

    lint {
        // Release APKs are built without the lint-vital pass: it cannot be verified offline here and
        // would only add a way for `flutter build apk --release` to fail on non-functional findings.
        // Run `./gradlew :app:lintRelease` (from android/) when a lint report is wanted.
        checkReleaseBuilds = false
    }
}

dependencies {
    // Vendored Tesseract4Android (com.googlecode.tesseract.android.TessBaseAPI + native libs),
    // taken from the pub package flutter_tesseract_ocr 0.4.31. Used directly via OcrChannel.kt;
    // the Flutter plugin itself is NOT a dependency of this app.
    implementation(files("libs/tesseract4android-release.aar"))
}

flutter {
    source = "../.."
}
