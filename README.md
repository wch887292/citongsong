# 刺桐弦歌（CitonSong）

闽南语歌曲与南音传承播放平台 Android App 的比赛演示版实现。产品完整设计方案见 `output/TDD-NanyinMinnanMusicApp-202611162021.md`。

## 项目简介

本应用定位为闽南语歌曲与南音（泉州南音，世界非物质文化遗产）的传承与播放平台，当前版本实现了 TDD 文档中 V1.0 MVP 的核心链路，并内置可离线运行的演示数据：

- **播放链路**：Media3 / ExoPlayer 播放内核 + `MediaSessionService` 前台服务，支持后台播放、通知栏/媒体控制中心控制、耳机拔出暂停、音频焦点处理、队列播放、循环模式（顺序/列表/单曲）、变速不变调（0.5x–2.0x）。
- **三轨对照歌词**：本产品标志性能力——同一时间行下"闽南语汉字 + 台罗拼音 + 普通话释义"三行并行，当前行自动展开并高亮，可点击任意行跳转播放位置；拼音行/释义行可在设置中开关。
- **曲库与分类**：按文档定义的双维度体系——门类（南音·指/谱/曲、闽南语流行、老歌、戏曲、歌谣童谣）与南音音乐学属性标签（管门/滚门/撩拍筛选），内置 200 条结构演示曲库（南音 100 + 闽南语歌曲 100）。
- **歌单与收藏**：收藏、最近播放（本地持久化，DataStore）。
- **首页发现**：每日一曲（带导读）、南音入门、闽南金曲、最近播放。
- **非遗特色**：学堂 Tab 提供南音乐器科普（上四管/下四管，含试听示范入口），为科普馆/名家名段/学唱/工乂谱功能预留信息架构。
- **适老化**：长辈模式一键切换（全局字号放大 25%、高对比）。

## 演示数据说明

`app/src/main/assets/` 内置离线演示数据：

- `demo/tracks.json`：**200 条结构演示曲库（南音 100 + 闽南语歌曲 100）**。元数据采用真实传统名目：指套名（如《一纸相思》《趁赏花灯》）、四大名谱（四时景/梅花操/八骏马/百鸟归巢）、20 个滚门/曲牌、经典台语歌名与歌仔戏剧目；不足处以"演示位"条目补足并明确标注。其中 6 首曲目配三轨对照歌词：《天乌乌》《丢丢铜仔》《火金姑》《月光光》采用公共领域传统童谣文本，《直入花园》（首两句为传统传唱文本）与《望明月》为南音散曲演示样例，其余曲目展示"曲词制作中"空态与门类/管门/滚门/撩拍标签结构。
- `demo/instruments.json`：6 件南音乐器科普条目。
- `audio/lib_*.m4a`：200 个 AAC 演示音源（约 21 MB），由 `scripts/gen_library.py` 程序合成（numpy 合成五声音阶旋律 + ffmpeg 转码），**非真实乐曲**；每条目时长与 JSON 精确对齐。

> 所有演示曲文、拼音与科普文本均为演示样例，正式发布前须经南音专业顾问审校（对应 TDD 文档第 6.5 节 R2 风险的应对策略）。

## 技术栈

| 领域 | 选型 |
| --- | --- |
| 语言 / UI | Kotlin 2.2 + Jetpack Compose + Material 3 |
| 架构 | MVVM + 单向数据流（StateFlow），手动依赖注入（AppContainer） |
| 播放 | Media3 1.8（ExoPlayer + MediaSessionService + MediaController） |
| 持久化 | DataStore Preferences（收藏/历史/设置），序列化 kotlinx-serialization |
| 构建 | AGP 8.13 / Gradle 8.14（wrapper 自动管理） / compileSdk 36 / minSdk 26 / JDK 17+ |

## 构建与运行

```bash
# 命令行构建（本机需 JDK 17+ 与 Android SDK，local.properties 已配置 sdk.dir）
# 使用项目自带 Gradle Wrapper（8.14.3，与 AGP 8.13 兼容），首次运行自动下载依赖
./gradlew assembleDebug

# Windows CMD/PowerShell
# gradlew.bat assembleDebug

# 产物
app/build/outputs/apk/debug/app-debug.apk
```

或用 Android Studio 打开本目录直接运行。演示音频与数据全部离线内置，安装后即可完整体验，无需网络与后端。

## 目录结构

    app/src/main/java/com/citonsong/app/
    ├── CitonSongApp.kt            # Application + 依赖容器
    ├── MainActivity.kt            # 入口（Compose + 通知权限）
    ├── data/
    │   ├── model/Models.kt        # 曲目/歌词行/乐器/设置模型（对应 TDD 4.5 节表结构）
    │   ├── DemoRepository.kt      # 演示数据仓库（assets 加载 + 检索）
    │   └── UserPrefs.kt           # DataStore 持久化（收藏/历史/长辈模式/对照开关）
    ├── media/
    │   ├── PlaybackService.kt     # MediaSessionService 后台播放服务
    │   └── PlayerConnection.kt    # MediaController 封装，暴露 PlaybackUiState
    └── ui/
        ├── PlayerViewModel.kt     # 全应用共享播放/收藏/设置状态
        ├── AppNav.kt              # 四 Tab 导航 + 迷你播放条
        ├── theme/Theme.kt         # 刺桐红主题 + 长辈模式字号缩放
        ├── components/            # 三轨歌词 LyricsPane、曲目行、迷你播放条等
        └── screens/               # 首页 / 曲库 / 学堂 / 我的 / 播放页

## 后续路线（对应 TDD 文档第 6.2 节）

- V1.0+：接入后端流媒体（HLS + 防盗链）、离线下载（Media3 DownloadService）、均衡器设置页
- V1.5：科普馆内容化、名家名段专区、搜索、社区基础版
- V2.0：学唱跟练（录音对比）、工乂谱数字化展示、个性化推荐
## 团队与联系方式

- 队伍：晋江市虹启智信息咨询工作室 · 飞扬研发中心
- 联系人：吴赐虹
- 电话：13505085196
- 邮箱：361336873@qq.com