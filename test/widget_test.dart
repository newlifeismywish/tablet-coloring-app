import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tablet_coloring_app/app.dart';
import 'package:tablet_coloring_app/features/artwork/data/artwork_providers.dart';

void main() {
  testWidgets('gallery home exposes create actions', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          artworksProvider.overrideWith((ref) async => []),
        ],
        child: const TabletColoringApp(),
      ),
    );

    expect(find.text('Tablet Coloring'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Sample'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Gallery'), findsOneWidget);
  });
}
