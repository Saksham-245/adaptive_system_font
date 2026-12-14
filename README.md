# adaptive_system_font

Makes Flutter text follow the system font on Android and iOS, including a font picked in
manufacturer settings, the way Jetpack Compose's `FontFamily.Default` does.

> Tested on a Galaxy S24 (Android 17, One UI 9) with a user-selected font, and on
> emulators: Android 17, Android 11 and iOS 27.2. Not yet tested on Android 7 to
> 10 or on other Samsung models.

## Use

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Awaiting here avoids a font swap on the first frame.
  await AdaptiveSystemFont.load();
  runApp(
    AdaptiveSystemFontBuilder(
      builder: (context, fontFamily) =>
          MaterialApp(theme: ThemeData(fontFamily: fontFamily)),
    ),
  );
}
```

The builder rebuilds when the user picks another font: the plugin checks each
time the app is resumed, so no restart is needed. Without the builder, listen to
`AdaptiveSystemFont.listenable`.

On a Galaxy S24, changing the font style makes Android recreate the activity.
The new font loads automatically, but Flutter starts afresh, so keep any state
you need with [state restoration](https://api.flutter.dev/flutter/widgets/RestorationMixin-mixin.html)
or storage.

## Behaviour

| Device | Result (`SystemFont.status`) |
| --- | --- |
| Android 7+, non-Roboto default font | `applied` |
| Android 7+, stock Roboto | `stockFont`, Flutter default kept |
| Font file can't be identified | `notFound`, Flutter default kept |
| iOS | `stockFont`, Flutter already uses San Francisco |
| Web, desktop | `unsupported`, Flutter default kept |
| Unreadable font | `failed`, Flutter default kept |

## Android 11 and older

There is no API that names the font file, so the plugin draws sample text and
looks for a readable font file with identical pixels. Fonts kept somewhere an
app cannot read are reported as `notFound`. Samsung store fonts are searched for
on Android 10 and older only, because Android 11 hides other apps.

## iOS

iOS has no user-selectable system font and Flutter already uses San Francisco, so
the plugin changes nothing there. Native iOS text is spaced a little tighter at
body sizes; set `letterSpacing` in your theme if you need to match it.

## Limits

- A font change is picked up when the app is resumed. Each new font stays in
  memory until the app closes, because Flutter cannot unload fonts.
- Text with its own `fontFamily` is not changed.
- One font file per style is loaded; other scripts use Flutter's normal fallback.
- Fonts larger than 20 MB are skipped.
- A variable font with a built-in italic (such as Roboto) gets a slanted upright
  in Flutter, so italics can differ slightly from native text.

## Test app

```sh
cd example && flutter run
```

It shows each style in Flutter and in a native `TextView`; they should match.

