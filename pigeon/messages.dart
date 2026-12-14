import 'package:pigeon/pigeon.dart';

// After editing, run: dart run pigeon --input pigeon/messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'adaptive_system_font',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/io/github/saksham245/adaptive_system_font/Messages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'io.github.saksham245.adaptive_system_font',
    ),
    swiftOut: 'ios/adaptive_system_font/Sources/adaptive_system_font/Messages.g.swift',
  ),
)
/// One font file Android uses for its default typeface.
class SystemFontFace {
  SystemFontFace({
    required this.bytes,
    required this.ttcIndex,
    required this.weight,
    required this.italic,
    this.path,
  });

  /// Whole font file, which may be a collection (TTC).
  Uint8List bytes;

  /// Face to use when [bytes] is a collection.
  int ttcIndex;

  /// Weight and slant that were requested when this file was found.
  int weight;
  bool italic;

  /// Source path, when Android exposes one. For diagnostics.
  String? path;
}

class SystemFontInfo {
  SystemFontInfo({
    required this.sdkInt,
    required this.isStockFont,
    required this.faces,
    required this.fingerprint,
    required this.unchanged,
  });

  /// Android API level, or the iOS major version.
  int sdkInt;

  /// True when the default font is the Roboto that Flutter already uses.
  bool isStockFont;

  List<SystemFontFace> faces;

  /// Changes when the default font does.
  String fingerprint;

  /// True when [fingerprint] matches the caller's, and nothing else was read.
  bool unchanged;
}

@HostApi()
abstract class AdaptiveSystemFontHostApi {
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  SystemFontInfo getSystemFont(String? knownFingerprint);
}
