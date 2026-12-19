import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'device_actions.dart';

// Browser versions, used by the demo and staging sites. Phones get the
// real share sheet (Web Share API); laptops download or copy instead.

bool _has(JSObject object, String name) => object.has(name);

bool _canShare(web.ShareData data) {
  final navigator = web.window.navigator;
  if (!_has(navigator, 'share')) return false;
  if (!_has(navigator, 'canShare')) return true;
  try {
    return navigator.canShare(data);
  } catch (_) {
    return false;
  }
}

Future<ShareOutcome> _share(web.ShareData data) async {
  try {
    await web.window.navigator.share(data).toDart;
    return ShareOutcome.shared;
  } catch (_) {
    // AbortError: the player closed the sheet.
    return ShareOutcome.cancelled;
  }
}

Future<ShareOutcome> shareFile({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  String? text,
}) async {
  final file = web.File(
    <JSAny>[bytes.toJS].toJS,
    fileName,
    web.FilePropertyBag(type: mimeType),
  );
  final data = text == null
      ? web.ShareData(files: <web.File>[file].toJS)
      : web.ShareData(files: <web.File>[file].toJS, text: text);
  if (_canShare(data)) return _share(data);
  return download(bytes: bytes, fileName: fileName, mimeType: mimeType);
}

Future<ShareOutcome> download({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) async {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.appendChild(link);
  link.click();
  link.remove();
  // Give the browser a moment to start the download before freeing it.
  Timer(const Duration(seconds: 5), () => web.URL.revokeObjectURL(url));
  return ShareOutcome.downloaded;
}

Future<ShareOutcome> shareText({
  required String title,
  required String text,
  required String url,
}) async {
  final data = web.ShareData(title: title, text: text, url: url);
  if (_canShare(data)) return _share(data);
  await Clipboard.setData(ClipboardData(text: '$text $url'));
  return ShareOutcome.copied;
}

Future<Uint8List?> pickImage() {
  final picked = Completer<Uint8List?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/*';
  input.onchange = ((web.Event _) {
    final file = input.files?.item(0);
    if (file == null) {
      picked.complete(null);
      return;
    }
    file.arrayBuffer().toDart.then(
          (buffer) => picked.complete(buffer.toDart.asUint8List()),
          onError: (Object _) => picked.complete(null),
        );
  }).toJS;
  input.click();
  return picked.future;
}
