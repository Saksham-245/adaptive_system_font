import 'dart:typed_data';

const int _ttcTag = 0x74746366; // 'ttcf'
const Set<int> _sfntTags = {
  0x00010000, // TrueType
  0x4F54544F, // 'OTTO'
  0x74727565, // 'true'
};

/// Returns a single TTF/OTF font that Flutter's `FontLoader` can read.
///
/// Plain fonts are returned unchanged; for a collection, face [index] is copied
/// out. Returns null for other formats or damaged data.
Uint8List? toStandaloneFont(Uint8List source, int index) {
  if (source.length < 12) return null;
  final data = ByteData.sublistView(source);
  final tag = data.getUint32(0);
  if (_sfntTags.contains(tag)) return source;
  if (tag != _ttcTag) return null;
  try {
    return _extract(source, data, index);
  } on RangeError {
    return null;
  }
}

Uint8List? _extract(Uint8List source, ByteData data, int index) {
  if (index < 0 || index >= data.getUint32(8)) return null;
  final directory = data.getUint32(12 + index * 4);
  final sfnt = data.getUint32(directory);
  if (!_sfntTags.contains(sfnt)) return null;

  final count = data.getUint16(directory + 4);
  final headerLength = 12 + count * 16;
  var total = headerLength;
  for (var i = 0; i < count; i++) {
    final record = directory + 12 + i * 16;
    final offset = data.getUint32(record + 8);
    final length = data.getUint32(record + 12);
    if (offset + length > source.length) return null;
    total += _pad(length);
  }

  final output = Uint8List(total);
  final out = ByteData.sublistView(output);
  // The offset table (version, table count, search fields) is copied as is.
  output.setRange(0, 12, source, directory);
  var position = headerLength;
  for (var i = 0; i < count; i++) {
    final record = directory + 12 + i * 16;
    final target = 12 + i * 16;
    final offset = data.getUint32(record + 8);
    final length = data.getUint32(record + 12);
    output.setRange(target, target + 16, source, record);
    out.setUint32(target + 8, position);
    output.setRange(position, position + length, source, offset);
    position += _pad(length);
  }
  return output;
}

int _pad(int length) => (length + 3) & ~3;
