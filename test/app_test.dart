import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';

void main() {
  // A widget test builds widgets in a fake environment (no device needed) and
  // inspects the resulting tree.
  testWidgets('app starts on the home screen', (tester) async {
    // pumpWidget builds the tree and renders one frame.
    await tester.pumpWidget(const TrackwizeApp());

    expect(find.text('Trackwize'), findsOneWidget);
    expect(find.byIcon(Icons.account_balance_wallet_outlined), findsOneWidget);
  });
}
