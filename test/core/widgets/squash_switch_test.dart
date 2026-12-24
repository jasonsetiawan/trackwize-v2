import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/widgets/squash_switch.dart';

void main() {
  /// A switch that flips its own value, as a screen would.
  Future<void> pumpSwitch(
    WidgetTester tester, {
    bool initial = false,
    bool disableAnimations = false,
  }) async {
    var value = initial;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Center(
            child: StatefulBuilder(
              builder: (context, setState) => SquashSwitch(
                value: value,
                onChanged: (v) => setState(() => value = v),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The thumb's rectangle, as drawn (after the squash).
  Rect thumb(WidgetTester tester) =>
      tester.getRect(find.byType(DecoratedBox).last);

  Transform squash(WidgetTester tester) => tester.widget<Transform>(
    find.descendant(
      of: find.byType(SquashSwitch),
      matching: find.byType(Transform),
    ),
  );

  testWidgets('the thumb springs across and squashes on the way', (
    tester,
  ) async {
    await pumpSwitch(tester);
    final start = thumb(tester);
    expect(squash(tester).transform.getMaxScaleOnAxis(), 1);

    await tester.tap(find.byType(SquashSwitch));
    await tester.pump(); // The tap rebuilds with the new value.
    await tester.pump(const Duration(milliseconds: 30));
    // Moving fast: stretched wider than it is tall.
    final m = squash(tester).transform;
    expect(m.entry(0, 0), greaterThan(1));
    expect(m.entry(1, 1), lessThan(1));

    await tester.pumpAndSettle();
    final end = thumb(tester);
    expect(end.left - start.left, closeTo(SquashSwitch.travel, 0.5));
    expect(end.width, closeTo(SquashSwitch.thumbSize, 0.5));
    expect(squash(tester).transform.entry(0, 0), closeTo(1, 0.01));
  });

  testWidgets('with animations off it jumps', (tester) async {
    await pumpSwitch(tester, disableAnimations: true);
    final start = thumb(tester);
    await tester.tap(find.byType(SquashSwitch));
    await tester.pump();
    expect(thumb(tester).left - start.left, SquashSwitch.travel);
    // Nothing left to animate.
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('held down, the thumb widens', (tester) async {
    await pumpSwitch(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SquashSwitch)),
    );
    await tester.pumpAndSettle();
    expect(thumb(tester).width, closeTo(SquashSwitch.thumbSize + 7, 0.5));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(thumb(tester).width, closeTo(SquashSwitch.thumbSize, 0.5));
  });

  testWidgets('TalkBack hears a switch, on or off', (tester) async {
    await pumpSwitch(tester, initial: true);
    expect(
      tester.getSemantics(find.byType(SquashSwitch)),
      matchesSemantics(
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
  });
}
