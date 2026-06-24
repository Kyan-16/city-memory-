pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
        maven { url = uri("https://mirrors.tuna.tsinghua.edu.cn/flutter/download.flutter.io") }
        google()
        mavenCentral()
        gradlePluginPortal()
        // 百度地图 Maven 仓库
        maven { url = uri("https://mapapi.bdimg.com/repository/maven-releases/") }
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        // Flutter 中国镜像 - 用于下载 Flutter 引擎依赖
        maven { url = uri("https://storage.flutter-io.cn/download.flutter.io") }
        // Flutter 清华镜像
        maven { url = uri("https://mirrors.tuna.tsinghua.edu.cn/flutter/download.flutter.io") }
        // 阿里云镜像
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
        // 官方仓库
        google()
        mavenCentral()
        // JitPack 仓库 - 用于 image_cropper 等第三方库
        maven { url = uri("https://jitpack.io") }
        // 百度地图 Maven 仓库 - 放在最后，仅用于百度地图 SDK
        maven {
            url = uri("https://mapapi.bdimg.com/repository/maven-releases/")
            isAllowInsecureProtocol = true
            content {
                // 限制只从百度仓库下载百度地图相关依赖
                includeGroupByRegex("com\\.baidu\\..*")
                includeGroupByRegex("com\\.bdmapapi\\..*")
            }
        }
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "3.29.0"
    id("com.android.application") version "8.9.0" apply false
    id("org.jetbrains.kotlin.android") version "2.1.20" apply false
}

include(":app")
