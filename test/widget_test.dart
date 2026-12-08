import 'package:coded/beacon.dart';
import 'package:coded/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Preview persists, each solve restarts its reveal, and history survives reopening',
    (tester) async {
      const channel = MethodChannel('coded/local');
      String? stored;
      final publishes = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'load':
            return stored;
          case 'save':
            stored = call.arguments as String;
            return null;
          case 'widget':
            publishes.add(call);
            return null;
          case 'consumeLogIntent':
            return false;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.text('0 of 3 animations unlocked'), findsOneWidget);
      expect(find.text('Sazabi'), findsNothing);
      expect(find.text('Eva-01'), findsNothing);
      final locked = find.text('Locked animation');
      expect(locked, findsNWidgets(3));
      final tile = tester.widget<ListTile>(
        find.ancestor(of: locked.first, matching: find.byType(ListTile)),
      );
      expect(tile.onTap, isNull);
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      for (final number in ['1', '2']) {
        await tester.ensureVisible(find.text('Log a solve'));
        await tester.tap(find.text('Log a solve'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, number);
        await tester.enterText(
          find.byType(TextFormField).last,
          'Question $number',
        );
        await tester.ensureVisible(find.text('Save solve'));
        await tester.tap(find.text('Save solve'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 420));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final hero = tester.widgetList<Beacon>(find.byType(Beacon)).first;
        expect(hero.progress, inExclusiveRange(0.0, 1.0));
        await tester.pumpAndSettle();
        expect(publishes.last.arguments['animate'], true);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(tester.widgetList<Beacon>(find.byType(Beacon)).first.progress, 1);
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 3 animations unlocked'), findsOneWidget);
      await tester.tap(find.text('Unlocked (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Eva-01'), findsOneWidget);
      expect(find.text('Locked animation'), findsNothing);
      await tester.tap(find.text('Eva-01'));
      await tester.pumpAndSettle();
      expect(tester.widgetList<Beacon>(find.byType(Beacon)).first.progress, 1);
      await tester.tap(find.text('Logbook'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1'), findsOneWidget);
      expect(find.text('Question 2'), findsOneWidget);
      expect(find.text('2 solves recorded'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
