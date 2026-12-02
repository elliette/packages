// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _buildApp({
  FixedExtentScrollController? controller,
  ValueChanged<int>? onSelectedItemChanged,
  bool looping = false,
  bool enabled = true,
  int itemCount = 10,
  ScrollFieldSize size = ScrollFieldSize.small,
  FocusNode? focusNode,
  String? semanticLabel,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: ScrollField(
          controller: controller,
          itemCount: itemCount,
          looping: looping,
          enabled: enabled,
          size: size,
          focusNode: focusNode,
          semanticLabel: semanticLabel,
          onSelectedItemChanged: onSelectedItemChanged,
          itemBuilder: (BuildContext context, int index) => Text('$index'),
        ),
      ),
    ),
  );
}

TextStyle _textStyleOf(WidgetTester tester, String text) {
  final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.text(text));
  return paragraph.text.style!;
}

void main() {
  testWidgets('Uses the minimum width of each size', (WidgetTester tester) async {
    for (final ScrollFieldSize size in ScrollFieldSize.values) {
      await tester.pumpWidget(_buildApp(size: size));
      expect(tester.getSize(find.byType(ScrollField)).width, size.minWidth);
    }
  });

  testWidgets('Selected value uses a larger, darker style', (WidgetTester tester) async {
    await tester.pumpWidget(_buildApp());
    final ThemeData theme = Theme.of(tester.element(find.byType(ScrollField)));

    final TextStyle selected = _textStyleOf(tester, '0');
    final TextStyle inactive = _textStyleOf(tester, '1');
    expect(selected.fontSize, theme.textTheme.displayLarge!.fontSize);
    expect(selected.color, theme.colorScheme.onSurface);
    expect(inactive.fontSize, theme.textTheme.displayMedium!.fontSize);
    expect(inactive.color, theme.colorScheme.onSurfaceVariant);
  });

  testWidgets('Values are laid out flat, one item extent apart', (WidgetTester tester) async {
    await tester.pumpWidget(_buildApp());
    final double selectedY = tester.getCenter(find.text('0')).dy;
    final double nextY = tester.getCenter(find.text('1')).dy;
    expect(
      selectedY,
      moreOrLessEquals(tester.getCenter(find.byType(ScrollField)).dy, epsilon: 0.1),
    );
    expect(nextY - selectedY, moreOrLessEquals(64.0, epsilon: 0.1));
  });

  testWidgets('Style changes gradually while scrolling', (WidgetTester tester) async {
    final controller = FixedExtentScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_buildApp(controller: controller));
    final ThemeData theme = Theme.of(tester.element(find.byType(ScrollField)));

    controller.jumpTo(32.0);
    await tester.pump();
    final double fontSize = _textStyleOf(tester, '1').fontSize!;
    expect(fontSize, greaterThan(theme.textTheme.displayMedium!.fontSize!));
    expect(fontSize, lessThan(theme.textTheme.displayLarge!.fontSize!));
  });

  testWidgets('Tapping an inactive value selects it', (WidgetTester tester) async {
    final selected = <int>[];
    await tester.pumpWidget(_buildApp(onSelectedItemChanged: selected.add));

    // Only the top part of the next value is visible inside the container.
    await tester.tapAt(tester.getCenter(find.byType(ScrollField)) + const Offset(0, 50));
    await tester.pumpAndSettle();
    expect(selected.last, 1);
    expect(
      _textStyleOf(tester, '1').color,
      Theme.of(tester.element(find.text('1'))).colorScheme.onSurface,
    );
  });

  testWidgets('Inactive targets stretch outside the container', (WidgetTester tester) async {
    final controller = FixedExtentScrollController(initialItem: 5);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_buildApp(controller: controller));

    // The container is 120dp high, so 28dp of each inactive value is visible.
    // The targets need to be 48dp high, so the field is 40dp taller.
    final Rect field = tester.getRect(find.byType(ScrollField));
    expect(field.height, 160.0);

    await tester.tapAt(field.topCenter + const Offset(0, 5));
    await tester.pumpAndSettle();
    expect(controller.selectedItem, 4);

    await tester.tapAt(field.bottomCenter - const Offset(0, 5));
    await tester.pumpAndSettle();
    expect(controller.selectedItem, 5);
  });

  testWidgets('Dragging changes the value', (WidgetTester tester) async {
    final controller = FixedExtentScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_buildApp(controller: controller));

    await tester.drag(find.byType(ScrollField), const Offset(0, -64.0 * 3));
    await tester.pumpAndSettle();
    expect(controller.selectedItem, 3);
  });

  testWidgets('Arrow keys move the selection', (WidgetTester tester) async {
    final controller = FixedExtentScrollController();
    addTearDown(controller.dispose);
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(_buildApp(controller: controller, focusNode: focusNode));

    focusNode.requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(controller.selectedItem, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(controller.selectedItem, 0);

    // A finite list doesn't move past its first value.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(controller.selectedItem, 0);
  });

  testWidgets('Looping fields wrap around', (WidgetTester tester) async {
    final selected = <int>[];
    final controller = FixedExtentScrollController();
    addTearDown(controller.dispose);
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      _buildApp(
        controller: controller,
        focusNode: focusNode,
        looping: true,
        onSelectedItemChanged: selected.add,
      ),
    );

    // The last value is shown above the first one.
    expect(tester.getCenter(find.text('9')).dy, lessThan(tester.getCenter(find.text('0')).dy));

    focusNode.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(selected.last, 9);
  });

  testWidgets('Disabled fields ignore input', (WidgetTester tester) async {
    final controller = FixedExtentScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_buildApp(controller: controller, enabled: false));
    final ColorScheme colorScheme = Theme.of(tester.element(find.byType(ScrollField))).colorScheme;

    await tester.tapAt(tester.getCenter(find.byType(ScrollField)) + const Offset(0, 50));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ScrollField), const Offset(0, -64.0 * 3));
    await tester.pumpAndSettle();
    expect(controller.selectedItem, 0);
    expect(_textStyleOf(tester, '0').color, colorScheme.onSurface.withValues(alpha: 0.38));
  });

  testWidgets('Exposes a single adjustable semantics node', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    final controller = FixedExtentScrollController(initialItem: 3);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_buildApp(controller: controller, semanticLabel: 'Weight'));

    expect(
      // TODO(elliette): Merge this node with the focus node of the field.
      find.semantics.byValue('3').evaluate().single,
      containsSemantics(
        label: 'Weight',
        value: '3',
        increasedValue: '4',
        decreasedValue: '2',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );

    tester.semantics.increase(find.semantics.byValue('3'));
    await tester.pumpAndSettle();
    expect(controller.selectedItem, 4);
    handle.dispose();
  });
}
