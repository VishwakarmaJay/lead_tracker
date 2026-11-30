import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'document_saver.g.dart';

/// Opens Android's "Save to…" screen and streams an app-private file to
/// the place the user picks. Kotlin side: `DocumentBridge.kt`.
class DocumentSaver {
  const DocumentSaver();

  static const _channel = MethodChannel('lead_tracker/documents');

  /// True when saved, false when the user backed out. Throws a
  /// `PlatformException` (mapped by `.guard()`) when writing fails.
  Future<bool> save({
    required String path,
    required String suggestedName,
    String mimeType = 'application/zip',
  }) async {
    final saved = await _channel.invokeMethod<bool>('saveFile', {
      'path': path,
      'name': suggestedName,
      'mimeType': mimeType,
    });
    return saved ?? false;
  }
}

@riverpod
DocumentSaver documentSaver(Ref ref) => const DocumentSaver();
