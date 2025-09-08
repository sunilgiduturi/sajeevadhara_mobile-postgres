plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.penielprayer.sajeevadhara_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.0.13004108"

    signingConfigs {
        create("release") {
            keyAlias = "upload"
            keyPassword = "Smzsm3#nn"
            storeFile = file("/Users/sunil/upload-keystore.jks")
            storePassword = "Smzsm3#nn"
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.penielprayer.sajeevadhara_mobile"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}
