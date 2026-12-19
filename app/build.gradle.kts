import java.util.Properties

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.kotlin.serialization)
}

android {
    namespace = "com.citonsong.app"
    compileSdk = 36

    defaultConfig {
        applicationId = "com.citonsong.app"
        minSdk = 26
        targetSdk = 36
        versionCode = 1
        versionName = "1.0.0-demo"
    }

    // 签名口令读取链：命令行 -P 属性 → 环境变量 → local.properties(已 gitignore)。
    // 严禁明文写进版本库（复盘报告 2026-11-24 特别提示第 1 条）。
    val localProps = Properties()
    val localFile = rootProject.file("local.properties")
    if (localFile.exists()) localFile.inputStream().use { localProps.load(it) }
    fun signingSecret(key: String): String {
        val v: String? = (project.findProperty(key) as String?)
            ?: System.getenv(key)
            ?: localProps.getProperty(key)
        return v?.takeIf { it.isNotBlank() && it != "***" }
            ?: error("未提供签名口令 $key：请通过 -P$key=*** / 环境变量 $key / local.properties(不入库) 注入，勿将明文口令提交至版本库")
    }

    signingConfigs {
        create("release") {
            storeFile = file("release/citonsong-release.keystore")
            storePassword = signingSecret("CITONSONG_STORE_PASSWORD")
            keyAlias = "citonsong"
            keyPassword = signingSecret("CITONSONG_KEY_PASSWORD")
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            signingConfig = signingConfigs.getByName("release")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        compose = true
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.navigation.compose)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)

    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.ui.graphics)
    implementation(libs.androidx.compose.ui.tooling.preview)
    implementation(libs.androidx.compose.material3)
    implementation(libs.androidx.compose.material.icons)
    debugImplementation(libs.androidx.compose.ui.tooling)

    implementation(libs.androidx.media3.exoplayer)
    implementation(libs.androidx.media3.session)
    implementation(libs.androidx.media3.common)

    implementation(libs.androidx.datastore.preferences)
    implementation(libs.kotlinx.serialization.json)
    implementation(libs.kotlinx.coroutines.android)
}