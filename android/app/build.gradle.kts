import java.security.KeyStore
import java.security.cert.X509Certificate

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val distribution = providers.environmentVariable("COGNIVIA_ANDROID_DISTRIBUTION")
    .orElse(providers.gradleProperty("cogniviaDistribution"))
    .getOrElse("qa")
require(distribution in setOf("qa", "store")) { "Use COGNIVIA_ANDROID_DISTRIBUTION=qa or store." }
val storeRelease = distribution == "store"
val releaseBundleRequested = gradle.startParameter.taskNames.any {
    it.substringAfterLast(':').equals("bundleRelease", ignoreCase = true)
}
require(storeRelease || !releaseBundleRequested) {
    "Store bundles require COGNIVIA_ANDROID_DISTRIBUTION=store and the approved Android signing inputs. Use a release APK for local QA."
}

fun storeInput(name: String): String = providers.environmentVariable(name).orNull
    ?.takeIf { it.isNotBlank() }
    ?: error("The Android store build requires $name.")

val storeApplicationId = if (storeRelease) storeInput("COGNIVIA_ANDROID_APPLICATION_ID") else null
if (storeApplicationId != null) {
    require(Regex("[A-Za-z][A-Za-z0-9_]*(\\.[A-Za-z][A-Za-z0-9_]*)+").matches(storeApplicationId) &&
        !storeApplicationId.startsWith("com.example.", ignoreCase = true)) {
        "Provide the approved Android store application ID."
    }
}

android {
    namespace = "com.example.cognivia"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = storeApplicationId ?: "com.example.cognivia"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (storeRelease) {
        signingConfigs.create("store") {
            val file = file(storeInput("COGNIVIA_ANDROID_KEYSTORE"))
            val password = storeInput("COGNIVIA_ANDROID_STORE_PASSWORD")
            val alias = storeInput("COGNIVIA_ANDROID_KEY_ALIAS")
            val keySecret = storeInput("COGNIVIA_ANDROID_KEY_PASSWORD")
            require(file.isFile) { "The configured Android signing keystore was not found." }
            val keystore = try {
                KeyStore.getInstance(file, password.toCharArray())
            } catch (_: Exception) {
                error("The configured Android signing keystore could not be opened.")
            }
            val certificate = keystore.getCertificate(alias) as? X509Certificate
            require(certificate != null && keystore.isKeyEntry(alias)) {
                "The configured Android key alias must identify a private signing key."
            }
            require(!certificate.subjectX500Principal.name.contains("CN=Android Debug", ignoreCase = true)) {
                "An Android debug certificate cannot sign the store build."
            }
            storeFile = file
            storePassword = password
            keyAlias = alias
            keyPassword = keySecret
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (storeRelease) "store" else "debug")
            if (!storeRelease) versionNameSuffix = "-qa"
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
