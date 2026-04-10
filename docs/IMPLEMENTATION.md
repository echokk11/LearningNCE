# iOS 新概念播放器 -- 实现文档（MVP）

## 平台

-   仅 iOS/iPadOS（不含 macOS）
-   目标设备：iPhone + iPad（自适应布局）

## 目标

-   本地音频播放（mp3）
-   LRC 解析与逐句高亮
-   点击歌词 → 打开 Google 翻译
-   收藏到"表达卡片"（带句式、上下文与时间锚点）

## 非目标

-   账号系统、云同步
-   第三方词典
-   复杂复习算法

## 文件约定

-   同目录同名：`Lesson.mp3` / `Lesson.lrc`
-   LRC 编码：UTF-8（无 BOM）
-   LRC 时间戳：`[mm:ss.xx]text`

## 架构

-   Domain：Lesson、LyricLine、VocabCard
-   Services：Audio(AVPlayer)、Lyrics(LRCParser)、Import、Storage(JSON)
-   UI：Library / Player / Vocab

## 导入

-   Finder 文件共享（批量）
-   App 内 fileImporter（补充）
-   导入后 copy 到沙盒，本地播放

## 播放与同步

-   AVPlayer + PeriodicTimeObserver(0.1s)
-   二分定位当前行
-   高亮与节流滚动
-   句子锚点：start=当前行.time，end=下一行.time

## 交互

-   Translate：SFSafariViewController 打开 Google 翻译
-   收藏：保存 selection、sentence、lessonId、start、end、createdAt

## 生词本

-   列表 + 详情
-   Play：按时间锚点回放
-   Delete

## SwiftUI 结构

-   LibraryView
-   PlayerView
-   VocabView

## 一天内里程碑

-   上午：播放 + 解析 + 高亮
-   下午：翻译
-   晚上：收藏 + 生词本

## 验收

-   播放不卡顿
-   高亮正确
-   翻译可用
-   收藏可回放
