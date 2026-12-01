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

    signingConfigs {
        create("release") {
            // 口令必须走环境变量，严禁明文写进版本库（复盘报告 2026-11-24 特别提示第 1 条）。
            // 本地构建：gradle -PCITONSONG_STORE_PASSWORD=xxx -PCITONSONG_KEY_PASSWORD=xxx assembleRelease
            // 或写入 local.properties（已被 .gitignore 排除）：
            //   CITONSONG_STORE_PASSWORD=xxx
            //   CITONSONG_KEY_PASSWORD=xxx
            storeFile = file("release/citonsong-release.keystore")
            storePassword = project.findProperty("CITONSONG_STORE_PASSWORD") as String?
                ?: System.getenv("CITONSONG_STORE_PASSWORD")
                ?: error("未提供签名口令：请通过环境变量 CITONSONG_STORE_PASSWORD 或 -PCITONSONG_STORE_PASSWORD 注入，勿将明文口令提交至版本库")
            keyAlias = "citonsong"
            keyPassword = project.findProperty("CITONSONG_KEY_PASSWORD") as String?
                ?: System.getenv("CITONSONG_KEY_PASSWORD")
                ?: error("未提供签名口令：请通过环境变量 CITONSONG_KEY_PASSWORD 或 -PCITONSONG_KEY_PASSWORD 注入，勿将明文口令提交至版本库")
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