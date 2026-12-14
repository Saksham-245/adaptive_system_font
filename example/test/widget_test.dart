import 'package:adaptive_system_font/adaptive_system_font.dart';
import 'package:adaptive_system_font_example/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('applies the loaded family to the theme', (tester) async {
    await tester.pumpWidget(
      const TestApp(
        font: SystemFont(
          status: SystemFontStatus.applied,
          fontFamily: AdaptiveSystemFont.family,
        ),
      ),
    );
    final context = tester.element(find.text('System font test'));
    expect(
      Theme.of(context).textTheme.bodyMedium!.fontFamily,
      AdaptiveSystemFont.family,
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
