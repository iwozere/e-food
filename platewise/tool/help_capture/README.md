# Help media (CR-10)

The help pages in `help/` use two kinds of pictures, both made from the real
app with invented demo data (`demo_data.dart`). Nothing personal ends up in
them, and they can be remade after UI changes.

| What | Made by | Needs |
|---|---|---|
| Stills: `help/media/<lang>/<screen>.png` | `flutter test tool/help_capture/stills_test.dart` | nothing but Flutter |
| Clips: `help/media/<lang>/<scene>.webp` + `-poster.png` | `python tool/help_capture/capture.py` | an Android emulator, ffmpeg |

Run both from `platewise/`. After either, run `flutter test` (the help page
tests check that every referenced file exists and the size budget holds).

## Clips

The scenes are in `integration_test/help_scenes_test.dart`; the harness
(`integration_test/help_scenes/harness.dart`) swaps the camera, scanner,
image picker and Gemini for demo stand-ins and draws a circle at each tap.
`capture.py` runs the scenes once per language, records the screen between
each scene's start and end markers, and converts the video:

```
python tool/help_capture/capture.py                 # all scenes, en and de
python tool/help_capture/capture.py --scene capture --locale de
```

The status bar is put into demo mode (09:41, full battery) while recording.

### Emulator

Any x86_64 image from API 34 works; the clips were made on a 1080 × 2400,
420 dpi AVD named `platewise_help` (Android 16, Google Play image). With the
SDK command-line tools:

```
sdkmanager "system-images;android-36;google_apis_playstore;x86_64"
avdmanager create avd -n platewise_help -k "system-images;android-36;google_apis_playstore;x86_64" -d pixel_7
emulator -avd platewise_help -no-snapshot-save -no-boot-anim -no-audio
```

Android Studio's Device Manager does the same.

### ffmpeg

Needs the `libwebp_anim` encoder: `ffmpeg -encoders | grep webp`. The usual
builds (winget `Gyan.FFmpeg`, Homebrew, most Linux packages) have it.
