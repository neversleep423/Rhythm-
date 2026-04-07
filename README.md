# Rhythm 生理节律

> 将女性生理周期与认知表现深度融合，为精英职场女性提供精准的状态预测与个性化干预建议。

[![Platform](https://img.shields.io/badge/Platform-iOS%2017%2B%20%7C%20watchOS%2010%2B-black?style=flat-square)](https://developer.apple.com)
[![Swift](https://img.shields.io/badge/Swift-5.9-orange?style=flat-square)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-blue?style=flat-square)](https://developer.apple.com/swiftui/)
[![License](https://img.shields.io/badge/License-Proprietary-red?style=flat-square)]()

---

## 目录

- [产品定位](#产品定位)
- [功能概览](#功能概览)
- [技术架构](#技术架构)
- [工程结构](#工程结构)
- [数据层说明](#数据层说明)
- [多语言支持](#多语言支持)
- [Free vs Pro 功能对照](#free-vs-pro-功能对照)
- [开发环境配置](#开发环境配置)
- [Xcode 工程配置](#xcode-工程配置)
- [隐私与数据安全](#隐私与数据安全)

---

## 产品定位

Rhythm 是一款面向精英职场女性的生物节律管理工具。它将月经周期的四个阶段（月经期、卵泡期、排卵期、黄体期）与认知表现、运动能力、营养需求相关联，通过 HealthKit 读取真实生物指标（HRV、心率、腕温、睡眠），结合用户晨间自评数据，每日生成个性化的工作策略、运动计划和营养建议。

Apple Watch 作为实时数据采集端，通过 WatchConnectivity 与 iPhone 保持双向同步，确保用户在任何场景下都能获取当前状态的即时反馈。

---

## 功能概览

### iOS App（11 个功能模块）

**今日首页**

首页以当前周期阶段为核心，展示月相图标、周期日计数和阶段名称。生物指标卡片实时显示来自 HealthKit 的 HRV（SDNN，单位 ms）、腕部皮肤温度偏差（°C）和静息心率（bpm）。推荐引擎从 307 条预设文案中按 28 天防重复算法选取当日行动建议，涵盖工作策略、运动、营养和恢复四个维度。晨间打卡模块记录睡眠恢复、精神清晰度和情绪基线，数据持久化至本地 JSON 文件。

**周期追踪**

动态月相 SVG 随周期进度变化，腕温偏差折线图展示近 14 天趋势，辅助判断排卵时间窗口。用户可通过日历导航查看任意历史周期日的状态记录。

**智能日历**

月历视图标注每日周期阶段色块，智能推荐最佳工作窗口（高认知任务、创意工作、社交活动）。历史记录页面展示过去 3 个月的打卡数据与阶段分布统计。

**认知表现预测**

五维雷达图展示当前阶段的语言表达、决策能力、专注力、创造力和情绪稳定性得分。7 日预测曲线帮助用户提前规划高强度工作日程。

**运动同步建议**

根据周期阶段动态调整运动类型和强度：卵泡期推荐高强度间歇训练，黄体晚期建议阴瑜伽和步行，月经期提供轻柔恢复性运动方案。

**营养代谢洞察**

基于种子同步法（Seed Syncing）提供分阶段营养建议：卵泡期补充亚麻籽和南瓜籽（富含木酚素和锌），黄体期补充芝麻和葵花籽（富含芝麻素和维生素 E）。同时提供铁、镁、复合碳水等关键营养素的阶段性补充指导。

**降噪模式**

当 HealthKit 检测到 HRV 较个人基线下降超过 20% 时，系统自动推送降噪建议，包括减少高压社交、暂停高强度决策任务，并引导用户进入 4-7-8 呼吸训练（4 秒吸气 → 7 秒屏息 → 8 秒呼气，4 轮）。

**引导流程（Onboarding）**

6 步引导流程：欢迎页 → 数据来源选择（Apple Health / 手动）→ 周期参数设置（周期长度 21–35 天、经期天数 2–8 天、上次经期开始日）→ 职业画像（姓名 + 工作类型）→ HealthKit 授权 → 完成。所有参数实时写入 UserProfile 并持久化。

**周期个性化校准**

设置页面支持随时修改周期参数，保存后立即重新计算当前周期日和阶段，并同步推送最新状态到 Apple Watch。

**订阅管理**

Free 层级提供基础周期追踪和每日建议；Pro 层级解锁认知预测、运动同步、营养洞察、降噪模式、Watch 深度集成等 13 项高级功能。

---

### watchOS App（5 个屏幕）

**表盘视图（Watch Face）**

主屏幕以能量弧形进度环为核心，实时显示能量分（0–100）。四个 Complication 位分别展示 HRV（ms）、静息心率（bpm）、腕温偏差（°C）和月相图标。所有数据来自 iPhone 通过 WCSession 推送的真实 HealthKit 数据，并显示最后同步时间。

**Smart Stack**

展示当前周期阶段摘要文案、HRV 状态（正常 / 低于均值 / 警报）、睡眠质量分、当日运动建议和营养提示。

**晨间打卡**

3 步问卷（睡眠恢复 / 精神清晰度 / 情绪基线），每项 1–10 分，支持数码表冠调节。完成后通过 WCSession 将打卡数据发送到 iPhone，触发 iPhone 端状态更新和推荐引擎重新计算。

**呼吸训练**

内置 4-7-8 呼吸法，4 轮完整训练。动态圆形动画随呼吸阶段扩缩，倒计时精确显示每阶段剩余秒数。完全本地运行，无需 iPhone 连接。

**Ultra 异常标记**

当 HRV 较基线下降超过 20% 时，屏幕自动显示红色警报。用户可点击"标记异常"按钮，通过 WCSession 将异常事件发送到 iPhone，iPhone 端自动降低当日运动强度目标并暂停高压日程提醒。

---

## 技术架构

```
┌─────────────────────────────────────────────────────────┐
│                     iOS App Target                       │
│  RhythmApp → RootView → MainTabView                     │
│  ├── HomeView          (今日首页)                        │
│  ├── CycleView         (周期追踪)                        │
│  ├── CalendarView      (智能日历)                        │
│  ├── CognitiveView     (认知预测)                        │
│  ├── MovementView      (运动建议)                        │
│  ├── NutritionView     (营养洞察)                        │
│  ├── QuietModeView     (降噪模式)                        │
│  ├── OnboardingView    (引导流程)                        │
│  └── MoreView          (设置 / 订阅 / 语言)              │
└──────────────────┬──────────────────────────────────────┘
                   │ WCSession (WatchConnectivityManager)
┌──────────────────▼──────────────────────────────────────┐
│                  watchOS App Target                      │
│  RhythmWatchApp → WatchRootView                         │
│  ├── WatchFaceView     (表盘)                            │
│  ├── WatchSmartStackView (Smart Stack)                   │
│  ├── WatchCheckinView  (晨间打卡)                        │
│  ├── WatchBreathingView (呼吸训练)                       │
│  └── WatchUltraView    (Ultra 标记)                      │
└──────────────────┬──────────────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────────────┐
│                    Shared Layer                          │
│  Models/          CycleModels, DailyState, UserProfile  │
│  Engine/          CycleEngine, RecommendationEngine     │
│  Health/          HealthKitManager                      │
│  Connectivity/    WatchConnectivityManager              │
│  Storage/         CycleDataStore                        │
│  Localization/    LocalizationManager                   │
└─────────────────────────────────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────────────┐
│                  External Services                       │
│  Apple HealthKit  HRV · 心率 · 腕温 · 睡眠              │
│  UserDefaults     用户配置持久化                         │
│  JSON Files       打卡历史 · 周期记录 · 日历事件         │
└─────────────────────────────────────────────────────────┘
```

---

## 工程结构

```
Rhythm/
├── Rhythm.xcodeproj/
│   └── project.pbxproj
│
├── Rhythm/                          # iOS Target (com.10m.rhythm)
│   ├── App/
│   │   ├── RhythmApp.swift          # App 入口，注入全局 EnvironmentObjects
│   │   └── RootView.swift           # Onboarding vs 主界面路由
│   ├── Views/
│   │   ├── MainTabView.swift        # 底部 Tab 导航
│   │   ├── Home/HomeView.swift
│   │   ├── Cycle/CycleView.swift
│   │   ├── Calendar/CalendarView.swift
│   │   ├── Cognitive/CognitiveView.swift
│   │   ├── Movement/MovementView.swift
│   │   ├── Nutrition/NutritionView.swift
│   │   ├── Quiet/QuietModeView.swift
│   │   ├── Onboarding/OnboardingView.swift
│   │   └── Settings/MoreView.swift
│   └── Resources/
│       ├── Assets.xcassets/
│       ├── en.lproj/Localizable.strings
│       ├── zh-Hans.lproj/Localizable.strings
│       ├── zh-Hant.lproj/Localizable.strings
│       ├── ja.lproj/Localizable.strings
│       ├── fr.lproj/Localizable.strings
│       └── es.lproj/Localizable.strings
│
├── RhythmWatch/                     # watchOS Target (com.10m.rhythm.watchkitapp)
│   ├── App/
│   │   └── RhythmWatchApp.swift     # Watch App 入口
│   ├── Connectivity/
│   │   └── WatchSessionManager.swift # Watch 端 WCSession 管理
│   ├── Views/
│   │   └── WatchViews.swift         # 全部 5 个 Watch 屏幕
│   └── Resources/
│       └── [6 语言 .lproj/]
│
└── Shared/                          # iOS + watchOS 共享代码
    ├── Models/
    │   ├── CycleModels.swift        # 核心数据模型（周期阶段、用户配置等）
    │   └── DailyState.swift         # 每日状态 ObservableObject，整合所有数据源
    ├── Engine/
    │   ├── CycleEngine.swift        # 周期日/阶段计算引擎
    │   └── RecommendationEngine.swift # 307 条文案推荐引擎（28 天防重复）
    ├── Health/
    │   └── HealthKitManager.swift   # HealthKit 权限请求与数据读取
    ├── Connectivity/
    │   └── WatchConnectivityManager.swift # iOS 端 WCSession，推送数据到 Watch
    ├── Storage/
    │   └── CycleDataStore.swift     # JSON 持久化（打卡历史、周期记录、日历事件）
    └── Localization/
        └── LocalizationManager.swift # 多语言管理，跟随系统语言自动切换
```

---

## 数据层说明

### HealthKit 读取项目

| 数据类型 | HealthKit 标识符 | 用途 |
|----------|-----------------|------|
| HRV（SDNN） | `heartRateVariabilitySDNN` | 压力状态评估、降噪模式触发 |
| 静息心率 | `restingHeartRate` | 恢复状态评估 |
| 腕部皮肤温度偏差 | `appleSleepingWristTemperature` | 排卵预测辅助 |
| 睡眠阶段 | `sleepAnalysis` | 睡眠质量评分（深睡 + REM 加权） |

所有数据仅读取最近 7 天，HRV 基线取 7 天均值，用于计算当日偏差百分比。

### 本地持久化

| 数据类型 | 存储方式 | 文件路径 |
|----------|----------|----------|
| 用户配置（周期参数、工作类型、订阅状态） | UserDefaults | 系统管理 |
| 晨间打卡历史 | JSON 文件 | `Documents/checkins.json` |
| 周期历史记录 | JSON 文件 | `Documents/cycleHistory.json` |
| 日历事件标注 | JSON 文件 | `Documents/calendarEvents.json` |
| 推荐文案已展示记录 | UserDefaults | `recommendation_history` |

**所有数据均存储在用户设备本地，不上传任何服务器。**

### Watch ↔ iPhone 数据流

```
iPhone (WatchConnectivityManager)
  │  每次 DailyState 更新后推送
  │  payload: cycleDay, phase, energyScore, hrv,
  │           restingHR, tempDelta, sleepScore,
  │           watchSummary, hrvBaseline
  ▼
Watch (WatchSessionManager → WatchLiveState)
  │  晨间打卡完成后回传
  │  payload: type="checkin", sleep, clarity, mood, timestamp
  │
  │  Ultra 标记触发后回传
  │  payload: type="ultra_marker", timestamp
  ▼
iPhone (WatchConnectivityManager.session(_:didReceiveMessage:))
  → 更新 DailyState，触发持久化
```

---

## 多语言支持

应用跟随 iOS 系统语言自动切换，无需用户手动设置。用户也可在「更多 → Language」中手动覆盖语言偏好，选择后立即生效（无需重启）。

| 语言 | 标识符 | 覆盖范围 |
|------|--------|----------|
| 简体中文 | `zh-Hans` | iOS + watchOS |
| 繁体中文 | `zh-Hant` | iOS + watchOS |
| English | `en` | iOS + watchOS |
| 日本語 | `ja` | iOS + watchOS |
| Français | `fr` | iOS + watchOS |
| Español | `es` | iOS + watchOS |

每个语言文件包含 180+ 个本地化 key，覆盖所有 UI 文本、阶段名称、行动建议摘要和系统提示。

---

## Free vs Pro 功能对照

| 功能 | Free | Pro |
|------|:----:|:---:|
| 周期追踪（阶段 / 周期日） | ✓ | ✓ |
| 今日行动建议（基础） | ✓ | ✓ |
| 晨间打卡 | ✓ | ✓ |
| 6 步 Onboarding | ✓ | ✓ |
| 多语言支持 | ✓ | ✓ |
| HealthKit 生物指标（HRV / 心率 / 体温） | — | ✓ |
| 认知表现五维雷达图 | — | ✓ |
| 7 日认知预测曲线 | — | ✓ |
| 运动四阶段动态计划 | — | ✓ |
| 营养种子同步法 | — | ✓ |
| 降噪模式（HRV 触发） | — | ✓ |
| Watch Smart Stack 深度集成 | — | ✓ |
| Watch 实时生物指标同步 | — | ✓ |
| 智能日历最佳窗口推荐 | — | ✓ |
| 历史数据回顾（90 天） | — | ✓ |
| Ultra 异常标记 | — | ✓ |

---

## 开发环境配置

**系统要求**

- macOS 14.0 (Sonoma) 或更高版本
- Xcode 15.0 或更高版本
- iOS 17.0+ 真机或模拟器（HealthKit 数据需真机）
- watchOS 10.0+ Apple Watch（WatchConnectivity 需真机配对）

**克隆仓库**

```bash
git clone https://github.com/neversleep423/Rhythm-.git
cd Rhythm-
open Rhythm.xcodeproj
```

---

## Xcode 工程配置

打开工程后，需要完成以下配置才能正常编译和运行：

**1. 配置开发者签名**

在 Xcode 中选择 `Rhythm` Target → Signing & Capabilities → 将 Team 设置为你的 Apple Developer 账号。对 `RhythmWatch` Target 执行相同操作。

**2. 添加 HealthKit 能力**

分别为 `Rhythm`（iOS）和 `RhythmWatch`（watchOS）Target 添加 HealthKit Capability：

```
Target → Signing & Capabilities → + Capability → HealthKit
```

**3. 配置 Info.plist 隐私说明**

在 `Rhythm/Info.plist` 中添加以下 key（用户首次授权时显示）：

```xml
<key>NSHealthShareUsageDescription</key>
<string>Rhythm 需要读取您的 HRV、心率、体温和睡眠数据，以提供个性化的周期状态分析和认知预测。</string>

<key>NSHealthUpdateUsageDescription</key>
<string>Rhythm 不会向 Apple Health 写入数据。</string>
```

**4. 添加 WatchConnectivity Framework**

在 `Rhythm`（iOS）Target → General → Frameworks, Libraries, and Embedded Content → 点击 `+` → 搜索并添加 `WatchConnectivity.framework`。

**5. 运行工程**

选择 iPhone 目标设备，点击 Run（⌘R）。如需同时调试 Watch，选择 iPhone + Apple Watch 配对方案。

---

## 隐私与数据安全

Rhythm 遵循最小权限和本地优先原则：

- **无服务器**：所有用户数据（健康数据、打卡记录、周期历史）均存储在用户设备本地，不上传任何云端服务器。
- **HealthKit 只读**：应用仅请求 HealthKit 读取权限，不向 Apple Health 写入任何数据。
- **可撤销授权**：用户可随时在 iOS 设置 → 隐私与安全性 → 健康 → Rhythm 中撤销 HealthKit 授权。
- **数据删除**：卸载应用后，UserDefaults 和 Documents 目录中的所有本地数据将被系统自动清除。

---

## 版本历史

| 版本 | 日期 | 主要变更 |
|------|------|----------|
| v1.0.0 | 2025-04 | 初始版本：iOS + watchOS 双 Target，6 语言本地化，HealthKit 集成，WatchConnectivity 双向通信，307 条推荐文案，完整数据持久化 |

---

© 2025 10m Studio · `com.10m.rhythm` · 保留所有权利
