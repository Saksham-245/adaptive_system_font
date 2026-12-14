import 'dart:io';

import 'package:adaptive_system_font/adaptive_system_font.dart';
import 'package:adaptive_system_font/src/messages.g.dart';
import 'package:adaptive_system_font/src/ttc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApi extends AdaptiveSystemFontHostApi {
  _FakeApi(this.info);

  /// What the device reports now; null makes the call throw.
  SystemFontInfo? info;
  int calls = 0;

  @override
  Future<SystemFontInfo> getSystemFont(String? knownFingerprint) async {
    calls++;
    final current = info ?? (throw StateError('boom'));
    return current.fingerprint == knownFingerprint
        ? _info(fingerprint: current.fingerprint, unchanged: true)
        : current;
  }
}

SystemFontInfo _info({
  bool stock = false,
  bool unchanged = false,
  String fingerprint = 'a',
  List<Uint8List> fonts = const [],
}) => SystemFontInfo(
  sdkInt: 34,
  isStockFont: stock,
  fingerprint: fingerprint,
  unchanged: unchanged,
  faces: [
    for (final bytes in fonts)
      SystemFontFace(
        bytes: bytes,
        ttcIndex: 0,
        weight: 400,
        italic: false,
        path: '/data/fonts/Chosen.ttf',
      ),
  ],
);

Uint8List _roboto() => File(
  '${Platform.environment['FLUTTER_ROOT']}'
  '/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
).readAsBytesSync();

Future<SystemFont> _load(_FakeApi api) => SystemFontController(api).refresh();

/// A collection with one face holding a single four-byte-padded table.
Uint8List _collection(List<int> table) {
  const directory = 16;
  const tableOffset = directory + 12 + 16;
  final bytes = Uint8List(tableOffset + table.length);
  final data = ByteData.sublistView(bytes)
    ..setUint32(0, 0x74746366)
    ..setUint32(4, 0x00010000)
    ..setUint32(8, 1)
    ..setUint32(12, directory)
    ..setUint32(directory, 0x00010000)
    ..setUint16(directory + 4, 1)
    ..setUint32(directory + 12, 0x6E616D65) // 'name'
    ..setUint32(directory + 20, tableOffset)
    ..setUint32(directory + 24, table.length);
  bytes.setRange(tableOffset, bytes.length, table);
  assert(data.lengthInBytes == bytes.length);
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('toStandaloneFont', () {
    test('returns a plain TTF unchanged', () {
      final ttf = Uint8List(12)..[1] = 1;
      expect(toStandaloneFont(ttf, 0), same(ttf));
    });

    test('copies a face out of a collection', () {
      final result = toStandaloneFont(_collection([1, 2, 3, 4, 5]), 0)!;
      final data = ByteData.sublistView(result);
      expect(data.getUint32(0), 0x00010000);
      expect(data.getUint32(20), 28, reason: 'table offset is rewritten');
      expect(result.sublist(28), [1, 2, 3, 4, 5, 0, 0, 0]);
    });

    test('rejects bad index, unknown format and truncated data', () {
      final ttc = _collection([1, 2, 3, 4]);
      expect(toStandaloneFont(ttc, 1), isNull);
      expect(toStandaloneFont(Uint8List(12), 0), isNull);
      expect(toStandaloneFont(ttc.sublist(0, 20), 0), isNull);
    });
  });

  group('load', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('applies a font the device reports', () async {
      final font = await _load(_FakeApi(_info(fonts: [_roboto()])));
      expect(font.status, SystemFontStatus.applied);
      expect(font.fontFamily, AdaptiveSystemFont.family);
      expect(font.paths, ['/data/fonts/Chosen.ttf']);
    });

    test('keeps the default for a stock font', () async {
      final font = await _load(_FakeApi(_info(stock: true)));
      expect(font.status, SystemFontStatus.stockFont);
      expect(font.fontFamily, isNull);
    });

    test('reports notFound when no faces come back', () async {
      final font = await _load(_FakeApi(_info()));
      expect(font.status, SystemFontStatus.notFound);
    });

    test('fails quietly on an unsupported format', () async {
      final font = await _load(_FakeApi(_info(fonts: [Uint8List(64)])));
      expect(font.status, SystemFontStatus.failed);
      expect(font.fontFamily, isNull);
    });

    test('fails quietly when the platform call throws', () async {
      final font = await _load(_FakeApi(null));
      expect(font.status, SystemFontStatus.failed);
    });

    test('asks the platform on iOS too', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final font = await _load(_FakeApi(_info(stock: true)));
      expect(font.status, SystemFontStatus.stockFont);
      expect(font.fontFamily, isNull);
    });

    test('is unsupported on desktop', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      final font = await _load(_FakeApi(null));
      expect(font.status, SystemFontStatus.unsupported);
    });
  });

  group('refresh', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    late _FakeApi api;
    late SystemFontController controller;
    late int changes;

    Future<void> start() async {
      api = _FakeApi(_info(fonts: [_roboto()]));
      controller = SystemFontController(api);
      await controller.refresh();
      changes = 0;
      controller.addListener(() => changes++);
    }

    test('does nothing while the font is the same', () async {
      await start();
      await controller.refresh();
      expect(changes, 0);
    });

    test('loads a newly picked font under a new family', () async {
      await start();
      api.info = _info(fingerprint: 'b', fonts: [_roboto()]);
      await controller.refresh();
      expect(controller.value.fontFamily, '${AdaptiveSystemFont.family}2');
      expect(changes, 1);
    });

    test('reuses the family when switching back', () async {
      await start();
      api.info = _info(fingerprint: 'b', stock: true);
      await controller.refresh();
      expect(controller.value.fontFamily, isNull);
      api.info = _info(fonts: [_roboto()]);
      await controller.refresh();
      expect(controller.value.fontFamily, AdaptiveSystemFont.family);
    });

    test('keeps a working font when a later lookup fails', () async {
      await start();
      api.info = null;
      await controller.refresh();
      expect(controller.value.status, SystemFontStatus.applied);
      expect(changes, 0);
    });

    test('runs on resume only', () async {
      await start();
      controller.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(api.calls, 1);
      controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(api.calls, 2);
    });
  });
}
