import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'messages.g.dart';
import 'ttc.dart';

/// Outcome of looking up the system font.
enum SystemFontStatus {
  /// The system font was loaded; use [SystemFont.fontFamily].
  applied,

  /// The device uses the same font Flutter already does. Always so on iOS.
  stockFont,

  /// Web or desktop.
  unsupported,

  /// The device's font could not be identified; Flutter's default stays in use.
  notFound,

  /// Reading or loading the font failed; Flutter's default stays in use.
  failed,
}

/// The result of looking up the system font.
@immutable
class SystemFont {
  const SystemFont({
    required this.status,
    this.fontFamily,
    this.paths = const [],
    this.error,
  });

  final SystemFontStatus status;

  /// Pass to `ThemeData(fontFamily:)`. Null means keep Flutter's default.
  final String? fontFamily;

  /// Font files Android reported, for diagnostics.
  final List<String> paths;

  final String? error;
}

/// Loads the system font into Flutter and keeps it up to date.
class AdaptiveSystemFont {
  AdaptiveSystemFont._();

  /// Family name of the first loaded font. A font selected later gets a
  /// numbered name, because Flutter cannot unload a family.
  static const String family = 'AdaptiveSystemFont';

  static final SystemFontController _controller = SystemFontController(
    AdaptiveSystemFontHostApi(),
  );
  static Future<SystemFont>? _first;

  /// The current font. Notifies when the user picks another one.
  static ValueListenable<SystemFont> get listenable => _controller;

  /// Loads the system font and starts watching for changes. Never throws.
  ///
  /// Call `WidgetsFlutterBinding.ensureInitialized()` first when awaiting this
  /// before `runApp`.
  static Future<SystemFont> load() => _first ??= _start();

  /// Looks again now. This already happens whenever the app is resumed.
  static Future<SystemFont> refresh() => _controller.refresh();

  static Future<SystemFont> _start() {
    WidgetsBinding.instance.addObserver(_controller);
    return _controller.refresh();
  }
}

/// Holds the current [SystemFont] and reloads it when the app is resumed.
@visibleForTesting
class SystemFontController extends ValueNotifier<SystemFont>
    with WidgetsBindingObserver {
  SystemFontController(this._api)
    : super(const SystemFont(status: SystemFontStatus.unsupported));

  final AdaptiveSystemFontHostApi _api;

  /// Fonts already registered with Flutter, so switching back reuses them.
  final Map<String, SystemFont> _loaded = {};
  String? _fingerprint;
  int _families = 0;
  Future<SystemFont>? _pending;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  /// Concurrent calls share one lookup.
  Future<SystemFont> refresh() =>
      _pending ??= _refresh().whenComplete(() => _pending = null);

  Future<SystemFont> _refresh() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return value;
    }
    var paths = const <String>[];
    try {
      final info = await _api.getSystemFont(_fingerprint);
      if (info.unchanged) return value;
      final known = _loaded[info.fingerprint];
      if (known != null) {
        _fingerprint = info.fingerprint;
        return value = known;
      }
      paths = [
        for (final face in info.faces)
          if (face.path != null) face.path!,
      ];
      final font = await _register(info, paths);
      // A failure is not remembered, so the next resume tries again.
      if (font.status != SystemFontStatus.failed) {
        _fingerprint = info.fingerprint;
        _loaded[info.fingerprint] = font;
      }
      return _show(font);
    } catch (error, stack) {
      debugPrint('adaptive_system_font: $error\n$stack');
      return _show(
        SystemFont(
          status: SystemFontStatus.failed,
          paths: paths,
          error: '$error',
        ),
      );
    }
  }

  /// A failed refresh leaves a working font in place.
  SystemFont _show(SystemFont font) {
    if (font.status == SystemFontStatus.failed &&
        value.status == SystemFontStatus.applied) {
      return value;
    }
    return value = font;
  }

  Future<SystemFont> _register(SystemFontInfo info, List<String> paths) async {
    if (info.isStockFont) {
      return SystemFont(status: SystemFontStatus.stockFont, paths: paths);
    }
    if (info.faces.isEmpty) {
      return const SystemFont(status: SystemFontStatus.notFound);
    }
    final fonts = [
      for (final face in info.faces)
        ?toStandaloneFont(face.bytes, face.ttcIndex),
    ];
    if (fonts.isEmpty) {
      return SystemFont(
        status: SystemFontStatus.failed,
        paths: paths,
        error: 'No font in a supported format (TTF, OTF, TTC).',
      );
    }
    _families++;
    final name = _families == 1
        ? AdaptiveSystemFont.family
        : '${AdaptiveSystemFont.family}$_families';
    final loader = FontLoader(name);
    for (final bytes in fonts) {
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
    return SystemFont(
      status: SystemFontStatus.applied,
      fontFamily: name,
      paths: paths,
    );
  }
}
