import 'package:adaptive_system_font/adaptive_system_font.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reads the device font without failing', (tester) async {
    final font = await AdaptiveSystemFont.load();
    // ignore: avoid_print
    print('status=${font.status.name} paths=${font.paths} ${font.error ?? ''}');
    expect(font.status, isNot(SystemFontStatus.failed));
  });
}
