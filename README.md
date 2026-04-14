# FCM Demo — Activity #14

A minimal Flutter app demonstrating Firebase Cloud Messaging across all three
app states: **foreground**, **background**, and **terminated**.

---

## Files

| File                                       | Purpose                                               |
| ------------------------------------------ | ----------------------------------------------------- |
| `lib/main.dart`                            | Firebase init + background handler registration       |
| `lib/fcm_service.dart`                     | All FCM logic (permissions, token, 3-state handlers)  |
| `lib/home_screen.dart`                     | UI that reacts to incoming messages                   |
| `lib/firebase_options.dart`                | **Placeholder** — replace via `flutterfire configure` |
| `pubspec.yaml`                             | Dependencies                                          |
| `android/app/src/main/AndroidManifest.xml` | FCM permissions & channel config                      |

---

## Setup Steps

### 1. Create a Firebase Project

1. Go to [console.firebase.google.com](https://console.firebase.google.com)
2. Create a new project (disable Analytics if you like)
3. Add an **Android** app (use your app's package name, e.g. `com.example.fcm_demo`)

### 2. Install FlutterFire CLI & Configure

```bash
dart pub global activate flutterfire_cli
firebase login
flutterfire configure
```

This replaces `lib/firebase_options.dart` with your real credentials.

### 3. Add google-services.json (Android)

The `flutterfire configure` command downloads it automatically to
`android/app/google-services.json`. If not, download it from Firebase Console
and place it there manually.

### 4. Install dependencies

```bash
flutter pub get
```

### 5. Run

```bash
flutter run
```

---

## Testing Messages (Firebase Console)

1. Open Firebase Console → **Cloud Messaging** → **Send your first message**
2. Enter a **Title** and **Body**
3. Under **Target**, select your app
4. Under **Additional options → Custom data**, add key/value pairs (e.g. `screen: home`)
5. Send and observe the app:

| App State      | Handler Used         | Expected Behavior                                             |
| -------------- | -------------------- | ------------------------------------------------------------- |
| **Foreground** | `onMessage`          | Local notification banner appears; card added with teal badge |
| **Background** | `onMessageOpenedApp` | Tap notification → card added with orange badge               |
| **Terminated** | `getInitialMessage`  | Relaunch app → card added with red badge                      |

---

## What Each File Demonstrates

- **`fcm_service.dart`** — The core requirement: a dedicated service class that handles FCM
  registration, permission requests, token retrieval, and all three message state handlers.
- **`main.dart`** — The `@pragma('vm:entry-point')` top-level background handler, Firebase
  init before `runApp`, and calling the service's `init()`.
- **`home_screen.dart`** — UI updates driven by a `Stream<FCMMessage>`, displaying the
  message title, body, data payload, and which handler caught it.
