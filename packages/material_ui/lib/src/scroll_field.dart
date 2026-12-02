// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'color_scheme.dart';
import 'motion.dart';
import 'text_theme.dart';
import 'theme.dart';

// TODO(elliette): Replace these placeholder values with scroll field tokens
// once they are available in tool/gen_defaults/data.

// The height of the visible scroll field container.
const double _kContainerHeight = 120.0;

// The height of each value in the scroll field. Matches the line height of
// TextTheme.displayLarge, the style of the selected value.
const double _kItemExtent = 64.0;

// The corner radius of the container. The spec requires at least 16dp.
const double _kContainerRadius = 28.0;

// The minimum height of the tap target for the inactive values above and
// below the selected value.
const double _kMinInactiveTargetHeight = 48.0;

// The width of the keyboard focus indicator, drawn outside the container.
const double _kFocusIndicatorWidth = 3.0;

// The opacity of the hover state layer.
const double _kHoverStateLayerOpacity = 0.08;

// The opacity of disabled content.
const double _kDisabledContentOpacity = 0.38;

// Makes the wheel look flat instead of like a cylinder.
const double _kFlatDiameterRatio = 1000.0;
const double _kFlatPerspective = 0.000001;

/// The recommended sizes of a [ScrollField], based on the number of digits
/// shown.
enum ScrollFieldSize {
  /// For values with 1 or 2 digits.
  small(100.0),

  /// For values with 3 digits.
  medium(144.0),

  /// For values with 4 digits.
  large(186.0);

  const ScrollFieldSize(this.minWidth);

  /// The minimum width of a scroll field of this size.
  final double minWidth;
}

/// A Material Design scroll field.
///
/// Scroll fields are a Material 3 Expressive component for selecting a value
/// from a list, such as a number or a unit of measurement. To change the value,
/// swipe the field, tap the inactive value above or below the selected value,
/// or use the up and down arrow keys while the field has focus.
///
/// The selected value is snapped to the vertical center of the field, and is
/// shown with a larger, darker text style than the inactive values.
///
/// The list of values is finite by default. Set [looping] to true to make it
/// loop infinitely.
///
/// Several scroll fields can be placed side by side to select multiple
/// values. If each field tracks a different value, label each field.
///
/// <callout-box>
///
/// This example shows a [ScrollField] for selecting a weight, next to a
/// looping [ScrollField] for selecting its unit.
///
// TODO(framework): Replace the following block with a @dartpad directive
// when it's supported. https://github.com/dart-lang/dartdoc/issues/4123
/// {@macro material_ui.dartpad_guide}
///
/// {@example /example/lib/scroll_field/scroll_field.0.dart#body}
///
/// </callout-box>
///
/// See also:
///
///  * [ListWheelScrollView], the widget this scroll field is built on.
///  * <https://m3.material.io/components/scroll-fields/overview>
class ScrollField extends StatefulWidget {
  /// Creates a Material Design scroll field.
  ///
  /// The [itemCount] must not be negative.
  const ScrollField({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.onSelectedItemChanged,
    this.changeReportingBehavior = ChangeReportingBehavior.onScrollUpdate,
    this.looping = false,
    this.size = ScrollFieldSize.small,
    this.enabled = true,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(itemCount >= 0);

  /// The number of values in the scroll field.
  final int itemCount;

  /// Builds the value at the given index.
  ///
  /// The index is always between 0 and [itemCount] - 1, even when [looping]
  /// is true.
  ///
  /// The built widget is shown with a [DefaultTextStyle] that changes from the
  /// inactive style to the selected style as the value scrolls to the center.
  /// Typically this returns a [Text] widget.
  final IndexedWidgetBuilder itemBuilder;

  /// A [FixedExtentScrollController] to read and control the selected value,
  /// and to set the initially selected value.
  ///
  /// If null, an internal controller is created.
  final FixedExtentScrollController? controller;

  /// Called when the selected value changes.
  ///
  /// The index is always between 0 and [itemCount] - 1, even when [looping]
  /// is true.
  final ValueChanged<int>? onSelectedItemChanged;

  /// When [onSelectedItemChanged] is called.
  ///
  /// Defaults to [ChangeReportingBehavior.onScrollUpdate].
  final ChangeReportingBehavior changeReportingBehavior;

  /// Whether the list of values loops infinitely.
  ///
  /// Defaults to false.
  final bool looping;

  /// The size of the scroll field, which sets its minimum width.
  ///
  /// Defaults to [ScrollFieldSize.small].
  final ScrollFieldSize size;

  /// Whether the scroll field responds to user input.
  ///
  /// Defaults to true.
  final bool enabled;

  /// A label that describes what the scroll field selects, for accessibility
  /// services. For example, "Weight in kilograms".
  final String? semanticLabel;

  /// {@macro flutter.widgets.Focus.focusNode}
  final FocusNode? focusNode;

  /// {@macro flutter.widgets.Focus.autofocus}
  final bool autofocus;

  @override
  State<ScrollField> createState() => _ScrollFieldState();
}

class _ScrollFieldState extends State<ScrollField> {
  FixedExtentScrollController? _internalController;
  bool _hovering = false;
  bool _focused = false;

  FixedExtentScrollController get _effectiveController =>
      widget.controller ?? (_internalController ??= FixedExtentScrollController());

  late final Map<Type, Action<Intent>> _actions = <Type, Action<Intent>>{
    _ScrollFieldMoveIntent: CallbackAction<_ScrollFieldMoveIntent>(
      onInvoke: (_ScrollFieldMoveIntent intent) => _moveBy(intent.delta),
    ),
  };

  static const Map<ShortcutActivator, Intent> _shortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.arrowUp): _ScrollFieldMoveIntent(-1),
    SingleActivator(LogicalKeyboardKey.arrowDown): _ScrollFieldMoveIntent(1),
  };

  @override
  void didUpdateWidget(ScrollField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && oldWidget.controller == null) {
      _internalController?.dispose();
      _internalController = null;
    }
  }

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  void _moveBy(int delta) {
    final FixedExtentScrollController controller = _effectiveController;
    if (!controller.hasClients) {
      return;
    }
    final int target = controller.selectedItem + delta;
    if (!widget.looping && (target < 0 || target >= widget.itemCount)) {
      return;
    }
    _handleChildTap(target);
  }

  // TODO(elliette): Use the raw widget helpers once they are available in
  // ListWheelScrollView. Copied from _CupertinoPickerState._handleChildTap in
  // cupertino_ui, with Material motion instead of Cupertino motion, and
  // without haptic feedback.
  Future<void> _handleChildTap(int index) async {
    await _effectiveController.animateToItem(
      index,
      duration: Durations.medium2,
      curve: Easing.standard,
    );
  }

  // How close the value at [index] is to being selected, from 0.0 (one or more
  // items away from the center) to 1.0 (centered).
  double _selectedFraction(int index) {
    final FixedExtentScrollController controller = _effectiveController;
    final double position = controller.hasClients && controller.position.hasPixels
        ? controller.offset / _kItemExtent
        : controller.initialItem.toDouble();
    return (1.0 - (position - index).abs()).clamp(0.0, 1.0);
  }

  Widget _buildItem(BuildContext context, int index, Widget child) {
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final ColorScheme colorScheme = theme.colorScheme;
    final Color selectedColor = widget.enabled
        ? colorScheme.onSurface
        : colorScheme.onSurface.withValues(alpha: _kDisabledContentOpacity);
    final Color inactiveColor = widget.enabled
        ? colorScheme.onSurfaceVariant
        : colorScheme.onSurface.withValues(alpha: _kDisabledContentOpacity);
    final TextStyle selectedStyle = (textTheme.displayLargeEmphasized ?? textTheme.displayLarge!)
        .copyWith(color: selectedColor);
    final TextStyle inactiveStyle = textTheme.displayMedium!.copyWith(color: inactiveColor);

    return ListenableBuilder(
      listenable: _effectiveController,
      builder: (BuildContext context, Widget? child) {
        return DefaultTextStyle(
          style: TextStyle.lerp(inactiveStyle, selectedStyle, _selectedFraction(index))!,
          textAlign: TextAlign.center,
          maxLines: 1,
          softWrap: false,
          child: child!,
        );
      },
      child: Center(child: child),
    );
  }

  Widget _buildInactiveTarget(int delta) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: widget.enabled ? () => _moveBy(delta) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // The inactive values above and below the selected value are cropped by
    // the container. When the visible part is shorter than the minimum target
    // height, the targets stretch outside the container.
    const double visibleInactiveHeight = (_kContainerHeight - _kItemExtent) / 2;
    const double targetOverflow = visibleInactiveHeight < _kMinInactiveTargetHeight
        ? _kMinInactiveTargetHeight - visibleInactiveHeight
        : 0.0;

    const borderRadius = BorderRadius.all(Radius.circular(_kContainerRadius));

    final Widget wheel = _ScrollFieldSemantics(
      scrollController: _effectiveController,
      label: widget.semanticLabel,
      child: ListWheelScrollView.useDelegate(
        controller: _effectiveController,
        physics: widget.enabled
            ? const FixedExtentScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        diameterRatio: _kFlatDiameterRatio,
        perspective: _kFlatPerspective,
        itemExtent: _kItemExtent,
        onSelectedItemChanged: widget.onSelectedItemChanged,
        changeReportingBehavior: widget.changeReportingBehavior,
        dragStartBehavior: DragStartBehavior.down,
        childDelegate: _ListWheelChildDelegateWrapper(
          _ScrollFieldChildDelegate(
            itemCount: widget.itemCount,
            looping: widget.looping,
            itemBuilder: widget.itemBuilder,
            itemDecorator: _buildItem,
          ),
          onTappedChild: widget.enabled ? _handleChildTap : null,
        ),
      ),
    );

    final Widget container = DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: borderRadius,
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(
          color: _hovering && widget.enabled
              ? colorScheme.onSurface.withValues(alpha: _kHoverStateLayerOpacity)
              : null,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: _focused && widget.enabled
                ? BorderSide(
                    color: colorScheme.secondary,
                    width: _kFocusIndicatorWidth,
                    strokeAlign: BorderSide.strokeAlignOutside,
                  )
                : BorderSide.none,
          ),
        ),
        child: ClipRRect(borderRadius: borderRadius, child: wheel),
      ),
    );

    return FocusableActionDetector(
      enabled: widget.enabled,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      shortcuts: _shortcuts,
      actions: _actions,
      onShowHoverHighlight: (bool value) => setState(() => _hovering = value),
      onShowFocusHighlight: (bool value) => setState(() => _focused = value),
      // TODO(elliette): Hug the width of the values instead of using the
      // minimum width of the size.
      child: SizedBox(
        width: widget.size.minWidth,
        height: _kContainerHeight + 2 * targetOverflow,
        child: Column(
          children: <Widget>[
            SizedBox(height: targetOverflow, child: _buildInactiveTarget(-1)),
            Expanded(child: container),
            SizedBox(height: targetOverflow, child: _buildInactiveTarget(1)),
          ],
        ),
      ),
    );
  }
}

class _ScrollFieldMoveIntent extends Intent {
  const _ScrollFieldMoveIntent(this.delta);

  final int delta;
}

// Builds the values of a scroll field lazily, for a finite or looping list.
class _ScrollFieldChildDelegate extends ListWheelChildDelegate {
  _ScrollFieldChildDelegate({
    required this.itemCount,
    required this.looping,
    required this.itemBuilder,
    required this.itemDecorator,
  });

  final int itemCount;
  final bool looping;
  final IndexedWidgetBuilder itemBuilder;
  final Widget Function(BuildContext context, int index, Widget child) itemDecorator;

  @override
  int? get estimatedChildCount => looping ? null : itemCount;

  @override
  int trueIndexOf(int index) => looping ? index % itemCount : index;

  @override
  Widget? build(BuildContext context, int index) {
    if (itemCount == 0 || (!looping && (index < 0 || index >= itemCount))) {
      return null;
    }
    return IndexedSemantics(
      index: index,
      child: itemDecorator(context, index, itemBuilder(context, trueIndexOf(index))),
    );
  }

  // The item decorator captures the theme and the enabled state, so the
  // children are rebuilt whenever the scroll field is rebuilt.
  @override
  bool shouldRebuild(covariant _ScrollFieldChildDelegate oldDelegate) => true;
}

// TODO(elliette): Use the raw widget helpers once they are available in
// ListWheelScrollView. Copied from _CupertinoPickerSemantics in cupertino_ui,
// with an added label.
//
// Turns the scroll semantics of the ListView into a single adjustable semantics
// node. This is done by removing all of the child semantics of the scroll
// wheel and using the scroll indexes to look up the current, previous, and
// next semantic label. This label is then turned into the value of a new
// adjustable semantic node, with adjustment callbacks wired to move the
// scroll controller.
class _ScrollFieldSemantics extends SingleChildRenderObjectWidget {
  const _ScrollFieldSemantics({super.child, required this.scrollController, this.label});

  final FixedExtentScrollController scrollController;
  final String? label;

  @override
  RenderObject createRenderObject(BuildContext context) {
    assert(debugCheckHasDirectionality(context));
    return _RenderScrollFieldSemantics(scrollController, Directionality.of(context), label);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderScrollFieldSemantics renderObject,
  ) {
    assert(debugCheckHasDirectionality(context));
    renderObject
      ..textDirection = Directionality.of(context)
      ..controller = scrollController
      ..label = label;
  }
}

// TODO(elliette): Use the raw widget helpers once they are available in
// ListWheelScrollView. Copied from _RenderCupertinoPickerSemantics in
// cupertino_ui, with an added label.
class _RenderScrollFieldSemantics extends RenderProxyBox {
  _RenderScrollFieldSemantics(
    FixedExtentScrollController controller,
    this._textDirection,
    this._label,
  ) {
    _updateController(null, controller);
  }

  FixedExtentScrollController get controller => _controller;
  late FixedExtentScrollController _controller;
  set controller(FixedExtentScrollController value) => _updateController(_controller, value);

  // This method exists to allow controller to be non-null. It is only called with a null oldValue from constructor.
  void _updateController(FixedExtentScrollController? oldValue, FixedExtentScrollController value) {
    if (value == oldValue) {
      return;
    }
    if (oldValue != null) {
      oldValue.removeListener(_handleScrollUpdate);
    } else {
      _currentIndex = value.initialItem;
    }
    value.addListener(_handleScrollUpdate);
    _controller = value;
  }

  TextDirection get textDirection => _textDirection;
  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (textDirection == value) {
      return;
    }
    _textDirection = value;
    markNeedsSemanticsUpdate();
  }

  String? get label => _label;
  String? _label;
  set label(String? value) {
    if (label == value) {
      return;
    }
    _label = value;
    markNeedsSemanticsUpdate();
  }

  int _currentIndex = 0;

  void _handleIncrease() {
    controller.jumpToItem(_currentIndex + 1);
  }

  void _handleDecrease() {
    controller.jumpToItem(_currentIndex - 1);
  }

  void _handleScrollUpdate() {
    if (controller.selectedItem == _currentIndex) {
      return;
    }
    _currentIndex = controller.selectedItem;
    markNeedsSemanticsUpdate();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config.isSemanticBoundary = true;
    config.textDirection = textDirection;
    if (label != null) {
      config.label = label!;
    }
  }

  @override
  void assembleSemanticsNode(
    SemanticsNode node,
    SemanticsConfiguration config,
    Iterable<SemanticsNode> children,
  ) {
    if (children.isEmpty) {
      return super.assembleSemanticsNode(node, config, children);
    }
    final SemanticsNode scrollable = children.first;
    final indexedChildren = <int, SemanticsNode>{};
    scrollable.visitChildren((SemanticsNode child) {
      assert(child.indexInParent != null);
      indexedChildren[child.indexInParent!] = child;
      return true;
    });
    if (indexedChildren[_currentIndex] == null) {
      return node.updateWith(config: config);
    }
    final String currentLabel = indexedChildren[_currentIndex]!.label;
    // If the current item has an empty label (e.g., wrapped with ExcludeSemantics),
    // don't set any semantics configuration to avoid assertion errors.
    // The semantics system requires that if "value" is empty, "increasedValue"
    // and "decreasedValue" must also be empty, and no increase/decrease actions
    // should be set.
    if (currentLabel.isEmpty) {
      return node.updateWith(config: config);
    }
    config.value = currentLabel;
    final SemanticsNode? previousChild = indexedChildren[_currentIndex - 1];
    final SemanticsNode? nextChild = indexedChildren[_currentIndex + 1];
    // Only set increase/decrease actions if the adjacent item has a non-empty label.
    // Items wrapped with ExcludeSemantics will have empty labels and should not
    // be navigable via accessibility actions.
    if (nextChild != null && nextChild.label.isNotEmpty) {
      config.increasedValue = nextChild.label;
      config.onIncrease = _handleIncrease;
    }
    if (previousChild != null && previousChild.label.isNotEmpty) {
      config.decreasedValue = previousChild.label;
      config.onDecrease = _handleDecrease;
    }
    node.updateWith(config: config);
  }

  @override
  void dispose() {
    super.dispose();
    controller.removeListener(_handleScrollUpdate);
  }
}

// TODO(elliette): Use the raw widget helpers once they are available in
// ListWheelScrollView. Copied from
// _CupertinoPickerListWheelChildDelegateWrapper in cupertino_ui, with a
// nullable onTappedChild to support disabled scroll fields.
class _ListWheelChildDelegateWrapper implements ListWheelChildDelegate {
  _ListWheelChildDelegateWrapper(this._wrapped, {required this.onTappedChild});
  final ListWheelChildDelegate _wrapped;
  final void Function(int index)? onTappedChild;

  @override
  Widget? build(BuildContext context, int index) {
    final Widget? child = _wrapped.build(context, index);
    if (child == null || onTappedChild == null) {
      return child;
    }
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onTap: () => onTappedChild!(index),
      child: child,
    );
  }

  @override
  int? get estimatedChildCount => _wrapped.estimatedChildCount;

  @override
  bool shouldRebuild(covariant _ListWheelChildDelegateWrapper oldDelegate) =>
      _wrapped.shouldRebuild(oldDelegate._wrapped);

  @override
  int trueIndexOf(int index) => _wrapped.trueIndexOf(index);
}
