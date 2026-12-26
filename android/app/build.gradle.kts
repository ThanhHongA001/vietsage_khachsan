import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.example.vietsage_khachsan"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.vietsage_khachsan"
        minSdk = maxOf(flutter.minSdkVersion, 21)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    packaging {
        jniLibs {
            excludes += setOf(
                "lib/x86/**",
                "lib/x86_64/**",
                "lib/armeabi/**",
                "lib/armeabi-v7a/**",
            )
        }
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = false
            isShrinkResources = false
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

val scanRustSource = rootProject.file("../rust/scan_core")
val scanRustOutput = layout.buildDirectory.dir("generated/scanRust/jniLibs")
val scanRustTarget = layout.buildDirectory.dir("scanRustCargo")
val androidNdk = androidComponents.sdkComponents.ndkDirectory
val buildScanRust by tasks.registering(Exec::class) {
    val target = "aarch64-linux-android"
    val cargoOutput = scanRustTarget.get().asFile
    val library = scanRustOutput.map { it.file("arm64-v8a/libvietsage_scan.so") }
    inputs.dir(scanRustSource)
    inputs.property("ndkVersion", android.ndkVersion.orEmpty())
    outputs.file(library)
    workingDir(scanRustSource)
    commandLine("cargo", "build", "--locked", "--release", "--target", target,
        "--target-dir", cargoOutput.absolutePath)
    doFirst {
        val host = System.getProperty("os.name").lowercase()
        val prebuilt = when {
            host.startsWith("windows") -> "windows-x86_64"
            host.startsWith("mac") -> "darwin-x86_64"
            else -> "linux-x86_64"
        }
        val clang = if (host.startsWith("windows")) "clang.exe" else "clang"
        val linker = androidNdk.get().file("toolchains/llvm/prebuilt/$prebuilt/bin/$clang")
        environment("CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER", linker.asFile.absolutePath)
        environment("CARGO_TARGET_AARCH64_LINUX_ANDROID_RUSTFLAGS", "-C link-arg=--target=${target}21")
    }
    doLast {
        cargoOutput.resolve("$target/release/libvietsage_scan.so")
            .copyTo(library.get().asFile, overwrite = true)
    }
}

android.sourceSets.getByName("main").jniLibs.srcDir(scanRustOutput.get().asFile)
tasks.named("preBuild").configure { dependsOn(buildScanRust) }
