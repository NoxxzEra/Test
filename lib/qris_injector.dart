import 'dart:convert';
import 'dart:typed_data';

class QrisInjector {
  QrisInjector._();

  static String makeDynamic(String staticQris, int amount, String ref) {
    final fields = _parse(staticQris);
    fields['01'] = '12';
    fields['54'] = amount.toString();
    fields['62'] = _tlv('05', ref);
    fields.remove('63');

    final keys = fields.keys.toList()..sort();
    final sb = StringBuffer();
    for (final k in keys) {
      sb.write(_tlv(k, fields[k]!));
    }
    sb.write('6304');
    final crc = _crc16(utf8.encode(sb.toString()));
    sb.write(crc);
    return sb.toString();
  }

  static Map<String, String> _parse(String qris) {
    final fields = <String, String>{};
    var i = 0;
    while (i + 4 <= qris.length) {
      final tag = qris.substring(i, i + 2);
      final len = int.tryParse(qris.substring(i + 2, i + 4));
      if (len == null) break;
      final start = i + 4;
      final end = start + len;
      if (end > qris.length) break;
      fields[tag] = qris.substring(start, end);
      i = end;
    }
    return fields;
  }

  static String _tlv(String tag, String value) {
    final len = value.length.toString().padLeft(2, '0');
    return '$tag$len$value';
  }

  static String _crc16(List<int> data) {
    var crc = 0xFFFF;
    for (final b in data) {
      crc ^= (b & 0xFF) << 8;
      for (var i = 0; i < 8; i++) {
        if ((crc & 0x8000) != 0) {
          crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
        } else {
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  static Uint8List payloadBytes(String payload) =>
      Uint8List.fromList(utf8.encode(payload));
}