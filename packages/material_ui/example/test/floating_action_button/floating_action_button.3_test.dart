// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_ui_examples/floating_action_button/floating_action_button.3.dart'
    as example;

void main() {
  testWidgets(
    'Compares Material 3 and Material 3 Expressive FloatingActionButtons',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const example.FloatingActionButtonM3EExampleApp(),
      );

      Finder fab(String heroTag) {
        return find.byWidgetPredicate(
          (Widget widget) =>
              widget is FloatingActionButton && widget.heroTag == heroTag,
        );
      }

      Finder material(String heroTag) {
        return find.descendant(
          of: fab(heroTag),
          matching: find.byType(Material),
        );
      }

      // Medium is only in the Expressive column.
      expect(find.byType(FloatingActionButton), findsNWidgets(9));
      expect(fab('Medium (Material 3)'), findsNothing);
      expect(find.text('Expressive only'), findsOneWidget);

      // Material 3 floating action buttons are built with RawMaterialButton,
      // and Material 3 Expressive ones aren't.
      for (final label in <String>['Small', 'Regular', 'Large', 'Extended']) {
        expect(
          find.descendant(
            of: fab('$label (Material 3)'),
            matching: find.byType(RawMaterialButton),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: fab('$label (Expressive)'),
            matching: find.byType(RawMaterialButton),
          ),
          findsNothing,
        );
      }

      const expressiveSizes = <String, (Size, double)>{
        'Small': (Size(40.0, 40.0), 12.0),
        'Regular': (Size(56.0, 56.0), 16.0),
        'Medium': (Size(80.0, 80.0), 20.0),
        'Large': (Size(96.0, 96.0), 28.0),
      };
      for (final MapEntry<String, (Size, double)> entry
          in expressiveSizes.entries) {
        final Finder finder = material('${entry.key} (Expressive)');
        expect(tester.getSize(finder), entry.value.$1);
        expect(
          tester.widget<Material>(finder).shape,
          RoundedRectangleBorder(borderRadius: .circular(entry.value.$2)),
        );
      }
      expect(tester.getSize(material('Extended (Expressive)')).height, 56.0);
    },
  );
}
