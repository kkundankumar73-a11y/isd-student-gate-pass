import 'dart:io';

import 'package:flutter/services.dart';

class SavedLocalFileResult {
  final String displayPath;
  final String? uri;
  final bool savedViaSystemDownloads;

  const SavedLocalFileResult({
    required this.displayPath,
    this.uri,
    required this.savedViaSystemDownloads,
  });
}

/// Saves generated PDF, Excel (.xls), and CSV reports directly into the
/// device's public Downloads folder (Android MediaStore.Downloads / iOS Files)
/// with a safe local filesystem fallback on desktop/test environments.
class FileDownloadService {
  static const MethodChannel _channel =
      MethodChannel('com.isddumka.isd_gate_pass/files');

  static String mimeTypeForFormat(String format) {
    switch (format.toUpperCase()) {
      case 'PDF':
        return 'application/pdf';
      case 'XLS':
        return 'application/vnd.ms-excel';
      case 'CSV':
        return 'text/csv';
      default:
        return 'application/octet-stream';
    }
  }

  static Future<SavedLocalFileResult> saveToDownloads({
    required String filename,
    required String format,
    required Uint8List bytes,
  }) async {
    final mimeType = mimeTypeForFormat(format);

    if (Platform.isAndroid || Platform.isIOS) {
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>(
          'saveToDownloads',
          <String, dynamic>{
            'filename': filename,
            'mimeType': mimeType,
            'bytes': bytes,
          },
        );
        if (raw != null && raw['displayPath'] is String) {
          return SavedLocalFileResult(
            displayPath: raw['displayPath'] as String,
            uri: raw['uri'] as String?,
            savedViaSystemDownloads: true,
          );
        }
      } catch (_) {
        // Fall through to local directory fallback below.
      }
    }

    // Fallback for desktop / unit tests / older environments:
    final home = Platform.environment['HOME'];
    Directory targetDir;
    if (home != null && home.isNotEmpty) {
      targetDir = Directory('$home/Downloads/ISD_Gate_Pass');
    } else {
      targetDir = Directory('${Directory.systemTemp.path}/ISD_Gate_Pass_Reports');
    }
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    final outFile = File('${targetDir.path}/$filename');
    await outFile.writeAsBytes(bytes, flush: true);
    return SavedLocalFileResult(
      displayPath: outFile.path,
      uri: outFile.uri.toString(),
      savedViaSystemDownloads: false,
    );
  }

  static Future<bool> openSavedFile({
    required String? uri,
    required String format,
  }) async {
    if (uri == null || uri.isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('openSavedFile', {
        'uri': uri,
        'mimeType': mimeTypeForFormat(format),
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> shareSavedFile({
    required String? uri,
    required String filename,
    required String format,
  }) async {
    if (uri == null || uri.isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('shareSavedFile', {
        'uri': uri,
        'filename': filename,
        'mimeType': mimeTypeForFormat(format),
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
