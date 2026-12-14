# Project Context

## Name and purpose
`adaptive_system_font`: a Flutter plugin that makes app text follow the device's
system font (for example, a font a Samsung user selects in One UI), the way
Jetpack Compose's `FontFamily.Default` does.

## Tech stack
Flutter 3.50.2 / Dart 3.14.2, Kotlin (Android plugin side), Pigeon.
The test app lives in `example/`.

## Current phase
Version 1 built. Verified on a Galaxy S24 (Android 17, One UI 9): `TextRunShaper`
reports the user-selected Samsung font and Flutter renders it. Switching fonts
works there, through Android recreating the activity. Android 7 to 10 and the
in-place swap on resume are **not yet verified on a device**.

## Key constraints
- Android 7+ (API 24). Android 12+ asks the system which font file it uses; older
  versions find it by comparing rendered pixels. Fonts that can't be
  identified keep Flutter's default font without errors.
- iOS is supported with Flutter's own font (San Francisco); iOS has no
  user-selectable system font. Web and desktop keep Flutter's default.
- Font is applied at app start and re-checked on every resume, so a new font
  appears without restarting the app.
- Text with its own `fontFamily` is left alone.
- System font files are read on the device only; never bundled or redistributed.

## What "done" looks like
On a Samsung phone with a non-default font, text in the test app matches native
Android text. On a Pixel and on older Android, nothing changes and nothing breaks.
