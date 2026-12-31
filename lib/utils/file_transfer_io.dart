import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _channel = MethodChannel('id.uwitku.uwitku_mobile/file_transfer');

Future<String?> downloadTextFile({
  required String filename,
  required String content,
  String mimeType = 'text/plain;charset=utf-8',
}) async {
  if (Platform.isAndroid) {
    return _channel.invokeMethod<String>('saveTextFile', {
      'filename': filename,
      'content': content,
      'mimeType': mimeType,
    });
  }
  final dir = await getApplicationDocumentsDirectory();
  final outPath = p.join(dir.path, filename);
  await File(outPath).writeAsString(content, encoding: utf8);
  return outPath;
}

Future<({String name, String content})?> pickTextFile({
  required String accept,
}) async {
  if (Platform.isAndroid) {
    final res = await _channel.invokeMapMethod<String, dynamic>('pickTextFile', {
      'accept': accept,
    });
    if (res == null) return null;
    final name = res['name'] as String?;
    final content = res['content'] as String?;
    if (name == null || content == null) return null;
    return (name: name, content: content);
  }
  return null;
}
