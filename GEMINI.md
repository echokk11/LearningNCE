# LearningNCE (iOS) Project Context

This is a SwiftUI-based iOS application designed for learning English using "New Concept English" (NCE) materials. It features a custom audio player with synchronized LRC lyric display, bilingual subtitle support, and playback mode controls.

## Project Overview
- **Purpose**: Local playback of mp3 + LRC files with sentence-level highlighting and vocabulary card features.
- **Main Technologies**: 
    - **UI**: SwiftUI (Modern, immersive design with Mesh Gradients).
    - **Audio**: AVFoundation (`AVAudioPlayer`).
    - **Data Persistence**: `UserDefaults` (for settings and completion tracking).
    - **Parser**: Custom LRC parser for synchronized lyrics.
- **Architecture**:
    - **Domain**: Models like `Lesson`, `LyricLine`, and `PlaybackMode`.
    - **Services**: `LessonLoader` (resource discovery) and `LRCParser`.
    - **UI**: `ContentView` (Library list) and `PlayerView` (Playback interface).
    - **ViewModels**: `PlayerViewModel` (State management for audio, lyrics, and progress).

## Building and Running
- **Requirements**: Xcode 14+ (Targeting iOS 16.0+).
- **Setup**:
    - Ensure the `AppResources` folder is added to the app target in Xcode.
    - Resources should follow the naming convention: `LessonName.mp3` and `LessonName.lrc`.
- **Key Commands**:
    - Clean: `xcodebuild -project LearningNCE.xcodeproj -scheme LearningNCE clean`
    - Build: `xcodebuild -project LearningNCE.xcodeproj -scheme LearningNCE -sdk iphonesimulator -configuration Debug build`
    - Run: Use the Xcode Run button (Cmd+R) targeting an iOS Simulator or real device.

## Development Conventions
- **Code Style**:
    - Follow standard Swift and SwiftUI idioms.
    - Use `@Published` and `ObservableObject` for state management in ViewModels.
    - Prefer `ZStack` and `VStack` for layout, utilizing `MeshGradientBackground` for brand consistency.
- **Resource Management**:
    - Lessons are loaded dynamically from the `AppResources` bundle folder.
    - `Lesson.id` is constructed as `Level::BaseName` to ensure uniqueness.
- **Playback Logic**:
    - Synchronization is handled via a `Timer` in `PlayerViewModel` that polls `audioPlayer.currentTime` every 0.1s.
    - Progress is saved automatically (`LN_LastPlayedLessonID`).
    - Lessons are marked completed (`LN_CompletedLessons`) once 95% of the duration is reached.
- **UI Interaction**:
    - Subtitle modes (`Bilingual`, `English Only`, `Chinese Only`, `Off`) are persistent.
    - Playback modes (`Stop`, `Repeat Single`, `Sequential`) control the flow after a track ends.
    - `ScrollViewReader` is used in `ContentView` to auto-scroll to the last played lesson.
