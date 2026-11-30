import 'package:flutter/foundation.dart';

/// Identifies a Lead Tracker backup zip.
const backupFormat = 'lead_tracker_backup';

/// Bump when the zip layout changes; restores refuse newer formats.
const backupFormatVersion = 1;

const backupManifestName = 'manifest.json';
const backupDatabaseName = 'lead_tracker.db';

@immutable
class BackupCounts {
  const BackupCounts({
    required this.leads,
    required this.calls,
    required this.followUps,
    required this.recordings,
  });

  factory BackupCounts.fromJson(Map<String, Object?> json) => BackupCounts(
    leads: _field<int>(json, 'leads'),
    calls: _field<int>(json, 'calls'),
    followUps: _field<int>(json, 'followUps'),
    recordings: _field<int>(json, 'recordings'),
  );

  final int leads;
  final int calls;
  final int followUps;
  final int recordings;

  Map<String, Object?> toJson() => {
    'leads': leads,
    'calls': calls,
    'followUps': followUps,
    'recordings': recordings,
  };

  @override
  String toString() =>
      '$leads leads, $calls calls, $followUps follow-ups, '
      '$recordings recordings';
}

/// One recording inside the zip, at the same relative path it has in the app.
@immutable
class BackupRecordingEntry {
  const BackupRecordingEntry({
    required this.path,
    required this.sha256,
    required this.size,
  });

  factory BackupRecordingEntry.fromJson(Map<String, Object?> json) =>
      BackupRecordingEntry(
        path: _field<String>(json, 'path'),
        sha256: _field<String>(json, 'sha256'),
        size: _field<int>(json, 'size'),
      );

  final String path;
  final String sha256;
  final int size;

  Map<String, Object?> toJson() => {
    'path': path,
    'sha256': sha256,
    'size': size,
  };
}

@immutable
class BackupManifest {
  const BackupManifest({
    required this.createdAt,
    required this.schemaVersion,
    required this.counts,
    required this.recordings,
    this.missingRecordings = const [],
    this.format = backupFormat,
    this.formatVersion = backupFormatVersion,
  });

  /// Throws [FormatException] for anything that isn't a valid manifest.
  factory BackupManifest.fromJson(Map<String, Object?> json) {
    final createdAt = DateTime.tryParse(_field<String>(json, 'createdAt'));
    if (createdAt == null) {
      throw const FormatException(_damaged);
    }
    final missing = json['missingRecordings'] ?? const <Object?>[];
    if (missing is! List<Object?> || missing.any((e) => e is! String)) {
      throw const FormatException(_damaged);
    }
    return BackupManifest(
      format: _field<String>(json, 'format'),
      formatVersion: _field<int>(json, 'formatVersion'),
      createdAt: createdAt,
      schemaVersion: _field<int>(json, 'schemaVersion'),
      counts: BackupCounts.fromJson(
        _field<Map<String, Object?>>(json, 'counts'),
      ),
      recordings: [
        for (final entry in _field<List<Object?>>(json, 'recordings'))
          if (entry is Map<String, Object?>)
            BackupRecordingEntry.fromJson(entry)
          else
            throw const FormatException(_damaged),
      ],
      missingRecordings: missing.cast<String>(),
    );
  }

  final String format;
  final int formatVersion;
  final DateTime createdAt;

  /// `currentSchemaVersion` of the app that made the backup.
  final int schemaVersion;
  final BackupCounts counts;
  final List<BackupRecordingEntry> recordings;

  /// Recordings the database listed but whose files were already gone.
  final List<String> missingRecordings;

  Map<String, Object?> toJson() => {
    'format': format,
    'formatVersion': formatVersion,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'schemaVersion': schemaVersion,
    'counts': counts.toJson(),
    'recordings': [for (final entry in recordings) entry.toJson()],
    'missingRecordings': missingRecordings,
  };
}

const _damaged = 'The backup manifest is damaged.';

/// Reads a required field of type [T]; anything else is a damaged manifest.
T _field<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw const FormatException(_damaged);
}
