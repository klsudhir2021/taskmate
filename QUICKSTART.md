# Quick Start

If you just want to run the app right now:

```bash
# 1. Generate Flutter platform shells (only needed once)
cd taskmate
flutter create . --project-name taskmate --org com.yourname

# 2. Move our overrides into place
cp android/AndroidManifest.xml android/app/src/main/AndroidManifest.xml

# 3. Install dependencies
flutter pub get

# 4. Get a free Groq key from https://console.groq.com

# 5. Run
flutter run --dart-define=GROQ_API_KEY=gsk_your_key_here
```

Connect an Android emulator, iOS simulator, or a physical device via USB
before step 5.

## Things to try once it's running

1. Tap **+ New task**, add "Send Q3 report" with a due date for tomorrow
2. Go to the **Assistant** tab and type: *"What are my office tasks today?"*
3. Try: *"Remind me to call the dentist next Tuesday at 4pm"* — it should
   parse and add a task automatically
4. Try: *"Draft a polite reply to my manager about pushing the Friday
   deadline by 2 days"* — it should generate an email body
5. Check the **Settings** tab to see your daily AI quota and Pro upgrade option

## Common issues

**"No Groq API key configured"** — you forgot the `--dart-define` flag, or
you're running from an IDE. In VS Code, edit `.vscode/launch.json`:

```json
{
  "configurations": [{
    "name": "TaskMate (Groq)",
    "type": "dart",
    "request": "launch",
    "program": "lib/main.dart",
    "args": ["--dart-define=GROQ_API_KEY=gsk_yourkey"]
  }]
}
```

**Notifications not firing on Android 12+** — go to your device's Settings →
Apps → TaskMate → Notifications and enable. Also enable "Alarms & reminders"
under Special app access.

**IAP products show as unavailable on emulator** — that's normal. You need
a physical device signed into a Play Store / App Store account that has been
added as a license tester. In debug mode, use the `[debug] toggle pro` button
on the paywall to bypass the store entirely.
