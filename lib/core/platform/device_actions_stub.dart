import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'device_actions.dart';

// iOS and Android, until the native share and photo plugins are added with
// the store builds. Text falls back to the clipboard.

Future<ShareOutcome> shareFile({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  String? text,
}) async =>
    ShareOutcome.unavailable;

Future<ShareOutcome> download({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) async =>
    ShareOutcome.unavailable;

Future<ShareOutcome> shareText({
  required String title,
  required String text,
  required String url,
}) async {
  await Clipboard.setData(ClipboardData(text: '$text $url'));
  return ShareOutcome.copied;
}

Future<Uint8List?> pickImage() async => null;
