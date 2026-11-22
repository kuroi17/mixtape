import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mixtape/main.dart';

void main() {
  testWidgets('Phase 0 smoke app mounts cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MixtapeSmokeApp()));
    expect(find.text('Mixtape — Phase 0 Audio Smoke Test'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
  });
}
