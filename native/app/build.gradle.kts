plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "app.nobax.app"
    compileSdk = 34

    defaultConfig {
        applicationId = (project.findProperty("appid") as String?) ?: "app.nobax.app"
        minSdk = 26
        targetSdk = 34
        versionCode = (project.findProperty("vcode") as String?)?.toIntOrNull() ?: 1
        versionName = "1.0"
    }

    signingConfigs {
        if (project.hasProperty("ks")) {
            create("rel") {
                storeFile = file(project.property("ks") as String)
                storePassword = "nobax123"
                keyAlias = "nb"
                keyPassword = "nobax123"
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            if (project.hasProperty("ks")) {
                signingConfig = signingConfigs.getByName("rel")
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }
}
