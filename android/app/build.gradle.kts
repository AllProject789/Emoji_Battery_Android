import java.text.SimpleDateFormat
import java.util.Date
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

// Release signing: android/key.properties (git-ignored) points at app/Appdata/EmojiBattery.jks.
val keyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "com.emoji.battery.and.icon.changer"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications needs java.time on older Android versions.
        isCoreLibraryDesugaringEnabled = true
    }

    // Isolated notification tests avoid initializing unrelated ad/billing manifest components.
    testOptions {
        unitTests.isIncludeAndroidResources = false
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Play package name (same as the namespace / Kotlin source package).
        applicationId = "com.emoji.battery.and.icon.changer"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = 36
        versionCode = 7
        versionName = "1.6"
    }

    signingConfigs {
        create("release") {
            if (keyProps.containsKey("storeFile")) {
                // storeFile is resolved relative to the app/ module folder.
                storeFile = file(keyProps.getProperty("storeFile"))
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            // Always sign release with the upload key so Play Console accepts the bundle.
            signingConfig = if (keyProps.containsKey("storeFile")) {
                signingConfigs.getByName("release")
            } else {
                throw GradleException("android/key.properties is missing - release must be signed with EmojiBattery.jks")
            }
            // Bundle native debug symbols (libflutter.so etc.) inside the .aab so Play
            // Console can symbolicate native crashes. FULL keeps inline-frame info.
            ndk {
                debugSymbolLevel = "FULL"
            }
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Same Firebase BOM as firebase_core 4.15.2; native closed-app reminder events.
    implementation(platform("com.google.firebase:firebase-bom:34.19.0"))
    implementation("com.google.firebase:firebase-analytics")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.16.1")
    // Match purchases_flutter / purchases_ui_flutter 10.18.1. Await image warming in the SDK's own cache.
    implementation("com.revenuecat.purchases:purchases:10.29.0")
    implementation("com.revenuecat.purchases:purchases-ui:10.29.0")
    implementation("io.coil-kt:coil:2.4.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.6.4")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // Match nutrition_tracker's AdMob mediation integrations. Network mappings
    // and credentials belong to this app's AdMob dashboard, not the manifest.
    // Keep the classic GMA SDK supplied by google_mobile_ads in this project.
    implementation("com.google.ads.mediation:facebook:6.22.0.0")
    implementation("com.google.ads.mediation:applovin:13.6.4.0")
    implementation("com.unity3d.ads:unity-ads:4.20.0")
    implementation("com.google.ads.mediation:unity:4.20.0.1")
}

// RevenueCat UI adds Compose variants to the existing Lifecycle dependency graph.
// Lifecycle 2.11's Compose AARs require API 37 / AGP 9.1; keep these two
// variants compatible with this project's API 36 / AGP 8 toolchain.
configurations.configureEach {
    resolutionStrategy.force(
        "androidx.lifecycle:lifecycle-runtime-compose:2.9.4",
        "androidx.lifecycle:lifecycle-runtime-compose-android:2.9.4",
        "androidx.lifecycle:lifecycle-viewmodel-compose:2.9.4",
        "androidx.lifecycle:lifecycle-viewmodel-compose-android:2.9.4",
    )
}

// Names every APK/AAB output like Emoji_Battery_21_11_2026_3_26_am-release.aab (same approach as meowdoku).
val buildTimestamp = SimpleDateFormat("dd_MM_yyyy_h_mm_a").format(Date()).lowercase()
base {
    archivesName.set("Emoji_Battery_$buildTimestamp")
}
