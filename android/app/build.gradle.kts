import java.io.File

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Parses a simple KEY=value `.env` file (lines starting with `#` are
// comments, empty lines are skipped, optional surrounding quotes are
// stripped). Used below to inject the Localytics Android app key into
// `res/values/localytics.xml` at configuration time via `resValue`, so the
// real key never has to live in source.
fun loadDotEnv(file: File): Map<String, String> {
    if (!file.exists()) return emptyMap()
    return file.readLines().mapNotNull { line ->
        val trimmed = line.trim()
        if (trimmed.isEmpty() || trimmed.startsWith("#")) return@mapNotNull null
        val eq = trimmed.indexOf('=')
        if (eq <= 0) return@mapNotNull null
        val key = trimmed.substring(0, eq).trim()
        var value = trimmed.substring(eq + 1).trim()
        if ((value.startsWith("\"") && value.endsWith("\"")) ||
            (value.startsWith("'") && value.endsWith("'"))
        ) {
            value = value.substring(1, value.length - 1)
        }
        key to value
    }.toMap()
}

// `.env` lives at the Flutter project root (two levels up from
// `android/app/`): localytics_flutter_tester/.env
val sampleDotEnv = loadDotEnv(File(rootProject.projectDir.parentFile, ".env"))
val localyticsAndroidAppKey =
    sampleDotEnv["LOCALYTICS_ANDROID_APP_KEY"] ?: "YOUR_ANDROID_APP_KEY"

android {
    namespace = "com.localytics.flutter.localytics_flutter_tester"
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
        applicationId = "com.localytics.flutter.localytics_flutter_tester"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // App key from `.env` (see .env.example at the project root). The
        // Localytics Android SDK reads `ll_app_key` from
        // `res/values/localytics.xml`, but exposing it via `resValue` here
        // keeps the real key out of source control.
        resValue("string", "ll_app_key", localyticsAndroidAppKey)
    }

    buildTypes {
        release {
            // Sample apps sign with the debug keys so `flutter run --release`
            // works out of the box. Production apps must provide their own
            // signing config.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
