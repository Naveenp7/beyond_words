<div align="center">

<img src="assets/branding/logo.png" alt="Beyond Words logo" width="128" />

# Beyond Words

**An assistive Android app for people who are Deaf or hard of hearing, or who have dyslexia, ADHD or autism.**
It turns speech into live translated captions, sounds into alerts, printed text into calm audio, and questions into clear answers.

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.7+-0175C2?logo=dart&logoColor=white)
![Android](https://img.shields.io/badge/Android-5.0%2B-3DDC84?logo=android&logoColor=white)
![State](https://img.shields.io/badge/state-Riverpod-6A5CF0)
![AI](https://img.shields.io/badge/AI-NVIDIA%20NIM%20%7C%20Gemini-76B900)
![On-device ML](https://img.shields.io/badge/on--device-YAMNet%20TFLite-FF6F00?logo=tensorflow&logoColor=white)

[Features](#-features) · [Install](#-install) · [Architecture](#-architecture) · [How it works](#-how-each-feature-works) · [Build from source](#-build-from-source) · [Project structure](#-project-structure)

</div>

---

## ✨ What is Beyond Words?

Everyday life is full of information that arrives by sound or in dense text: someone speaking another language, a doorbell, a smoke alarm, a long letter. Beyond Words brings all of that into **one accessible app**, with:

- 🗣️ **Live Translate:** continuous speech captions, translated line by line as people talk.
- 👂 **Sound Awareness:** an on-device AI that listens for alarms, doorbells, babies crying and more, even with the screen off, and alerts your phone **and smartwatch**.
- 📖 **Reading Assistant:** scan or paste text, then listen with word-by-word highlighting, bionic reading, a reading ruler and AI simplification.
- ✨ **AI Assistant:** a friendly chat in any language, powered by **NVIDIA NIM**, with **Google Gemini** as an alternative.
- 🔊 **Speak for me:** type a message and the phone says it out loud.

It runs fully natively. There is no Python or server of your own to run.

---

## 🎯 Features

<table>
<tr>
<td width="50%" valign="top">

### 🗣️ Live Translate
- Continuous listening that **keeps going until you press Stop** and restarts itself after silences
- Translation **line by line** as each phrase ends, so you never wait for the whole conversation
- 11 languages: English, Malayalam, Hindi, Tamil, Telugu, Kannada, Bengali, Marathi, Gujarati, Punjabi and Urdu
- Fast translation with caching and fallbacks (Google → AI → MyMemory)
- **Reply** mode that speaks your typed answer back in their language
- Save transcripts to history

</td>
<td width="50%" valign="top">

### 👂 Sound Awareness
- **YAMNet** (521 sound classes) running on-device with TensorFlow Lite; no audio ever leaves the phone
- 17 alert categories in three priority levels; **critical** ones (fire alarm, siren, glass breaking, scream, explosion) flash the whole screen red
- Runs as a **foreground service** so it keeps working with the screen off
- High-priority notifications that are **mirrored to Bluetooth smartwatches**
- Sensitivity (Low / Balanced / High), per-category on/off switches and cooldowns

</td>
</tr>
<tr>
<td valign="top">

### 📖 Reading Assistant
- Camera / gallery OCR (ML Kit), with an AI vision fallback for Indian scripts
- Text-to-speech that highlights each **sentence** as it is read
- **Bionic reading**, a focus ruler, OpenDyslexic font, line spacing and text size controls
- AI **Simplify**, **Summarise** and **Explain** for difficult text

</td>
<td valign="top">

### ✨ AI Assistant
- Streaming chat with Markdown replies
- **NVIDIA NIM** (Nemotron) by default, with automatic model fallback
- **Google Gemini** as an alternative provider, using your own key in Settings
- Reply length and creativity controls, plus a "Test connection" button
- Chat history stored locally

</td>
</tr>
</table>

### 🎨 Designed for accessibility
| | |
|---|---|
| **Themes** | Light (default), Dark, AMOLED Black, Sepia, High Contrast, Follow System |
| **Accent colours** | **Monochrome** black & white by default, plus 8 colour accents |
| **Navigation** | Floating pill navbar: the selected page grows into a labelled pill and the others are round icons. It never covers content |
| **Comfort** | Text scaling, dyslexia-friendly font, reduced motion, haptics |
| **Meaningful colour** | Red is reserved for urgent alerts, errors and recording, so it always means "pay attention" |

---

## 📲 Install

1. Download `app-release.apk` (built at `build/app/outputs/flutter-apk/app-release.apk`).
2. Open it on your Android phone and allow **Install unknown apps** when Android asks.
3. On first launch, grant **Microphone**, **Notifications** and (optionally) **Camera**.
4. For reliable background sound alerts, allow the app to **ignore battery optimisation**. On Xiaomi/MIUI, also enable **Autostart**.
5. To get alerts on a smartwatch, enable Beyond Words notifications in your watch's companion app (Wear OS, Galaxy Wearable, Mi Fitness, etc.).

> **Requirements:** Android 5.0+ (API 21), with an internet connection for translation and AI. Sound Awareness works fully offline.

---

## 🏛 Architecture

Beyond Words uses a **feature-first, layered architecture**. Each feature owns its screens, state and services. Shared infrastructure (theme, routing, database, platform services) lives in `core/`.

```mermaid
flowchart TB
    subgraph UI["🖼 Presentation (Flutter widgets)"]
        direction LR
        Home[Home] --- Live[Live Translate] --- Sounds[Sound Awareness] --- Read[Reading] --- AI[AI Chat] --- Settings[Settings]
        Nav[[Floating pill navbar · go_router StatefulShellRoute]]
    end

    subgraph State["🧠 State (Riverpod)"]
        direction LR
        SettingsP[settingsProvider]
        LiveP[liveCaptionProvider]
        SoundP[soundMonitorProvider]
        AiP[aiServiceProvider]
        ReadP[reading providers]
    end

    subgraph Services["⚙️ Services"]
        direction LR
        STT[speech_to_text]
        Trans[TranslationService]
        TTS[TtsService]
        OCR[OcrService · ML Kit]
        AISvc[AiService]
        Monitor[SoundMonitor]
    end

    subgraph Background["🔋 Background isolate (foreground service)"]
        Task[SoundTaskHandler] --> Detector[SoundDetector · YAMNet TFLite]
    end

    subgraph Data["💾 Local data"]
        Drift[(Drift / SQLite)]
        Prefs[(SharedPreferences)]
    end

    subgraph Cloud["☁️ Cloud APIs"]
        NIM[NVIDIA NIM]
        Gemini[Google Gemini]
        GT[Translate endpoints]
    end

    UI --> State --> Services
    Monitor <--> Task
    Task --> Notif[Notifications → phone + smartwatch]
    AISvc --> NIM & Gemini
    Trans --> GT
    Trans -. fallback .-> AISvc
    Services --> Drift
    SettingsP --> Prefs
```

### Design principles

| Principle | How it is applied |
|---|---|
| **Feature isolation** | `features/<name>/{screens,services,providers,widgets}`, so features don't import each other's internals |
| **Explicit state** | Hand-written Riverpod `Notifier`s with immutable state objects; UI rebuilds through `select` for minimal redraws |
| **Provider abstraction** | `AiProvider` interface → `NvidiaProvider` / `GeminiProvider`, chosen at runtime from Settings |
| **Graceful degradation** | Every network path has a fallback (model fallback, translation provider chain, offline sound detection) |
| **Errors as values** | `Result<T>` (`core/utils/result.dart`) instead of thrown exceptions across service boundaries |
| **Privacy first** | Audio for sound detection never leaves the device; data lives in a local SQLite database; API keys are obfuscated at build time |

---

## 🔍 How each feature works

### 🗣️ Live Translate pipeline

```mermaid
sequenceDiagram
    autonumber
    participant Mic as 🎙 Microphone
    participant STT as speech_to_text
    participant LCC as LiveCaptionController
    participant TS as TranslationService
    participant UI as Caption list

    Mic->>STT: audio stream
    loop while listening
        STT-->>LCC: partial result
        LCC->>UI: update current line (grey, live)
        alt final result OR new utterance detected
            LCC->>LCC: finalize segment, open new one
            LCC->>TS: translate(segment)
            TS-->>TS: cache hit? → return instantly
            TS->>TS: Google → AI → MyMemory fallback
            TS-->>UI: translated line appears under original
        end
        STT-->>LCC: session ended (silence/timeout)
        LCC->>STT: auto-restart (until user presses Stop)
    end
```

**Why it feels instant:** each phrase is translated on its own as soon as it ends. A single keep-alive HTTPS client avoids a new TLS handshake per line, the connection is pre-warmed when listening starts, and repeated phrases come from an in-memory cache. On devices (like MIUI) that start a new phrase without sending a "final" result, `_isNewUtterance` detects the change and finalizes the previous line.

### 👂 Sound Awareness pipeline

```mermaid
flowchart LR
    A[🎙 PCM 16 kHz<br/>record] --> B[Sliding window<br/>0.975 s · 50% hop]
    B --> C{Loud enough?}
    C -- no --> B
    C -- yes --> D[YAMNet TFLite<br/>521 class scores]
    D --> E[Map to 17 app<br/>categories]
    E --> F{Score ≥ threshold<br/>× sensitivity<br/>in N windows?}
    F -- no --> B
    F -- yes --> G{Cooldown<br/>elapsed?}
    G -- yes --> H[🔔 Alert]
    H --> I[Phone notification<br/>+ vibration]
    H --> J[⌚ Smartwatch mirror]
    H --> K[In-app banner /<br/>red flash if critical]
    H --> L[(Saved to history)]
```

The detector runs inside **`flutter_foreground_task`'s isolate**, separate from the UI, so detection continues when the app is closed or the screen is off. Quiet windows are skipped to save battery.

| Priority | Categories |
|---|---|
| 🔴 Critical | Fire / smoke alarm, siren, glass breaking, scream, explosion |
| 🟠 High | Baby crying, doorbell, knocking, phone ringing, alarm clock, car horn |
| ⚪ Normal | Speech, dog barking, running water, kettle, appliance, vehicle |

### ✨ AI layer

```mermaid
classDiagram
    class AiProvider {
        <<interface>>
        +streamChat(messages) Stream~String~
        +complete(prompt) Future~String~
        +ocrImage(bytes) Future~String~
    }
    class NvidiaProvider {
        baseUrl: integrate.api.nvidia.com/v1
        chatModels: Nemotron fast → strong
        visionModels
    }
    class GeminiProvider {
        base: generativelanguage.googleapis.com
        model: user selectable
    }
    class AiService {
        +chatTemperature
        +simplify() summarise() explain()
        +translate()
    }
    AiProvider <|.. NvidiaProvider
    AiProvider <|.. GeminiProvider
    AiService --> AiProvider : active provider (Settings → AI)
```

Both providers stream replies using Server-Sent Events, so text appears as it is generated. If one NVIDIA model fails, the next one is tried automatically.

### 📖 Reading flow

```mermaid
flowchart LR
    S[📷 Camera / 🖼 Gallery / 📋 Paste] --> O[ML Kit OCR]
    O -- poor result / Indian script --> V[AI vision OCR]
    O --> R[Reader]
    V --> R
    R --> T[TTS with sentence highlight]
    R --> B[Bionic reading · ruler · font]
    R --> AIx[Simplify / Summarise / Explain]
```

---

## 🧱 Tech stack

| Layer | Technology |
|---|---|
| UI | Flutter · Material 3 · custom floating navbar · Google Fonts · OpenDyslexic |
| State | `flutter_riverpod` |
| Navigation | `go_router` (`StatefulShellRoute.indexedStack` keeps each tab's state) |
| Database | `drift` (SQLite): captions, chat, detected sounds, OCR, reading sessions |
| Speech | `speech_to_text` (Android recognizer), `flutter_tts` |
| Sound ML | `tflite_flutter` + YAMNet, `record` (PCM stream) |
| Background | `flutter_foreground_task`, `flutter_local_notifications`, `wakelock_plus`, `vibration` |
| Vision | `google_mlkit_text_recognition`, `image_picker` |
| AI | NVIDIA NIM (OpenAI-compatible REST), Google Gemini REST, `http` streaming |
| Config | `envied` (keys obfuscated at compile time) |

---

## 📁 Project structure

```text
lib/
├── main.dart                     # Bootstraps services, notifications, ProviderScope
├── app.dart                      # MaterialApp.router, theme resolution, alert overlay
├── core/
│   ├── config/                   # env.dart (envied), app_config
│   ├── constants/                # languages, UI constants, asset paths
│   ├── database/                 # Drift database + tables/
│   ├── router/                   # app_router.dart, floating_nav_bar.dart, route_names
│   ├── services/                 # notifications, permissions, TTS, connectivity
│   ├── theme/                    # color_schemes (Monochrome + accents), app_theme, app_colors
│   └── utils/                    # Result<T>, logger
├── features/
│   ├── home/                     # Dashboard + "Speak for me"
│   ├── speech/                   # Live Translate: controller + translation service
│   ├── sound/
│   │   ├── engine/               # YAMNet detector, sound categories
│   │   ├── background/           # Foreground-service task handler (isolate)
│   │   ├── services/             # SoundMonitor (UI ⇄ service bridge)
│   │   └── widgets/              # Global alert banner / critical flash
│   ├── reading/                  # Library, reader view, OCR service
│   ├── ai/                       # AiService, AiProvider, NVIDIA + Gemini providers, chat UI
│   └── settings/                 # AppSettings model + full settings screen
└── shared/widgets/ui_kit.dart    # Reusable cards, badges, section headers

assets/
├── branding/                     # Logo, adaptive-icon layers (SVG + PNG)
├── fonts/                        # OpenDyslexic
└── models/yamnet/                # YAMNet .tflite + class map
```

---

## 🛠 Build from source

### Prerequisites
- Flutter SDK (Dart ≥ 3.7)
- Android SDK (compileSdk 36) and JDK 21
- An **NVIDIA API key** from [build.nvidia.com](https://build.nvidia.com/). A Gemini key is optional and is entered inside the app.

### Steps

```bash
# 1. Install packages
flutter pub get

# 2. Configure secrets
cp .env.example .env        # then set NVIDIA_API_KEY=...

# 3. Generate code (Drift, envied, Riverpod)
dart run build_runner build --delete-conflicting-outputs

# 4. Run on a connected device
flutter run

# 5. Build a release APK
flutter build apk --release
#    → build/app/outputs/flutter-apk/app-release.apk

#    Smaller per-CPU APKs:
flutter build apk --release --split-per-abi
```

### Regenerating the app icon

```bash
dart run flutter_launcher_icons
```

The icon sources (logo, adaptive background/foreground and Android 13 themed monochrome icon) are in `assets/branding/`.

### Release signing

`android/app/build.gradle.kts` currently signs release builds with the **debug key**. That is fine for sharing the APK directly, but before publishing to the Play Store, create an upload keystore and point `signingConfigs.release` at it ([Flutter guide](https://docs.flutter.dev/deployment/android#signing-the-app)).

---

## 🔐 Privacy & security

- **Sound Awareness is 100% on-device.** Microphone audio is analysed in memory and never stored or uploaded.
- Captions, chats and reading history are kept in a **local SQLite database** and can be cleared in *Settings → Data*.
- Text is sent to the cloud only when you use translation or AI features.
- `.env` is git-ignored, and keys are **obfuscated** in the compiled app with `envied`. Obfuscation is not encryption, so if you distribute the APK publicly, use a key with usage limits or route requests through your own backend.
- The Gemini key is stored only on the device, entered by the user.

---

## 🧪 Testing

```bash
flutter analyze
flutter test
```

The app has been tested on a Xiaomi Redmi Note 9 Pro (Android 11 / MIUI), covering background detection, high-priority notifications, live English → Malayalam captions, streaming AI chat, reader TTS highlighting, and the Light and Dark monochrome themes.

---

## 🗺 Roadmap

- [ ] Offline on-device translation models
- [ ] Wear OS companion with haptic patterns per sound
- [ ] Custom sound training ("teach my doorbell")
- [ ] Sign-language resources and avatar
- [ ] iOS support

---

<div align="center">

Made with ❤️ to make the world a little more accessible.

</div>
