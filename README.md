# Fieldbook

A small offline first visit log for field agents. Record shop visits on a phone, see today's visits, and keep them available when the connection drops.

![Today's visit list](docs/previews/empty.png)

## Run

Requires Flutter 3.41.4 or later, Android SDK platform 36, JDK 17 or 21, and an Android emulator or connected device.

```sh
flutter pub get
flutter run
```

The app targets Android. It needs internet for the first dependency and Android build downloads. It needs no account, API key, or backend.

## Try it

1. Open **Log a visit**, enter a shop, choose an outcome, and optionally add a note. The app saves the visit to SQLite on the phone before showing it in the list.
2. Turn on airplane mode and save a visit. It appears as **Pending**. Close and reopen the app to confirm the visit remains.
3. Restore connectivity while Fieldbook is open. The app tries to sync pending visits and shows **Synced** after the local demo endpoint acknowledges them.
4. To see a failure and retry, open the three dot menu and choose **Fail next request**. Save a visit. It will show **Retry pending**, then retry automatically after two seconds. **Retry sync** retries immediately.

Use the menu's **Simulate offline** option for a quick connection demo. It lasts only until the app closes. For a restart check, use airplane mode on the device.

## Screens

| Today | Log a visit | Offline visit | Synced visit |
| --- | --- | --- | --- |
| ![Empty visit list](docs/previews/empty.png) | ![Visit form](docs/previews/form.png) | ![Visit waiting to sync](docs/previews/list.png) | ![Visit synced](docs/previews/synced.png) |

The screenshots are Flutter widget renders with simulated connectivity. A new installation starts with an empty list.

## Storage and sync

SQLite is the source of truth. Each visit gets a stable UUID and is saved locally before sync starts. Failed requests stay on the device and receive a persisted retry deadline. Backoff is 2, 4, 8, 16, 32, then 60 seconds. A single sync worker handles concurrent triggers. The fake endpoint keeps one receipt per visit UUID, allowing a safe retry after an interrupted acknowledgement.

Sync runs at launch, when connectivity returns, when the app resumes, after a save, and while the app is open for scheduled retries. Sync while the app is terminated is not implemented. The fake endpoint does not send data to a server or back up visits. Clearing app data removes them.

## Tests and checks

Run the tests and checks with:

```sh
dart format lib test
flutter analyze
flutter test
```

All 16 automated tests passed. They cover SQLite persistence, successful sync, failure and retry, offline saves, app resume, older pending visits, duplicate taps, validation, narrow screens, and the sync menu when options are toggled.

The Android debug APK built and its signature was verified. ADB detected a connected device, but the app was not installed or run on that device. The screenshots are widget renders, not device captures.


