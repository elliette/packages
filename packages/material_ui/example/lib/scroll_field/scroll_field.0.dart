// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// #region body
import 'package:material_ui/material_ui.dart';

/// Flutter code sample for [ScrollField].

void main() => runApp(const ScrollFieldExampleApp());

class ScrollFieldExampleApp extends StatelessWidget {
  const ScrollFieldExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: ScrollFieldExample());
  }
}

class ScrollFieldExample extends StatefulWidget {
  const ScrollFieldExample({super.key});

  @override
  State<ScrollFieldExample> createState() => _ScrollFieldExampleState();
}

class _ScrollFieldExampleState extends State<ScrollFieldExample> {
  static const int _minWeight = 30;
  static const int _maxWeight = 250;
  static const List<String> _units = <String>['kg', 'lb'];

  final FixedExtentScrollController _weightController =
      FixedExtentScrollController(initialItem: 70 - _minWeight);
  int _weight = 70;
  int _unitIndex = 0;

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ScrollField')),
      body: Center(
        child: Column(
          mainAxisAlignment: .center,
          spacing: 16,
          children: <Widget>[
            Row(
              mainAxisAlignment: .center,
              spacing: 8,
              children: <Widget>[
                ScrollField(
                  controller: _weightController,
                  size: ScrollFieldSize.medium,
                  itemCount: _maxWeight - _minWeight + 1,
                  semanticLabel: 'Weight',
                  onSelectedItemChanged: (int index) {
                    setState(() {
                      _weight = _minWeight + index;
                    });
                  },
                  itemBuilder: (BuildContext context, int index) {
                    return Text('${_minWeight + index}');
                  },
                ),
                ScrollField(
                  looping: true,
                  itemCount: _units.length,
                  semanticLabel: 'Unit',
                  onSelectedItemChanged: (int index) {
                    setState(() {
                      _unitIndex = index;
                    });
                  },
                  itemBuilder: (BuildContext context, int index) {
                    return Text(_units[index]);
                  },
                ),
              ],
            ),
            Text('Weight: $_weight ${_units[_unitIndex]}'),
          ],
        ),
      ),
    );
  }
}

// #endregion body
