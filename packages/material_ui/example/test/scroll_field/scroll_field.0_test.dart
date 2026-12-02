// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_ui_examples/scroll_field/scroll_field.0.dart'
    as example;

void main() {
  testWidgets('Scroll fields select a weight and a unit', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const example.ScrollFieldExampleApp());

    expect(find.byType(ScrollField), findsNWidgets(2));
    expect(find.text('Weight: 70 kg'), findsOneWidget);

    await tester.drag(
      find.byType(ScrollField).first,
      const Offset(0, -64.0 * 2),
    );
    await tester.pumpAndSettle();
    expect(find.text('Weight: 72 kg'), findsOneWidget);

    // Tap the visible part of the next unit.
    await tester.tapAt(
      tester.getCenter(find.byType(ScrollField).last) + const Offset(0, 50),
    );
    await tester.pumpAndSettle();
    expect(find.text('Weight: 72 lb'), findsOneWidget);
  });
}
