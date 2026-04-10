# LearningNCE

一个专为学习《新概念英语》设计的 iOS 播放器，支持 MP3 + LRC 同步歌词、双语字幕逐句高亮、锁屏/后台持续播放。

仅支持 iOS / iPadOS 16.0+，不支持 macOS。

---

## 功能

- **同步字幕** — LRC 文件驱动，播放时逐句高亮并自动滚动居中
- **双语模式** — 支持英文、中文、双语、关闭四种字幕显示模式
- **播放模式** — 单曲停止 / 单曲循环 / 顺序播放
- **锁屏 & 后台播放** — 完整的 `AVAudioSession` 配置，锁屏不中断
- **锁屏控制中心** — 支持播放/暂停、上一首/下一首、进度拖拽
- **学习进度** — 播放超过 95% 自动标记完成，列表显示 ✓
- **上次播放记忆** — 重新打开 App 自动滚动到上次播放的课程
- **沉浸式 UI** — 动态 Mesh Gradient 背景，灵动岛迷你播放器

---

## 截图

> 可将截图放置于 `docs/` 目录后在此引用。

---

## 快速开始

### 环境要求

| 工具 | 版本 |
|------|------|
| Xcode | 15.0+ |
| iOS Deployment Target | 16.0+ |
| Swift | 5.9+ |

### 运行步骤

1. 克隆仓库

```bash
git clone <repo-url>
cd LearningNCE
```

2. 用 Xcode 打开项目

```bash
open LearningNCE.xcodeproj
```

3. 确认 `AppResources` 文件夹已加入 Target（Build Phases → Copy Bundle Resources）

4. 选择模拟器或真机，按 `Cmd+R` 运行

---

## 资源文件规范

音频和字幕文件放在 `AppResources/<册别>/` 目录下，按册别分文件夹：

```
AppResources/
├── NCE1/
│   ├── 001&002－Excuse Me.mp3
│   └── 001&002－Excuse Me.lrc
├── NCE2/
│   ├── 01－A Private Conversation.mp3
│   └── 01－A Private Conversation.lrc
├── NCE3/
└── NCE4/
```

- 文件夹名即为课程的「册别」标签（NCE1 / NCE2 / NCE3 / NCE4）
- MP3 和 LRC 文件名必须一致（不含扩展名）
- LRC 为可选项，没有 LRC 时仅播放音频

### LRC 格式

支持标准 LRC 时间戳格式，用 `|` 分隔英文和中文：

```
[00:03.50]Excuse me! | 对不起，打扰一下！
[00:05.20]Is this your handbag? | 这是您的手提包吗？
```

---

## 项目结构

```
LearningNCE/
├── LearningNCEApp.swift     # App 入口，AVAudioSession 生命周期管理
├── ContentView.swift        # 课程列表页
├── PlayerView.swift         # 播放器页面（字幕、控制栏、背景）
├── PlayerViewModel.swift    # 播放状态 ViewModel
├── PlayerManager.swift      # 核心播放逻辑（AVAudioPlayer、锁屏控制、中断处理）
├── LessonLoader.swift       # 从 Bundle 动态加载课程资源
├── LRCParser.swift          # LRC 文件解析器
├── Models.swift             # 数据模型（Lesson、LyricLine、PlaybackMode、SubtitleMode）
└── Assets.xcassets/
AppResources/                # 音频 + 字幕资源（NCE1~NCE4）
```

---

## 技术说明

- **音频**：`AVAudioPlayer`，category 设为 `.playback` + `.spokenAudio`，支持后台和锁屏持续播放
- **字幕同步**：`Timer`（0.1s 轮询）+ `ScrollViewReader` 自动滚动
- **锁屏信息**：`MPNowPlayingInfoCenter` 展示标题、进度、封面
- **数据持久化**：`UserDefaults` 存储播放进度、完成记录、字幕模式、播放模式

---

## 许可证

仅供个人学习使用，请勿用于商业目的。
