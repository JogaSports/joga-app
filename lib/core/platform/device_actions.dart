import 'dart:convert';
import 'dart:typed_data';

import 'package:url_launcher/url_launcher.dart';

import 'device_actions_stub.dart'
    if (dart.library.js_interop) 'device_actions_web.dart' as impl;

/// What happened when the player shared or saved something.
enum ShareOutcome {
  /// The phone's share sheet opened and the player picked an app.
  shared,

  /// The browser downloaded the file (no share sheet on this device).
  downloaded,

  /// Copied to the clipboard instead.
  copied,

  /// The player closed the share sheet.
  cancelled,

  /// Nothing on this device can do it yet (mobile builds until the native
  /// share plugin is added).
  unavailable,
}

/// Things the app hands off to the phone or browser: maps, the share sheet,
/// downloads and the photo picker.
///
/// The web versions are in device_actions_web.dart and are what the demo
/// and staging sites use. On iOS and Android, maps works now; sharing and
/// photos get their native plugins when the store builds are set up.
abstract final class DeviceActions {
  /// Opens Google Maps (or the Maps app on a phone) searching for [query],
  /// usually the venue's address.
  static Future<bool> openMaps(String query) {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Opens the share sheet with a file (e.g. the result card). Where there
  /// is no share sheet, downloads it instead.
  static Future<ShareOutcome> shareFile({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? text,
  }) =>
      impl.shareFile(
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
        text: text,
      );

  /// Saves a file to the device's downloads. On an iPhone, a calendar file
  /// opens straight into "Add to Calendar".
  static Future<ShareOutcome> download({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) =>
      impl.download(bytes: bytes, fileName: fileName, mimeType: mimeType);

  /// Opens the share sheet with a message and link. Where there is no share
  /// sheet, copies the message to the clipboard.
  static Future<ShareOutcome> shareText({
    required String title,
    required String text,
    required String url,
  }) =>
      impl.shareText(title: title, text: text, url: url);

  /// Lets the player choose a photo. Null if they cancel or it isn't
  /// available on this device yet.
  static Future<Uint8List?> pickImage() => impl.pickImage();

  /// Saves a calendar event file for a game.
  static Future<ShareOutcome> addToCalendar({
    required String id,
    required String title,
    required String location,
    required String details,
    required DateTime startsAt,
    required Duration duration,
  }) {
    final ics = calendarFile(
      id: id,
      title: title,
      location: location,
      details: details,
      startsAt: startsAt,
      duration: duration,
    );
    return download(
      bytes: Uint8List.fromList(utf8.encode(ics)),
      fileName: 'joga-game.ics',
      mimeType: 'text/calendar',
    );
  }

  /// An iCalendar (.ics) file with one event. Works with Apple, Google and
  /// Outlook calendars.
  static String calendarFile({
    required String id,
    required String title,
    required String location,
    required String details,
    required DateTime startsAt,
    required Duration duration,
    DateTime? createdAt,
  }) {
    String stamp(DateTime t) {
      final u = t.toUtc();
      String two(int n) => n.toString().padLeft(2, '0');
      return '${u.year}${two(u.month)}${two(u.day)}T'
          '${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
    }

    // Commas, semicolons and backslashes must be escaped in text values.
    String text(String v) => v
        .replaceAll(r'\', r'\\')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,')
        .replaceAll('\n', r'\n');

    return [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//Joga Sports//Joga//EN',
      'CALSCALE:GREGORIAN',
      'METHOD:PUBLISH',
      'BEGIN:VEVENT',
      'UID:$id@jogasports.co.uk',
      'DTSTAMP:${stamp(createdAt ?? DateTime.now())}',
      'DTSTART:${stamp(startsAt)}',
      'DTEND:${stamp(startsAt.add(duration))}',
      'SUMMARY:${text(title)}',
      'LOCATION:${text(location)}',
      'DESCRIPTION:${text(details)}',
      'BEGIN:VALARM',
      'TRIGGER:-PT2H',
      'ACTION:DISPLAY',
      'DESCRIPTION:${text(title)}',
      'END:VALARM',
      'END:VEVENT',
      'END:VCALENDAR',
      '',
    ].join('\r\n');
  }
}
