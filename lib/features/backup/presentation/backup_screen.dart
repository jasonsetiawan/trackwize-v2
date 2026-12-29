import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/settings/app_preferences.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/core/widgets/problem_snack_bar.dart';
import 'package:trackwize/core/widgets/screen_top_bar.dart';
import 'package:trackwize/features/backup/data/backup_repository.dart';
import 'package:trackwize/features/backup/data/file_store.dart';
import 'package:trackwize/features/backup/data/safety_copy.dart';
import 'package:trackwize/features/backup/domain/backup.dart';
import 'package:trackwize/features/backup/domain/backup_status.dart';
import 'package:trackwize/features/backup/domain/csv_export.dart';
import 'package:trackwize/features/backup/presentation/backup_providers.dart';
import 'package:trackwize/features/transactions/presentation/widgets/delete_sheet.dart';

const _tooNew =
    'Can’t restore: this backup is from a newer version of Trackwize. '
    'Update the app, then try again.';
const _damaged =
    'Can’t restore: this file isn’t a Trackwize backup, or it’s damaged. '
    'Nothing was changed.';

/// Settings › Backup & export (M6): back up everything to a .json file,
/// restore one (with an undo), and export entries and transfers as CSV.
///
/// Success shows on the screen itself (the backup card, the undo card, an
/// export row's subtitle); red snack bars are only for problems (D24).
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  /// A file dialog or a restore is under way: the buttons wait.
  bool _busy = false;

  /// A backup was saved while the screen is open ("Backed up just now").
  bool _justBackedUp = false;

  /// The files exported while the screen is open: by month, null for
  /// everything.
  final Map<Month?, String> _exported = {};

  DateTime _now() => ref.read(clockProvider)();

  void _problem(String message) {
    if (mounted) showProblemSnackBar(context, message);
  }

  /// Runs [task] unless another is running, so a second tap while a dialog
  /// is opening does nothing.
  Future<void> _run(Future<void> Function() task) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await task();
    } finally {
      // Flutter: after an `await` the screen may have been closed, and a
      // closed State can't call setState. `mounted` says if it's still on
      // screen, like checking a weak pointer before using it.
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backUp() => _run(() async {
    final now = _now();
    final backup = await ref.read(backupRepositoryProvider).read(now: now);
    final String? name;
    try {
      name = await ref
          .read(fileStoreProvider)
          .save(
            suggestedName: backupFileName(now),
            // Flutter (Dart): `utf8.encode` turns text into bytes, like
            // Python's `str.encode('utf-8')`.
            bytes: utf8.encode(backup.encode()),
            mimeType: 'application/json',
          );
    } on Exception {
      _problem('Couldn’t save the backup. Try another folder.');
      return;
    }
    if (name == null) return; // Cancelled.
    await ref
        .read(lastBackupProvider.notifier)
        .set(LastBackup(at: now, fileName: name));
    if (mounted) setState(() => _justBackedUp = true);
  });

  Future<void> _restore() => _run(() async {
    final OpenedFile? file;
    try {
      file = await ref.read(fileStoreProvider).open();
    } on Exception {
      _problem('Couldn’t open that file.');
      return;
    }
    if (file == null) return;

    final repository = ref.read(backupRepositoryProvider);
    final Backup backup;
    try {
      backup = Backup.decode(
        utf8.decode(file.bytes),
        currentSchema: repository.schemaVersion,
      );
    } on BackupTooNewException {
      _problem(_tooNew);
      return;
    } on BackupException {
      _problem(_damaged);
      return;
    } on FormatException {
      // Not UTF-8 text at all (a photo, say).
      _problem(_damaged);
      return;
    }

    final here = await repository.read(now: _now());
    if (!mounted) return;
    final confirmed = await showConfirmSheet(
      context,
      title: 'Restore this backup?',
      body:
          '${file.name}, made on ${formatFullDate(backup.createdAt)} '
          'at ${formatTime(backup.createdAt)}.',
      confirmLabel: 'Replace with backup',
      icon: Icons.upload_rounded,
      destructive: true,
      details: CountsTable(
        first: 'Backup',
        second: 'This phone',
        a: backup.counts,
        b: here.counts,
      ),
      warnings: const ['Everything on this phone is replaced by the backup.'],
      note:
          'A copy of what’s here now is kept, so you can undo this from '
          'Backup & export.',
    );
    if (!confirmed) return;

    try {
      await ref.read(restorerProvider).restore(backup);
    } on BackupException {
      _problem(_damaged);
      return;
    } on Exception {
      _problem('Couldn’t restore this backup.');
      return;
    }
    _refresh();
  });

  Future<void> _undo(SafetyCopy copy) => _run(() async {
    final repository = ref.read(backupRepositoryProvider);
    final now = await repository.read(now: _now());
    final added = await repository.addedSince(copy.restoredAt);
    if (!mounted) return;
    final confirmed = await showConfirmSheet(
      context,
      title: 'Undo the restore?',
      body:
          'This puts back what was on the phone before the restore '
          '${_onDay(copy.restoredAt)} at ${formatTime(copy.restoredAt)}.',
      confirmLabel: 'Undo restore',
      icon: Icons.undo_rounded,
      destructive: true,
      details: CountsTable(
        first: 'Before',
        second: 'Now',
        a: copy.before.counts,
        b: now.counts,
      ),
      warnings: [undoLossWarning(added)],
      note: 'Back up first if you want to keep them.',
    );
    if (!confirmed) return;

    try {
      await ref.read(restorerProvider).undo();
    } on Exception {
      _problem('Couldn’t undo the restore.');
      return;
    }
    _refresh();
  });

  /// `today`, `yesterday` or `on 20 Dec`, after "the restore".
  String _onDay(DateTime at) {
    final today = _now();
    final day = formatDaysAgo(at, today: today);
    return day == 'today' || day == 'yesterday'
        ? day
        : 'on ${formatShortDate(at, today: today)}';
  }

  /// After a restore or an undo: the undo card and the export counts.
  /// Every other screen follows the database by itself (its queries are
  /// drift streams).
  void _refresh() {
    ref
      ..invalidate(safetyCopyProvider)
      ..invalidate(exportCountsProvider);
  }

  Future<void> _export(Month? month) => _run(() async {
    final now = _now();
    final data = await ref.read(backupRepositoryProvider).read(now: now);
    final String? name;
    try {
      name = await ref
          .read(fileStoreProvider)
          .save(
            suggestedName: csvFileName(month: month, today: now),
            bytes: utf8.encode(encodeCsv(csvRows(data, month: month))),
            mimeType: 'text/csv',
          );
    } on Exception {
      _problem('Couldn’t save the file. Try another folder.');
      return;
    }
    if (name != null && mounted) setState(() => _exported[month] = name!);
  });

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(clockProvider)();
    final last = ref.watch(lastBackupProvider);
    final copy = ref.watch(safetyCopyProvider).value;
    final counts = ref.watch(exportCountsProvider).value;
    final month = counts?.month;

    String exportLine(Month? m, int? n) {
      if (_exported[m] case final name?) return 'Saved as $name';
      if (n == null) return 'CSV';
      final since = counts?.since;
      final from = m == null && since != null && n > 0
          ? ' since ${formatMonthShortYear(since)}'
          : '';
      return '${entriesAndTransfers(n)}$from · CSV';
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const ScreenTopBar(title: 'Backup & export'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                children: [
                  const _SectionTitle('Backup'),
                  _BackupCard(
                    last: last,
                    justBackedUp: _justBackedUp,
                    today: today,
                    onBackUp: _busy ? null : _backUp,
                  ),
                  const SizedBox(height: 10),
                  _CardGroup(
                    children: [
                      _ActionRow(
                        key: const ValueKey('restore'),
                        icon: Icons.upload_rounded,
                        title: 'Restore from a backup',
                        subtitle: 'Replaces everything on this phone',
                        trailing: Icons.chevron_right_rounded,
                        onTap: _busy ? null : _restore,
                      ),
                    ],
                  ),
                  if (copy != null) ...[
                    const SizedBox(height: 10),
                    _UndoCard(
                      copy: copy,
                      today: today,
                      onUndo: _busy ? null : () => _undo(copy),
                    ),
                  ],
                  const SizedBox(height: 18),
                  const _SectionTitle('Export to a spreadsheet'),
                  _CardGroup(
                    children: [
                      _ActionRow(
                        key: const ValueKey('export-month'),
                        icon: Icons.calendar_month_outlined,
                        title: month == null
                            ? 'This month'
                            : formatMonthTitle(month),
                        subtitle: exportLine(month, counts?.inMonth),
                        trailing: Icons.download_rounded,
                        onTap: _busy || month == null || counts!.inMonth == 0
                            ? null
                            : () => _export(month),
                      ),
                      _ActionRow(
                        key: const ValueKey('export-all'),
                        icon: Icons.table_chart_outlined,
                        title: 'Everything',
                        subtitle: exportLine(null, counts?.all),
                        trailing: Icons.download_rounded,
                        onTap: _busy || counts == null || counts.all == 0
                            ? null
                            : () => _export(null),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const _Caption(
                    'The month follows the one shown on Transactions.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Backup card: when the last backup was made, and Back up now.
class _BackupCard extends StatelessWidget {
  const _BackupCard({
    required this.last,
    required this.justBackedUp,
    required this.today,
    required this.onBackUp,
  });

  final LastBackup? last;
  final bool justBackedUp;
  final DateTime today;
  final VoidCallback? onBackUp;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final last = this.last;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    // Flutter (Dart 3): the switch gives back a record of three strings,
    // and `final (a, b, c) = ...` unpacks it, like Python's tuple
    // unpacking. `final LastBackup b` matches only a backup that is there.
    final (label, moment, sub) = switch (last) {
      null => (
        'Last backup',
        'Not backed up yet',
        'Your data is only on this phone.',
      ),
      final LastBackup b when justBackedUp => (
        'Backed up just now',
        formatDateTime(b.at),
        b.fileName,
      ),
      final LastBackup b => (
        'Last backup',
        formatDateTime(b.at),
        '${_capitalised(formatDaysAgo(b.at, today: today))} · ${b.fileName}',
      ),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                _IconTile(
                  last == null
                      ? Icons.warning_amber_rounded
                      : Icons.verified_user_outlined,
                  warning: last == null,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Text(
                        label,
                        style: text.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        moment,
                        style: text.titleMedium?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(sub, style: muted),
                    ],
                  ),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            key: const ValueKey('back-up-now'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder(),
              textStyle: text.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            onPressed: onBackUp,
            icon: const Icon(Icons.download_rounded, size: 20),
            label: const Text('Back up now'),
          ),
          Text(
            'Every account, category, entry, transfer and budget in one '
            '.json file. Keep a copy off the phone.',
            style: muted,
          ),
        ],
      ),
    );
  }
}

String _capitalised(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// The card that appears after a restore, with Undo restore.
class _UndoCard extends StatelessWidget {
  const _UndoCard({
    required this.copy,
    required this.today,
    required this.onUndo,
  });

  final SafetyCopy copy;
  final DateTime today;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                const _IconTile(Icons.undo_rounded),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Text(
                        restoredLabel(copy.restoredAt, today: today),
                        style: text.titleMedium,
                      ),
                      Text(
                        'From the backup of '
                        '${formatFullDate(copy.restoredBackupMadeAt)}. What '
                        'was on the phone before is kept, so you can undo.',
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          FilledButton(
            key: const ValueKey('undo-restore'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
              backgroundColor: scheme.surfaceContainerHigh,
              foregroundColor: scheme.onSurface,
              textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            onPressed: onUndo,
            child: const Text('Undo restore'),
          ),
        ],
      ),
    );
  }
}

/// The table on the restore and undo sheets: each kind of row in [a]
/// (bold) against [b].
class CountsTable extends StatelessWidget {
  const CountsTable({
    required this.first,
    required this.second,
    required this.a,
    required this.b,
    super.key,
  });

  final String first;
  final String second;
  final BackupCounts a;
  final BackupCounts b;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.labelMedium?.copyWith(color: scheme.onSurfaceVariant);
    final body = text.bodyMedium;

    TableRow row(String label, int x, int y) => TableRow(
      children: [
        Text(label, style: body?.copyWith(fontWeight: FontWeight.w600)),
        Text(
          formatCount(x),
          textAlign: TextAlign.right,
          style: body?.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(
          formatCount(y),
          textAlign: TextAlign.right,
          style: body?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      // Flutter: a Table sizes each column once for all its rows, like an
      // HTML table; FlexColumnWidth shares the width out by the factors.
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(1.4),
          1: FlexColumnWidth(),
          2: FlexColumnWidth(),
        },
        children: [
          TableRow(
            children: [
              const SizedBox.shrink(),
              Text(first, textAlign: TextAlign.right, style: muted),
              Text(second, textAlign: TextAlign.right, style: muted),
            ],
          ),
          row('Accounts', a.accounts, b.accounts),
          row('Categories', a.categories, b.categories),
          row('Entries', a.entries, b.entries),
          row('Transfers', a.transfers, b.transfers),
          row('Budgets', a.budgets, b.budgets),
        ],
      ),
    );
  }
}

/// Rows in one rounded card, with dividers between them.
class _CardGroup extends StatelessWidget {
  const _CardGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 72,
                endIndent: 16,
                color: scheme.outlineVariant,
              ),
            child,
          ],
        ],
      ),
    );
  }
}

/// A tappable row: an icon tile, a title over a subtitle, and [trailing].
/// Greyed out while [onTap] is null.
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final IconData trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            spacing: 14,
            children: [
              _IconTile(icon),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(title, style: text.titleMedium),
                    Text(
                      subtitle,
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(trailing, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile(this.icon, {this.warning = false});

  final IconData icon;

  /// Red, for "Not backed up yet".
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: warning ? scheme.errorContainer : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        size: 22,
        color: warning ? scheme.onErrorContainer : scheme.onSurface,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}
