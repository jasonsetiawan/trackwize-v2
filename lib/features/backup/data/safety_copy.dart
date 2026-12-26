import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/features/backup/data/backup_repository.dart';
import 'package:trackwize/features/backup/domain/backup.dart';

/// What was on the phone before the latest restore, so it can be undone.
class SafetyCopy {
  const SafetyCopy({
    required this.restoredAt,
    required this.restoredBackupMadeAt,
    required this.before,
  });

  /// When the restore happened.
  final DateTime restoredAt;

  /// When the backup that was restored had been made.
  final DateTime restoredBackupMadeAt;

  /// Everything the database held just before the restore.
  final Backup before;
}

/// Keeps one [SafetyCopy] as a file in the app's own storage, where other
/// apps can't reach it and which Android deletes with the app.
class SafetyCopyStore {
  /// [directory] finds the folder; tests pass a temporary one.
  SafetyCopyStore(this._directory);

  final Future<Directory> Function() _directory;

  static const _name = 'restore-undo.json';

  Future<File> _file(String name) async =>
      File('${(await _directory()).path}${Platform.pathSeparator}$name');

  /// The kept copy, or null if there is none (or it can't be read, which
  /// only a damaged file would cause: then there is nothing to undo).
  Future<SafetyCopy?> load({required int currentSchema}) async {
    final file = await _file(_name);
    if (!await file.exists()) return null;
    try {
      final json = jsonDecode(await file.readAsString());
      if (json case {
        'restoredAt': final int restoredAt,
        'restoredBackupMadeAt': final int madeAt,
        'before': final Object before,
      }) {
        return SafetyCopy(
          restoredAt: _date(restoredAt),
          restoredBackupMadeAt: _date(madeAt),
          before: Backup.fromJson(before, currentSchema: currentSchema),
        );
      }
    } on FormatException {
      // Not JSON: treated as no copy.
    } on BackupException {
      // Not a usable backup: treated as no copy.
    }
    return null;
  }

  /// Writes [copy] beside the kept one, without replacing it yet. Call
  /// [commit] once the restore has worked, or [discard] if it failed, so a
  /// failed restore leaves the earlier copy as it was.
  //
  // Flutter (Dart): `writeAsString` is async file I/O, like Python's
  // `aiofiles`; `flush: true` waits until the bytes are on disk.
  Future<void> stage(SafetyCopy copy) async {
    final json = {
      'restoredAt': _seconds(copy.restoredAt),
      'restoredBackupMadeAt': _seconds(copy.restoredBackupMadeAt),
      'before': copy.before.toJson(),
    };
    await (await _file(
      '$_name.new',
    )).writeAsString(jsonEncode(json), flush: true);
  }

  /// Makes the staged copy the kept one. A rename within one folder is
  /// atomic, so there is always exactly one whole copy.
  Future<void> commit() async =>
      (await _file('$_name.new')).rename((await _file(_name)).path);

  /// Drops the staged copy.
  Future<void> discard() => _delete('$_name.new');

  /// Drops the kept copy (after an undo).
  Future<void> clear() => _delete(_name);

  Future<void> _delete(String name) async {
    final file = await _file(name);
    if (await file.exists()) await file.delete();
  }
}

int _seconds(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

DateTime _date(int seconds) =>
    DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

final safetyCopyStoreProvider = Provider<SafetyCopyStore>(
  // Flutter: path_provider asks Android for this app's private folders.
  // The "support" folder is for files the app keeps for itself, out of the
  // owner's sight (not Downloads or Documents).
  (ref) => SafetyCopyStore(getApplicationSupportDirectory),
);

final restorerProvider = Provider<Restorer>(
  (ref) => Restorer(
    ref.watch(backupRepositoryProvider),
    ref.watch(safetyCopyStoreProvider),
    ref.watch(clockProvider),
  ),
);

/// Restores a backup over the phone's data, keeping a safety copy, and
/// undoes the latest restore.
class Restorer {
  Restorer(this._repository, this._store, this._now);

  final BackupRepository _repository;
  final SafetyCopyStore _store;
  final DateTime Function() _now;

  /// Replaces everything with [backup], after saving what's here now. If
  /// the restore fails, the database and the earlier safety copy are both
  /// left as they were, and the error is rethrown.
  Future<void> restore(Backup backup) async {
    final now = _now();
    await _store.stage(
      SafetyCopy(
        restoredAt: now,
        restoredBackupMadeAt: backup.createdAt,
        before: await _repository.read(now: now),
      ),
    );
    try {
      await _repository.replaceWith(backup);
    } catch (_) {
      await _store.discard();
      rethrow;
    }
    await _store.commit();
  }

  /// The copy an undo would bring back, or null if there is none.
  Future<SafetyCopy?> safetyCopy() =>
      _store.load(currentSchema: _repository.schemaVersion);

  /// Puts back what was there before the latest restore, then drops the
  /// copy (one undo per restore). Returns false if there was no copy.
  Future<bool> undo() async {
    final copy = await safetyCopy();
    if (copy == null) return false;
    await _repository.replaceWith(copy.before);
    await _store.clear();
    return true;
  }
}
