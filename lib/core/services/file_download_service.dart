import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../localization/locale_provider.dart';

class SavedFileResult {
  final String fileName;
  final String displayPath;
  final String openPath;

  const SavedFileResult({
    required this.fileName,
    required this.displayPath,
    required this.openPath,
  });
}

class FileDownloadService {
  static const MethodChannel _downloadsChannel =
      MethodChannel('com.finledger.finledger/downloads');

  static String sanitizeFileName(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_');
    return cleaned.isEmpty ? 'download.bin' : cleaned;
  }

  static String inferMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.xlsx')) {
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    }
    if (lower.endsWith('.xls')) return 'application/vnd.ms-excel';
    if (lower.endsWith('.csv')) return 'text/csv';
    if (lower.endsWith('.xml')) return 'application/xml';
    return 'application/octet-stream';
  }

  static Future<SavedFileResult> saveBytes({
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
  }) async {
    if (bytes.isEmpty) {
      throw StateError('Cannot save an empty file.');
    }
    final safeName = sanitizeFileName(fileName);
    final resolvedMime = mimeType ?? inferMimeType(safeName);

    if (!kIsWeb && Platform.isAndroid) {
      try {
        final res = await _downloadsChannel.invokeMapMethod<String, dynamic>(
          'saveToDownloads',
          <String, dynamic>{
            'fileName': safeName,
            'mimeType': resolvedMime,
            'bytes': bytes,
          },
        );
        final displayPath = res?['displayPath']?.toString();
        final openPath = res?['openPath']?.toString();
        if (displayPath != null && openPath != null) {
          return SavedFileResult(
            fileName: safeName,
            displayPath: displayPath,
            openPath: openPath,
          );
        }
      } on MissingPluginException {
        // Fallback for unit/widget tests or non-Activity embeddings
      }
    }

    Directory targetDir;
    if (!kIsWeb && Platform.isIOS) {
      targetDir = await getApplicationDocumentsDirectory();
    } else if (!kIsWeb) {
      targetDir = (await getDownloadsDirectory()) ??
          await getApplicationDocumentsDirectory();
    } else {
      throw UnsupportedError('Web download is not supported on this build.');
    }

    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    final file = File('${targetDir.path}${Platform.pathSeparator}$safeName');
    await file.writeAsBytes(bytes, flush: true);

    return SavedFileResult(
      fileName: safeName,
      displayPath: file.path,
      openPath: file.path,
    );
  }

  static Future<void> openFile(String path) async {
    await OpenFilex.open(path);
  }

  static Future<SavedFileResult> saveAndShowSnackBar(
    BuildContext context, {
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
    String? messagePrefix,
  }) async {
    final result = await saveBytes(
      bytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
    );
    if (!context.mounted) return result;
    showSavedSnackBar(
      context,
      result,
      messagePrefix: messagePrefix,
    );
    return result;
  }

  static void showSavedSnackBar(
    BuildContext context,
    SavedFileResult result, {
    String? messagePrefix,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final prefix = (messagePrefix != null && messagePrefix.trim().isNotEmpty)
        ? '${messagePrefix.trim()}: '
        : '';
    messenger.showSnackBar(
      SnackBar(
        content: Text('$prefix${result.fileName}'),
        backgroundColor: const Color(0xFF059669),
        action: SnackBarAction(
          label: context.l10n.openFileBtn,
          textColor: Colors.white,
          onPressed: () {
            openFile(result.openPath);
          },
        ),
      ),
    );
  }
}
