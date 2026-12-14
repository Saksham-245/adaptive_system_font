import 'package:adaptive_system_font/adaptive_system_font.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Loading before runApp avoids a visible font swap on the first frame.
  await AdaptiveSystemFont.load();
  runApp(
    // Rebuilds when the user picks another font.
    ValueListenableBuilder<SystemFont>(
      valueListenable: AdaptiveSystemFont.listenable,
      builder: (context, current, _) => TestApp(font: current),
    ),
  );
}

class TestApp extends StatelessWidget {
  const TestApp({super.key, required this.font});

  final SystemFont font;

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: ThemeData(fontFamily: font.fontFamily),
    home: ComparisonPage(font: font),
  );
}

const _sample = 'Hamburgefonstiv 0123456789 Il1 Gg Qq';

class ComparisonPage extends StatelessWidget {
  const ComparisonPage({super.key, required this.font});

  final SystemFont font;

  @override
  Widget build(BuildContext context) {
    final android = defaultTargetPlatform == TargetPlatform.android;
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final label = Theme.of(context).textTheme.labelMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('System font test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SelectableText(
                [
                  'Status: ${font.status.name}',
                  'Family: ${font.fontFamily ?? 'Flutter default'}',
                  for (final path in font.paths) path,
                  if (font.error != null) 'Error: ${font.error}',
                ].join('\n'),
              ),
            ),
          ),
          for (final (name, weight, italic) in const [
            ('Regular', FontWeight.w400, false),
            ('Medium', FontWeight.w500, false),
            ('Bold', FontWeight.w700, false),
            ('Italic', FontWeight.w400, true),
          ]) ...[
            const SizedBox(height: 16),
            Text('$name: Flutter', style: label),
            Text(
              _sample,
              maxLines: 1,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 18,
                letterSpacing: 0,
                fontWeight: weight,
                fontStyle: italic ? FontStyle.italic : FontStyle.normal,
              ),
            ),
            if (android || ios) ...[
              Text(
                '$name: native ${android ? 'Android' : 'iOS'}',
                style: label,
              ),
              SizedBox(
                height: 30,
                // A native view keeps its typeface, so make a new one when
                // the font changes.
                key: ValueKey('$name ${font.fontFamily}'),
                child: _nativeText({
                  'text': _sample,
                  'weight': weight.value,
                  'italic': italic,
                  'size': 18.0,
                }),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

Widget _nativeText(Map<String, Object> params) {
  const type = 'native-text';
  const codec = StandardMessageCodec();
  return defaultTargetPlatform == TargetPlatform.iOS
      ? UiKitView(
          viewType: type,
          creationParams: params,
          creationParamsCodec: codec,
        )
      : AndroidView(
          viewType: type,
          creationParams: params,
          creationParamsCodec: codec,
        );
}
