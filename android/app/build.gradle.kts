plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.or.crypto_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true

        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.or.crypto_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // ⚠️ SIGNING CONFIGURATION - READY FOR PRODUCTION
    // TODO: Before production release:
    // 1. Create keystore: keytool -genkey -v -keystore ~/crypto-app-release-key.jks ...
    // 2. Copy android/key.properties.example to android/key.properties
    // 3. Fill in keystore credentials in key.properties
    // 4. Uncomment the signing configuration below
    // 5. Remove debug signing config from release buildType
    
    // val keystorePropertiesFile = rootProject.file("key.properties")
    // val keystoreProperties = java.util.Properties()
    // if (keystorePropertiesFile.exists()) {
    //     keystoreProperties.load(java.io.FileInputStream(keystorePropertiesFile))
    // }
    
    // signingConfigs {
    //     create("release") {
    //         keyAlias = keystoreProperties["keyAlias"] as String
    //         keyPassword = keystoreProperties["keyPassword"] as String
    //         storeFile = file(keystoreProperties["storeFile"] as String)
    //         storePassword = keystoreProperties["storePassword"] as String
    //     }
    // }

    buildTypes {
        release {
            // ⚠️ WARNING: Currently using debug keys for release builds
            // Replace with release signing config before production release
            // TODO: Uncomment after setting up keystore:
            // signingConfig = signingConfigs.getByName("release")
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
dependencies {


    // YENİ SATIRI BURAYA EKLEYİN
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")// Parantezlere dikkat edin
    implementation("org.jetbrains.kotlin:kotlin-stdlib:1.9.24")
}