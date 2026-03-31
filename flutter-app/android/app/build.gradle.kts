plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val androidApplicationId = "com.nobrakes.android.powdermeter"

val googleServicesFiles = buildList {
    val rootConfig = file("google-services.json")
    if (rootConfig.exists()) {
        add(rootConfig)
    }
    addAll(fileTree("src") { include("**/google-services.json") }.files)
}

val hasGoogleServicesConfig =
    googleServicesFiles.isNotEmpty()

val hasMatchingGoogleServicesPackage =
    googleServicesFiles.any { config ->
        config.readText().contains("\"package_name\": \"$androidApplicationId\"")
    }

if (hasGoogleServicesConfig && hasMatchingGoogleServicesPackage) {
    apply(plugin = "com.google.gms.google-services")
} else if (hasGoogleServicesConfig) {
    logger.lifecycle(
        "google-services.json found, but none match applicationId=$androidApplicationId; " +
            "skipping com.google.gms.google-services plugin.",
    )
} else {
    logger.lifecycle(
        "google-services.json not found in android/app; skipping com.google.gms.google-services plugin.",
    )
}

android {
    namespace = "com.nobrakes.android.powdermeter"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = androidApplicationId
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}
