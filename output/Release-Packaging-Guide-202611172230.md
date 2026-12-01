# 《刺桐弦歌》三端打包交付指南

| 属性 | 内容 |
| --- | --- |
| 文档类型 | 打包交付指南 |
| 版本 | V1.0 |
| 编制日期 | 2026-11-17 |
| 适用对象 | 参赛交付、后续构建运维人员 |

## 1. 交付总览

| 平台 | 交付形态 | 当前状态 | 本机产出 | 说明 |
| --- | --- | --- | --- | --- |
| Android | APK（debug / release 签名） | 工程就绪，签名配置就绪 | 受沙箱阻塞（见第 5 节） | 沙箱外一条命令即可出双包 |
| 鸿蒙 HarmonyOS NEXT | HAP | ArkTS 源码工程就绪（34 文件），曲库资产已拷贝 | hvigor/DevEco 缺失（见第 5 节） | 安装 DevEco Studio 后可构建 |
| iOS | IPA | 无法在本机打包 | **Windows 硬性不可行** | IPA 必须在 macOS + Xcode 构建 |

## 2. Android 打包（APK）

### 2.1 已就位的配置

- 签名密钥库：`app/release/citonsong-release.keystore`（RSA 2048，别名 `citonsong`，有效期 10000 天）
- 签名配置：`app/build.gradle.kts` 已定义 `signingConfigs.release` 并挂接到 `buildTypes.release`
- 签名密码：`gradle.properties`（`CITONSONG_STORE_PASSWORD` / `CITONSONG_KEY_PASSWORD`，当前为演示口令 `[已脱敏]`）

> **安全声明**：该密钥为比赛演示用途的自签名密钥。口令已脱敏不入库（走 `local.properties`/环境变量注入，见 `gradle.properties` 注释）。正式对外发布前必须更换独立密钥（不入库）、正式包名与商户签名。

### 2.2 构建命令（需 JDK 17+ 与 Android SDK、网络可用）

    # 调试包
    gradle assembleDebug
    # 产物：app/build/outputs/apk/debug/app-debug.apk

    # 签名发布包
    gradle assembleRelease
    # 产物：app/build/outputs/apk/release/app-release.apk

或使用 Android Studio：`File > Open` 打开工程根 → 直接运行，或 `Build > Build Bundle(s)/APK(s) > Build APK(s)`。

### 2.3 验证要点

- 安装后进入曲库页应显示 200 条曲目（南音 100 + 闽南语歌曲 100），点播出声、后台播放通知栏可见
- 《天乌乌》《丢丢铜仔》播放页展示"汉字 + 拼音 + 释义"三轨对照歌词
- 长辈模式开关（我的 → 设置）全局字号放大

## 3. 鸿蒙 HarmonyOS NEXT 打包（HAP）

### 3.1 工程概况

- 工程位置：`harmony/`（标准 AppScope + entry 结构，API 12+，**零三方 ohpm 依赖**，打开即构）
- 页面：首页 / 曲库 / 我的（Tabs）+ 播放页（路由），含三轨歌词组件、收藏与最近播放（Preferences 持久化）、AVPlayer 播放（0.5–2.0x 变速、循环模式、seek）
- 曲库资产已拷贝到位：
  - `harmony/entry/src/main/resources/rawfile/tracks.json`（200 条元数据）
  - `harmony/entry/src/main/resources/rawfile/audio/lib_001.m4a … lib_200.m4a`（200 个音源，约 21 MB）
- 已知限制：未接 AVSession 长时任务，退后台播放暂停；变速档位为系统支持的 0.5/0.75/1.0/1.25/1.75/2.0x

### 3.2 构建步骤（需 DevEco Studio 5.0+）

**方式 A：Studio 一键构建（推荐）**

1. `File > Open` 打开 `harmony/` 目录，接受首次 Sync；
2. `Build > Build Hap(s)/APP(s) > Build Hap(s)`，产物：`harmony/entry/build/default/outputs/default/entry-default-unsigned.hap`；
3. 真机安装：`File > Project Structure > Signing Configs` 勾选自动签名后运行。

**方式 B：命令行**

    cd harmony
    hvigorw --mode module -p module=entry@default -p product=default assembleHap

> 需先配置 DevEco 环境变量（hvigorw/ohpm），或使用 Studio 内置终端执行。

## 4. iOS 打包（IPA）——本机不可行，路径建议

### 4.1 硬性限制

IPA 构建与签名**必须在 macOS + Xcode 环境完成**（Apple 官方工具链仅支持 macOS）。当前 Windows 环境无法产出 iOS 安装包，这是平台限制而非工程问题。

### 4.2 可选路径（按投入从小到大）

| 路径 | 方案 | 说明 |
| --- | --- | --- |
| A（推荐） | SwiftUI 原生重写 | 以现有 200 条曲库 JSON 为数据源，实现播放（AVPlayer/AVAudioSession）+ 三轨歌词 + 分类浏览；代码量约为 Android 版 60%，需 macOS + Apple 开发者账号 |
| B | Flutter 单代码库 | 本机已装 Flutter；可统一 Android/iOS 两端，但需将现有 Compose UI 重写为 Flutter，且 iOS 出包仍需 macOS |
| C | Kotlin Multiplatform | 复用数据层与播放抽象，UI 层仍需 Swift 实现 |

### 4.3 macOS 环境下的出包流程（路径 A/B 通用）

1. Xcode 配置开发者证书与 Provisioning Profile（个人账号可真机调试）；
2. `Product > Archive` → Organizer 导出 IPA（Development / Ad Hoc / App Store）；
3. 测试分发走 TestFlight，正式发布提交 App Store 审核。

## 5. 本会话环境阻塞说明（为什么当前没有真包）

| 障碍 | 影响端 | 详情 |
| --- | --- | --- |
| 沙箱网络 `deny_all`（deny 0.0.0.0/0，allow 空） | Android / 鸿蒙 | 无法下载 Gradle/AGP/Kotlin 依赖与 ohpm 依赖；本地缓存缺关键版本 |
| Gradle daemon fork 进程被环境终止 | Android | 连零依赖的 `gradle help` 均报 DaemonDisappearedException |
| hvigor / ohpm / DevEco SDK 未安装 | 鸿蒙 | 本机 PATH 无 hvigorw/ohpm，DevEco 安装目录不存在（PATH 为残留记录） |
| Windows 无 Xcode/macOS | iOS | IPA 签名构建平台性不可行 |

## 6. 快速核查清单

- [ ] Android：`gradle assembleRelease` 产出 `app-release.apk`，安装后 200 条曲库可播放、后台播放正常、三轨歌词显示
- [ ] 鸿蒙：DevEco 打开 `harmony/` 构建出 `entry-default-unsigned.hap`，真机自动签名安装，功能同上
- [ ] Android 签名：确认 `app-release.apk` 为签名包（`keytool -printcert -jarfile app-release.apk` 查看 CN=CitonSong）
- [ ] iOS：在 macOS 环境按第 4 节路径启动，复用 `assets/demo/tracks.json` 与音频资产
- [ ] 正式发布前：更换 Android 密钥与包名、鸿蒙 bundleName（当前 `com.citong.xuange` 为演示值）、iOS 开发者账号

---

*文档基于 2026-11-17 工程状态编制；环境放开网络后可即时补齐真包。*