import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:trackwize/core/widgets/coming_soon.dart';

/// Add (and later edit) an expense, income or transfer.
///
/// Placeholder until the form is built (later M3 step).
class EntryFormScreen extends StatelessWidget {
  const EntryFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New entry'),
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
          // Flutter (go_router): `pop` returns to the screen below, here the
          // tab that opened the form.
          onPressed: () => context.pop(),
        ),
      ),
      body: const ComingSoon(
        icon: Icons.edit_note_rounded,
        title: 'New entry',
        message: 'The form for expenses, income and transfers comes next.',
      ),
    );
  }
}
