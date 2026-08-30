# Beyond Words (AI-Powered Unified Assistive Platform)

Beyond Words is an AI-powered assistive Flutter application designed to empower Deaf, Hard of Hearing, Dyslexic, ADHD, and Autistic individuals with intelligent communication and accessibility tools.

---

## 🌟 Key Features

- **Speech Assistant & Live Captioning**: Real-time streaming speech-to-text with deferred translation (English, Malayalam, and more).
- **Sound Awareness & Classification**: Real-time environmental sound detection with vibration, flash, and push alerts.
- **Accessible Reading Assistant**: OCR camera text recognition, text-to-speech (TTS), OpenDyslexic font support, bionic reading, and customized pacing.
- **AI Assistant**: Multimodal intelligent assistant powered by NVIDIA Inference Microservices.
- **Full Offline Capabilities**: Local Drift database caching, on-device speech processing, and customizable offline preferences.

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.7+ or later)
- Android Studio / VS Code with Flutter extensions
- Android SDK (API 36 recommended)

### Setup & Configuration

1. **Clone the repository:**
   ```bash
   git clone https://github.com/your-username/beyond_words.git
   cd beyond_words
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Configure Environment Variables:**
   Copy `.env.example` to `.env` and add your API keys:
   ```bash
   cp .env.example .env
   ```
   Edit `.env`:
   ```properties
   NVIDIA_API_KEY=your_nvidia_api_key_here
   LIBRE_TRANSLATE_URL=https://libretranslate.com
   ```

4. **Generate code (Riverpod, Drift, Envied):**
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

5. **Run the application:**
   ```bash
   flutter run
   ```

---

## 🛡️ Security

- All sensitive API keys and secrets are loaded via compile-time obfuscated environment variables (`.env` and `lib/core/config/env.g.dart`) and are strictly ignored in `.gitignore`.
- Never commit `.env` or keystore files to version control.
