# SpeakSmart AI

An AI-powered English speaking and grammar correction app. Speak into the microphone, have a natural conversation with an AI partner, and see each sentence corrected with a short, simple explanation.

## Features

- **Voice input** – speech is turned into text by the phone's speech recognition.
- **AI conversation** – Claude replies like a friendly speaking partner and keeps the conversation going.
- **Grammar correction** – every sentence gets a corrected version, the specific mistakes, and a one-line explanation.
- **Text-to-speech** – AI replies and corrected sentences can be read aloud; speed and voice are adjustable.
- **Daily conversations** – six everyday topics.
- **Role play** – job interview, restaurant, airport, doctor, shopping, hotel.
- **Progress** – sentences spoken, accuracy, day streak, and a list of recent corrections to review.

## Project layout

| Folder / file | What it is |
|---|---|
| `mobile/` | **The mobile app** (Flutter, Dart). Runs on Android and iPhone. |
| `server.js`, `demo.js` | The backend. Keeps the AI key private and calls Claude. |
| `public/` | A web version of the same app, served by the backend at http://localhost:3000. |
| `docs/` | A PDF guide for connecting a phone to the server. |

Inside `mobile/lib/`:

| File | Purpose |
|---|---|
| `main.dart` | App start, bottom navigation, Home, Role Play, Progress and Profile screens. |
| `chat.dart` | The conversation screen: microphone, messages, grammar correction cards. |
| `voice.dart` | Speech-to-text and text-to-speech using the phone's own engines. |
| `api.dart` | Sends each sentence to the backend and reads the reply. |
| `app_state.dart` | Settings and progress saved on the phone. |
| `data.dart` | Daily topics and role-play scenarios. |
| `theme.dart` | Colours, cards and the microphone button. |

## How it works

```
Phone (Flutter app)                    Backend (server.js)               Claude API
  mic -> speech-to-text -> text   -->  POST /api/chat  --------------->  reply + grammar review
  text-to-speech <-- reply text   <--  JSON { reply, corrected, ... } <-  (structured JSON output)
```

## Run it

### 1. Start the backend (Node.js 20.6 or newer)

```bash
npm install
cp .env.example .env      # then paste your Claude API key into .env
npm start
```

Get an API key at <https://platform.claude.com>. Without a key the backend answers in **demo mode**: a small built-in coach that only knows a few common mistakes.

### 2. Run the mobile app

**Quick preview in Chrome (no extra installs):**

```bash
cd mobile
flutter run -d chrome
```

**Android emulator or phone:**

1. Install [Android Studio](https://developer.android.com/studio) and open it once so it downloads the Android SDK.
2. Run `flutter doctor --android-licenses` and accept.
3. In Android Studio, open Device Manager and start a virtual phone (or plug in an Android phone with USB debugging on).
4. `cd mobile && flutter run`

**Build the APK to submit or install:**

```bash
cd mobile
flutter build apk --release
# result: mobile/build/app/outputs/flutter-apk/app-release.apk
```

**iPhone:** install Xcode and CocoaPods, open `mobile/ios/Runner.xcworkspace` once to pick your Apple ID under Signing, then `flutter run`.

### 3. Point the app at the backend

The app's **Profile** screen has a *Server address* field.

| Where the app runs | Address to use |
|---|---|
| Android emulator | `http://10.0.2.2:3000` (the default) |
| Chrome or iPhone simulator | `http://localhost:3000` (the default) |
| A real phone | `http://<your computer's Wi-Fi IP>:3000`, with phone and computer on the same Wi-Fi |

Find the Mac's Wi-Fi IP with `ipconfig getifaddr en0`.

### Tests

```bash
cd mobile && flutter test
```

## Technology

Flutter (Dart) · `speech_to_text` · `flutter_tts` · Node.js · Anthropic Claude API (`@anthropic-ai/sdk`)

## Notes

- Speech recognition and text-to-speech come from the phone itself. If voice input isn't available, the keyboard button in the conversation screen lets you type instead.
- The backend must be reachable from the phone. For a demo, run it on a laptop on the same Wi-Fi.
- The default model is `claude-haiku-5-5`, the low-cost option (about $0.30 per 1,000 sentences). Set `SPEAKSMART_MODEL=claude-opus-5-5` in `.env` for the larger model.
