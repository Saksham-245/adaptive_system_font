import 'package:flutter/widgets.dart';

import 'system_font.dart';

/// Rebuilds with the system font family, at start and whenever it changes.
///
/// ```dart
/// AdaptiveSystemFontBuilder(
///   builder: (context, fontFamily) => MaterialApp(
///     theme: ThemeData(fontFamily: fontFamily),
///     home: const HomePage(),
///   ),
/// )
/// ```
class AdaptiveSystemFontBuilder extends StatefulWidget {
  const AdaptiveSystemFontBuilder({super.key, required this.builder});

  /// `fontFamily` is null while loading and whenever Flutter's default should
  /// be kept.
  final Widget Function(BuildContext context, String? fontFamily) builder;

  @override
  State<AdaptiveSystemFontBuilder> createState() =>
      _AdaptiveSystemFontBuilderState();
}

class _AdaptiveSystemFontBuilderState extends State<AdaptiveSystemFontBuilder> {
  @override
  void initState() {
    super.initState();
    AdaptiveSystemFont.load();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<SystemFont>(
    valueListenable: AdaptiveSystemFont.listenable,
    builder: (context, font, _) => widget.builder(context, font.fontFamily),
  );
}
