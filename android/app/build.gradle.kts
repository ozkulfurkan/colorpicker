plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Yükleme (upload) anahtarı yalnız ortam değişkeninden okunur; depoda ne
// anahtar ne parola durur (docs/ANDROID.md 3). Değişken yoksa sürüm derlemesi
// imzasızdır ve Play'e yüklenemez.
val imzaDosyasi: String? = System.getenv("ANDROID_IMZA_DOSYASI")

android {
    namespace = "com.ozkultermoplastik.renkRecetesi"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // iOS paket kimliğiyle aynı. Play'e ilk yüklemeden sonra değişemez.
        applicationId = "com.ozkultermoplastik.renkRecetesi"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!imzaDosyasi.isNullOrEmpty()) {
            create("yukleme") {
                storeFile = file(imzaDosyasi)
                storePassword = System.getenv("ANDROID_IMZA_PAROLASI")
                keyAlias = "yukleme"
                keyPassword = System.getenv("ANDROID_IMZA_PAROLASI")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("yukleme")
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
