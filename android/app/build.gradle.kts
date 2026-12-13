plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseStore = System.getenv("CRISPER_ANDROID_KEYSTORE")
val releaseStorePassword = System.getenv("CRISPER_ANDROID_STORE_PASSWORD")
val releaseKeyAlias = System.getenv("CRISPER_ANDROID_KEY_ALIAS")
val releaseKeyPassword = System.getenv("CRISPER_ANDROID_KEY_PASSWORD")
val hasReleaseKey = listOf(releaseStore, releaseStorePassword, releaseKeyAlias, releaseKeyPassword).all { !it.isNullOrBlank() }
require(listOf(releaseStore, releaseStorePassword, releaseKeyAlias, releaseKeyPassword).all { it.isNullOrBlank() } || hasReleaseKey) {
    "Set all four CRISPER_ANDROID signing variables, or none for a local debug-signed build."
}

android {
    namespace = "com.crispstrobe.crisperplayer"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.crispstrobe.crisperplayer"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Use the minimum supported by this Flutter SDK and its plugins.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // `flutter build --target-platform` limits Flutter's own libraries, and
    // the Flutter Gradle plugin resets defaultConfig abiFilters to every ABI
    // it supports, so plugin libraries (sqlite3, the DSP library, jni,
    // datastore) were still packaged for armeabi-v7a. Exclude the ABIs that
    // were not requested at packaging time, which the plugin does not touch.
    // Without the property (IDE builds) nothing is excluded.
    val requestedAbis = (project.findProperty("target-platform") as String?)
        ?.split(",")
        ?.mapNotNull {
            when (it.trim()) {
                "android-arm" -> "armeabi-v7a"
                "android-arm64" -> "arm64-v8a"
                "android-x64" -> "x86_64"
                "android-x86" -> "x86"
                else -> null
            }
        }
        .orEmpty()
    if (requestedAbis.isNotEmpty()) {
        packaging {
            jniLibs {
                for (abi in listOf("armeabi-v7a", "arm64-v8a", "x86_64", "x86")) {
                    if (abi !in requestedAbis) excludes += "lib/$abi/**"
                }
            }
        }
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(releaseStore!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // Public release CI requires the dedicated persistent release key.
            // Local unsigned configuration retains the debug key for testing.
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
            isMinifyEnabled = true
            isShrinkResources = true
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
