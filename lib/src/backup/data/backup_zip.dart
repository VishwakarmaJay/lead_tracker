import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:lead_tracker/src/backup/data/backup_manifest.dart';
import 'package:path/path.dart' as p;

/// Writes the backup zip. Files are streamed from disk (never all in
/// memory); recordings are stored uncompressed — audio is already
/// compressed. Pure Dart: safe to run in `Isolate.run`.
Future<void> writeBackupZip({
  required String zipPath,
  required String databaseSnapshotPath,
  required String documentsPath,
  required String manifestJson,
  required List<String> recordingPaths,
}) async {
  final encoder = ZipFileEncoder()..create(zipPath);
  try {
    encoder.addArchiveFile(
      ArchiveFile.string(backupManifestName, manifestJson),
    );
    await encoder.addFile(File(databaseSnapshotPath), backupDatabaseName);
    for (final relative in recordingPaths) {
      await encoder.addFile(
        File(p.join(documentsPath, relative)),
        _zipName(relative),
        ZipFileEncoder.STORE,
      );
    }
  } finally {
    await encoder.close();
  }
}

/// Extracts a backup zip into [outputPath] and returns the manifest text.
///
/// Refuses unsafe entries (absolute paths, `..`) and anything outside the
/// expected layout, so a crafted zip can't write elsewhere. Throws
/// [FormatException] when the file isn't a Lead Tracker backup.
String extractBackupZip(String zipPath, String outputPath) {
  final input = InputFileStream(zipPath);
  try {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBuffer(input);
    } on Object {
      throw const FormatException('This file is not a readable zip.');
    }
    String? manifest;
    var hasDatabase = false;
    for (final file in archive.files) {
      if (!file.isFile) {
        continue;
      }
      final name = file.name.replaceAll(r'\', '/');
      if (!_isSafe(name)) {
        throw const FormatException('The backup contains unexpected files.');
      }
      if (name == backupManifestName) {
        manifest = utf8.decode(file.content as List<int>);
        continue;
      }
      if (name == backupDatabaseName) {
        hasDatabase = true;
      } else if (!name.startsWith('recordings/')) {
        continue; // Ignore anything else (future additions).
      }
      final target = File(p.join(outputPath, name));
      target.parent.createSync(recursive: true);
      final output = OutputFileStream(target.path);
      try {
        file.writeContent(output);
      } finally {
        output.closeSync();
      }
    }
    if (manifest == null || !hasDatabase) {
      throw const FormatException('This is not a Lead Tracker backup.');
    }
    return manifest;
  } finally {
    input.closeSync();
  }
}

String _zipName(String relative) => relative.replaceAll(r'\', '/');

bool _isSafe(String name) {
  if (name.isEmpty || name.startsWith('/') || name.contains(':')) {
    return false;
  }
  return !name.split('/').any((part) => part == '..');
}
