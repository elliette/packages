// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// #region body
import 'package:material_ui/material_ui.dart';

/// Flutter code sample comparing Material 3 and Material 3 Expressive
/// [FloatingActionButton]s.

void main() => runApp(const FloatingActionButtonM3EExampleApp());

class FloatingActionButtonM3EExampleApp extends StatelessWidget {
  const FloatingActionButtonM3EExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: FloatingActionButtonM3EExample());
  }
}

class FloatingActionButtonM3EExample extends StatelessWidget {
  const FloatingActionButtonM3EExample({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FloatingActionButton Sample')),
      body: Center(
        child: SingleChildScrollView(
          // Scale the table down if the window is too narrow to fit it.
          child: FittedBox(
            fit: .scaleDown,
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              defaultVerticalAlignment: .middle,
              children: <TableRow>[
                const TableRow(
                  children: <Widget>[
                    SizedBox.shrink(),
                    _Cell(child: Text('Material 3')),
                    _Cell(child: Text('Expressive')),
                  ],
                ),
                _fabRow(
                  'Small',
                  (String heroTag) => FloatingActionButton.small(
                    heroTag: heroTag,
                    onPressed: () {},
                    child: const Icon(Icons.add),
                  ),
                ),
                _fabRow(
                  'Regular',
                  (String heroTag) => FloatingActionButton(
                    heroTag: heroTag,
                    onPressed: () {},
                    child: const Icon(Icons.add),
                  ),
                ),
                // The medium floating action button is new in Material 3
                // Expressive, and is the recommended size for compact and medium
                // windows. It always uses the Material 3 Expressive style.
                //
                // https://m3.material.io/components/floating-action-button/guidelines
                _fabRow(
                  'Medium',
                  (String heroTag) => FloatingActionButton.medium(
                    heroTag: heroTag,
                    onPressed: () {},
                    child: const Icon(Icons.add),
                  ),
                  expressiveOnly: true,
                ),
                _fabRow(
                  'Large',
                  (String heroTag) => FloatingActionButton.large(
                    heroTag: heroTag,
                    onPressed: () {},
                    child: const Icon(Icons.add),
                  ),
                ),
                _fabRow(
                  'Extended',
                  (String heroTag) => FloatingActionButton.extended(
                    heroTag: heroTag,
                    onPressed: () {},
                    icon: const Icon(Icons.add),
                    label: const Text('Add'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TableRow _fabRow(
    String label,
    Widget Function(String heroTag) buildFab, {
    bool expressiveOnly = false,
  }) {
    return TableRow(
      children: <Widget>[
        _Cell(child: Text(label)),
        _Cell(
          child: expressiveOnly
              ? const Text('Expressive only')
              : FloatingActionButtonTheme(
                  data: const FloatingActionButtonThemeData(
                    variant: StyleVariant.material3,
                  ),
                  child: buildFab('$label (Material 3)'),
                ),
        ),
        _Cell(
          child: FloatingActionButtonTheme(
            data: const FloatingActionButtonThemeData(
              variant: StyleVariant.material3Expressive,
            ),
            child: buildFab('$label (Expressive)'),
          ),
        ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .all(8),
      child: Center(child: child),
    );
  }
}
// #endregion body
