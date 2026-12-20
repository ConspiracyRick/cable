# Cable for Android TV

This is a standalone Android/Google TV project containing a copy of the Cable web app under `app/src/main/assets/cable`.

## Build

Open `android-tv` in Android Studio, select an Android TV or phone emulator target, and run `:app`.

The build requires Android SDK 35 and a `ANDROID_HOME` or `ANDROID_SDK_ROOT` environment variable.

For a command-line build:

```bash
cd android-tv
./gradlew assembleDebug
```

The APK is written to `app/build/outputs/apk/debug/app-debug.apk`.

## Android TV behavior

- Declares the Leanback launcher category and a TV banner.
- Runs in landscape with a fullscreen WebView.
- Maps DPAD, Enter, Back, channel, media, menu, guide, info, caption, and number keys to Cable's keyboard handlers.
