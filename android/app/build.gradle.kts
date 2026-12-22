import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Kunci rilis dibaca dari android/key.properties (tidak masuk git).
// Kalau file itu tidak ada, build rilis tetap ditandatangani kunci debug.
val kunciRilis = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "id.pengajian.absensi_pengajian"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "id.pengajian.absensi_pengajian"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26 // Android 8.0, sesuai rancangan
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["labelApp"] = "Absensi Pengajian"
    }

    signingConfigs {
        if (kunciRilis.isNotEmpty()) {
            create("rilis") {
                storeFile = file(kunciRilis.getProperty("storeFile"))
                storePassword = kunciRilis.getProperty("storePassword")
                keyAlias = kunciRilis.getProperty("keyAlias")
                keyPassword = kunciRilis.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        // Build debug terpasang sebagai app terpisah ("Absensi (dev)", data
        // sendiri), jadi bisa diuji di HP yang sudah memasang versi Play
        // Store tanpa uninstall.
        debug {
            applicationIdSuffix = ".dev"
            manifestPlaceholders["labelApp"] = "Absensi (dev)"
        }
        // Build profile (performa mendekati rilis) juga terpasang sebagai app
        // dev, supaya beban CPU/baterai bisa diukur tanpa menimpa versi Play
        // Store.
        getByName("profile") {
            applicationIdSuffix = ".dev"
            manifestPlaceholders["labelApp"] = "Absensi (dev)"
        }
        release {
            signingConfig = if (kunciRilis.isNotEmpty()) {
                signingConfigs.getByName("rilis")
            } else {
                signingConfigs.getByName("debug")
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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
