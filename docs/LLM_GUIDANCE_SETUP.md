# Bible Guidance Bot

Boundless Connect now includes a Bible Guidance screen. The feature has two modes:

- Demo mode uses the in-app approved passage catalog and never sends the problem to a server.
- Firebase mode calls the `generateGuidance` callable function. The LLM key remains in Cloud Functions and is never bundled into Flutter.

## Flutter setup

Install the new package and run the app:

```bash
flutter pub get
flutter run
```

Connected mode is enabled with:

```bash
flutter run --dart-define=USE_FIREBASE=true
```

## Cloud Function setup

Install function dependencies:

```bash
cd functions
npm install
cd ..
```

Store the key as a Firebase Secret. Do not commit it to Git:

```bash
firebase functions:secrets:set OPENAI_API_KEY
firebase deploy --only functions:generateGuidance
```

The function uses an approved passage catalog and replaces any model-selected quotation with server-controlled text. User messages are not written to Firestore by this feature. Review Firebase logs and retention settings before production deployment.

Connected mode keeps the approved catalog authoritative. The LLM may choose two or three approved passages, but it cannot invent a reference or quotation. The server validates every selected reference before returning the response.

## Optional local LLM mode

The app can also use a locally hosted Ollama model. This avoids OpenAI API charges and removes the need to add a hard-coded phrase for every new wording. The local model classifies the concern and chooses approved references; the Flutter app still validates every reference and supplies the approved passage text.

Install and start Ollama on the computer hosting the model:

```bash
brew install ollama
ollama serve
ollama pull qwen2.5:3b
```

Run the app in local-model mode:

```bash
# Mac desktop or iOS Simulator
flutter run --dart-define=USE_LOCAL_LLM=true

# Android Emulator
flutter run --dart-define=USE_LOCAL_LLM=true \
  --dart-define=LOCAL_LLM_URL=http://10.0.2.2:11434/api/generate
```

For a physical iPhone on the same Wi-Fi network, start Ollama so other devices can reach it and use the Mac's LAN address:

```bash
OLLAMA_HOST=0.0.0.0:11434 ollama serve
flutter run --dart-define=USE_LOCAL_LLM=true \
  --dart-define=LOCAL_LLM_URL=http://YOUR_MAC_LAN_IP:11434/api/generate
```

Local mode requires the computer running Ollama to remain available. Do not expose the Ollama port to the public internet. The Android and iOS local-network settings in this project are intended for development/local-model use and should be reviewed before production release.

## Safety and content review

The bot is for spiritual reflection, not diagnosis or treatment. The function includes a basic crisis gate, but the church should review and expand the escalation policy before release. Add a human pastoral contact workflow for abuse, violence, self-harm, medical emergencies, and other high-risk situations.

The included excerpts are from the World English Bible. Confirm the translation license and have pastoral leadership approve the catalog, language, escalation text, and theological framing before publishing.
