import 'package:collection/collection.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:outline_editor/src/components/collapse_expand_button.dart';
import 'package:outline_editor/src/components/outline_component_base.dart';
import 'package:outline_editor/src/outline_document/outline_document.dart';
import 'package:outline_editor/src/outline_editor/attributions.dart';
import 'package:super_editor/super_editor.dart';
import 'package:super_text_layout/super_text_layout.dart';

class TitleNode extends TextNode {
  TitleNode({
    required super.id,
    required super.text,
    Map<String, dynamic>? metadata,
  }) : super(metadata: {
          ...metadata ?? {},
          "blockType": titleAttribution,
        }) {
    // if (getMetadataValue("blockType") == null) {
    //   putMetadataValue("blockType", titleAttribution);
    // }
  }

  @override
  TextNode copy() {
    return TitleNode(
        id: id, text: text.copyText(0), metadata: Map.from(metadata));
  }

  @override
  TextNode copyTextNodeWith({
    String? id,
    AttributedText? text,
    Map<String, dynamic>? metadata,
  }) {
    return TitleNode(
      id: id ?? this.id,
      text: text ?? this.text,
      metadata: metadata ?? this.metadata,
    );
  }

  // @override
  // bool operator ==(Object other) {
  //   return identical(this, other) || super == other && other is TitleNode;
  //   // bisher noch kein Unterschied zu TextNode
  //   // && other is TitleNode && runtimeType == other.runtimeType && ......;
  // }
  //
  // // stub, noch überlüssig
  // @override
  // int get hashCode => super.hashCode;
}

typedef TrailingWidgetsBuilder = Widget? Function(
    BuildContext context, Editor editor, String nodeId, double lineHeight);

/// Builds a widget that is placed directly after the last character of the
/// title text, eg. small controls. [isHovered] tells whether the mouse is
/// over the title, so controls can be shown on hover only.
typedef TitleEndWidgetBuilder = Widget? Function(BuildContext context,
    Editor editor, String nodeId, double lineHeight, bool isHovered);

/// Wraps the widget that shows a title's text, eg. to paint behind it. The
/// text has to stay at the origin of the returned widget. [textLayout] may
/// only be called after layout and is `null` as long as there is none.
typedef TitleTextWrapper = Widget Function(
    BuildContext context,
    Editor editor,
    OutlineTitleComponentViewModel viewModel,
    ProseTextLayout? Function() textLayout,
    Widget textComponent);

class OutlineTitleComponentViewModel extends OutlineComponentViewModel
    with TextComponentViewModel {
  OutlineTitleComponentViewModel({
    required super.nodeId,
    required super.createdAt,
    required this.outlineIndentLevel,
    required this.indexInChildren,
    this.isCollapsed = false,
    this.isVisible = true,
    this.hasChildren = false,
    this.highlightWhenEmpty = false,
    this.selection,
    this.inlineWidgetBuilders = const [],
    this.trailingWidgetsBuilder,
    this.titleEndWidgetBuilder,
    required this.selectionColor,
    required this.text,
    required this.textAlignment,
    required this.textDirection,
    required this.textStyleBuilder,
    this.maxLines,
    this.overflow = TextOverflow.clip,
  });

  @override
  int outlineIndentLevel;
  @override
  int indexInChildren;
  @override
  bool isVisible;
  @override
  bool hasChildren;
  @override
  bool isCollapsed;
  @override
  InlineWidgetBuilderChain inlineWidgetBuilders;
  TrailingWidgetsBuilder? trailingWidgetsBuilder;
  TitleEndWidgetBuilder? titleEndWidgetBuilder;

  @override
  bool highlightWhenEmpty;
  @override
  TextSelection? selection;
  @override
  Color selectionColor;
  @override
  AttributedText text;
  @override
  TextAlign textAlignment;
  @override
  TextDirection textDirection;
  @override
  AttributionStyleBuilder textStyleBuilder;
  @override
  int? maxLines;
  @override
  TextOverflow overflow;

  @override
  SingleColumnLayoutComponentViewModel copy() {
    return OutlineTitleComponentViewModel(
      nodeId: nodeId,
      createdAt: DateTime.now(),
      outlineIndentLevel: outlineIndentLevel,
      indexInChildren: indexInChildren,
      inlineWidgetBuilders: inlineWidgetBuilders,
      trailingWidgetsBuilder: trailingWidgetsBuilder,
      titleEndWidgetBuilder: titleEndWidgetBuilder,
      isVisible: isVisible,
      hasChildren: hasChildren,
      isCollapsed: isCollapsed,
      selection: selection,
      selectionColor: selectionColor,
      text: text,
      textAlignment: textAlignment,
      textDirection: textDirection,
      textStyleBuilder: textStyleBuilder,
      highlightWhenEmpty: highlightWhenEmpty,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is OutlineTitleComponentViewModel &&
          runtimeType == other.runtimeType &&
          nodeId == other.nodeId &&
          outlineIndentLevel == other.outlineIndentLevel &&
          indexInChildren == other.indexInChildren &&
          inlineWidgetBuilders.equals(other.inlineWidgetBuilders) &&
          trailingWidgetsBuilder == other.trailingWidgetsBuilder &&
          titleEndWidgetBuilder == other.titleEndWidgetBuilder &&
          isVisible == other.isVisible &&
          hasChildren == other.hasChildren &&
          isCollapsed == other.isCollapsed &&
          selection == other.selection &&
          selectionColor == other.selectionColor &&
          text == other.text &&
          textAlignment == other.textAlignment &&
          textDirection == other.textDirection &&
          textStyleBuilder == other.textStyleBuilder &&
          highlightWhenEmpty == other.highlightWhenEmpty &&
          maxLines == other.maxLines &&
          overflow == other.overflow;

  @override
  int get hashCode =>
      super.hashCode ^
      nodeId.hashCode ^
      outlineIndentLevel.hashCode ^
      indexInChildren.hashCode ^
      inlineWidgetBuilders.hashCode ^
      trailingWidgetsBuilder.hashCode ^
      titleEndWidgetBuilder.hashCode ^
      isVisible.hashCode ^
      hasChildren.hashCode ^
      isCollapsed.hashCode ^
      selection.hashCode ^
      selectionColor.hashCode ^
      text.hashCode ^
      textAlignment.hashCode ^
      textDirection.hashCode ^
      textStyleBuilder.hashCode ^
      highlightWhenEmpty.hashCode ^
      maxLines.hashCode ^
      overflow.hashCode;
}

class OutlineTitleComponentBuilder implements ComponentBuilder {
  const OutlineTitleComponentBuilder({
    required this.editor,
    this.leadingControlsBuilder,
    this.topControlsBuilder,
    this.inlineWidgetBuilders,
    this.trailingWidgetsBuilder,
    this.titleEndWidgetBuilder,
    this.textWrapper,
  });

  final Editor editor;
  final SideControlsBuilder? leadingControlsBuilder;
  final TopControlsBuilder? topControlsBuilder;
  final InlineWidgetBuilderChain? inlineWidgetBuilders;
  final TrailingWidgetsBuilder? trailingWidgetsBuilder;
  final TitleEndWidgetBuilder? titleEndWidgetBuilder;
  final TitleTextWrapper? textWrapper;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(
      Document document, DocumentNode node) {
    if (node is! TitleNode) {
      return null;
    }
    assert(
        document is OutlineDocument,
        'createViewModel needs a '
        'StructuredDocument, but ${document.runtimeType} was given');

    final outlineDoc = document as OutlineDocument;
    final textDirection = getParagraphDirection(node.text.toPlainText());

    return OutlineTitleComponentViewModel(
      nodeId: node.id,
      createdAt: DateTime.now(),
      outlineIndentLevel: outlineDoc.getTreenodeDepth(node.id),
      inlineWidgetBuilders: inlineWidgetBuilders ?? [],
      trailingWidgetsBuilder: trailingWidgetsBuilder,
      titleEndWidgetBuilder: titleEndWidgetBuilder,
      indexInChildren: outlineDoc.getIndexInChildren(node.id),
      hasChildren: outlineDoc
          .getTreenodeForDocumentNodeId(node.id)
          .treenode
          .children
          .isNotEmpty,
      isCollapsed: outlineDoc.isCollapsed(node.id),
      isVisible: outlineDoc.isVisible(node.id),
      selectionColor: const Color(0x00000000),
      text: node.text,
      textAlignment: TextAlign.left,
      textDirection: textDirection,
      textStyleBuilder: noStyleBuilder,
    );
  }

  @override
  Widget? createComponent(SingleColumnDocumentComponentContext componentContext,
      SingleColumnLayoutComponentViewModel componentViewModel) {
    if (componentViewModel is! OutlineTitleComponentViewModel) {
      return null;
    }
    final globalKey = GlobalKey<OutlineTitleComponentState>();
    return OutlineTitleComponent(
      key: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      globalKey: globalKey,
      leadingControlsBuilder: leadingControlsBuilder ??
          (context, editor, nodeId, indexInChildren) {
            if (indexInChildren == 0) {
              return CollapseExpandButton(
                editor: editor,
                docNodeId: nodeId,
              );
            }
            return null;
          },
      topControlsBuilder: topControlsBuilder,
      trailingWidgetsBuilder: trailingWidgetsBuilder,
      textWrapper: textWrapper,
    );
  }
}

class OutlineTitleComponent extends OutlineComponent {
  const OutlineTitleComponent({
    super.key,
    required this.viewModel,
    required super.editor,
    required super.globalKey,
    this.trailingWidgetsBuilder,
    this.textWrapper,
    super.leadingControlsBuilder,
    super.topControlsBuilder,
    super.indentPerLevel,
    super.minimumIndent,
  }) : super(
          outlineComponentViewModel: viewModel,
        );

  final OutlineTitleComponentViewModel viewModel;
  final TrailingWidgetsBuilder? trailingWidgetsBuilder;
  final TitleTextWrapper? textWrapper;

  @override
  State createState() => OutlineTitleComponentState();
}

class OutlineTitleComponentState
    extends OutlineComponentState<OutlineTitleComponent>
    with
        ProxyDocumentComponent<OutlineTitleComponent>,
        ProxyTextComposable,
        ProseTextBlock {
  final _textKey =
      GlobalKey(debugLabel: '_OutlineTitleComponentState._textKey');

  @override
  GlobalKey<State<StatefulWidget>> get childDocumentComponentKey => _textKey;

  @override
  ProseTextLayout get textLayout =>
      // FIXME: this is @visibleForTesting only --> how to legally retrieve textLayout?
      // ignore: invalid_use_of_visible_for_testing_member, super_editor bietet (noch) keinen öffentlichen Zugriff auf das TextLayout
      (_textKey.currentState as TextComponentState).textLayout;

  @override
  TextComposable get childTextComposable =>
      childDocumentComponentKey.currentState as TextComposable;

  @override
  Widget buildWrappedComponent(BuildContext context) {
    final plainTextComponent = TextComponent(
      key: _textKey,
      text: widget.viewModel.text,
      textStyleBuilder: widget.viewModel.textStyleBuilder,
      inlineWidgetBuilders: widget.viewModel.inlineWidgetBuilders,
      textAlign: widget.viewModel.textAlignment,
      metadata: {
        'blockType': NamedAttribution('title'),
      },
      textSelection: widget.viewModel.selection,
      selectionColor: widget.viewModel.selectionColor,
      highlightWhenEmpty: widget.viewModel.highlightWhenEmpty,
      underlines: widget.viewModel.createUnderlines(),
      textDirection: widget.viewModel.textDirection,
      maxLines: widget.viewModel.maxLines,
      overflow: widget.viewModel.overflow,
      showDebugPaint: false,
    );
    final textComponent = widget.textWrapper?.call(
          context,
          widget.editor,
          widget.viewModel,
          () => _textKey.currentState == null ? null : textLayout,
          plainTextComponent,
        ) ??
        plainTextComponent;
    final endBuilder = widget.viewModel.titleEndWidgetBuilder;
    final Widget textWithEnd = endBuilder == null
        ? textComponent
        : _TextWithEndWidget(
            textKey: _textKey,
            textComponent: textComponent,
            endBuilder: endBuilder,
            textLength: widget.viewModel.text.length,
            isHovered: _isHovered,
            editor: widget.editor,
            nodeId: widget.viewModel.nodeId,
          );
    final trailingBuilder = widget.viewModel.trailingWidgetsBuilder;
    final Widget result = trailingBuilder == null
        ? textWithEnd
        : LayoutBuilder(builder: (context, constraints) {
            return _TextWithTrailing(
              textKey: _textKey,
              textComponent: textWithEnd,
              trailingBuilder: trailingBuilder,
              maxTrailingWidth: constraints.maxWidth * 0.5,
              editor: widget.editor,
              nodeId: widget.viewModel.nodeId,
            );
          });
    if (endBuilder == null) {
      return result;
    }
    // Translucent: the region registers the mouse for hovering, but counts as
    // hit only where a child is hit (eg. a button of the end widget). Plain
    // title text is no hit, so the click reaches SuperEditor's gesture layer,
    // which lies behind the document. (opaque: false would never count as
    // hit, so taps on the buttons would go to SuperEditor as well.)
    return MouseRegion(
      hitTestBehavior: HitTestBehavior.translucent,
      onEnter: (event) => _updateHover(event, true),
      onExit: (event) => _updateHover(event, false),
      child: result,
    );
  }

  /// Mouse devices currently over the title. Only mice count: a touch or
  /// pen pointer "leaves" when lifted, which must not hide the end widget in
  /// the middle of a tap on it.
  final Set<int> _hoveringDevices = {};
  bool get _isHovered => _hoveringDevices.isNotEmpty;

  void _updateHover(PointerEvent event, bool entered) {
    if (event.kind != PointerDeviceKind.mouse) return;
    final wasHovered = _isHovered;
    if (entered) {
      _hoveringDevices.add(event.device);
    } else {
      _hoveringDevices.remove(event.device);
    }
    if (wasHovered != _isHovered) setState(() {});
  }
}

/// Places the widget of a [TitleEndWidgetBuilder] directly after the last
/// character of the title text. The position is measured after layout.
class _TextWithEndWidget extends StatefulWidget {
  const _TextWithEndWidget({
    required this.textKey,
    required this.textComponent,
    required this.endBuilder,
    required this.textLength,
    required this.isHovered,
    required this.editor,
    required this.nodeId,
  });

  final GlobalKey textKey;
  final Widget textComponent;
  final TitleEndWidgetBuilder endBuilder;
  final int textLength;
  final bool isHovered;
  final Editor editor;
  final String nodeId;

  @override
  State<_TextWithEndWidget> createState() => _TextWithEndWidgetState();
}

class _TextWithEndWidgetState extends State<_TextWithEndWidget> {
  static const _gap = 4.0;
  final _endKey = GlobalKey(debugLabel: '_TextWithEndWidget._endKey');
  Offset? _textEnd;
  double? _lineHeight;
  double _endWidth = 0;
  double _width = 0;

  void _measure() {
    if (!mounted) return;
    final state = widget.textKey.currentState;
    if (state is! TextComponentState) return;
    final end = TextPosition(offset: widget.textLength);
    // ignore: invalid_use_of_visible_for_testing_member, super_editor bietet (noch) keinen öffentlichen Zugriff auf das TextLayout
    final layout = state.textLayout;
    final offset = layout.getOffsetForCaret(end);
    final lineHeight = layout.getLineHeightAtPosition(end);
    final endBox = _endKey.currentContext?.findRenderObject() as RenderBox?;
    final endWidth = endBox?.hasSize == true ? endBox!.size.width : 0.0;
    final ownBox = context.findRenderObject() as RenderBox?;
    final width = ownBox?.hasSize == true ? ownBox!.size.width : 0.0;
    if (offset != _textEnd ||
        lineHeight != _lineHeight ||
        endWidth != _endWidth ||
        width != _width) {
      setState(() {
        _textEnd = offset;
        _lineHeight = lineHeight;
        _endWidth = endWidth;
        _width = width;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // LayoutBuilder: measure again whenever the available width changes.
    return LayoutBuilder(builder: (context, _) => _build(context));
  }

  Widget _build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final textEnd = _textEnd;
    final lineHeight = _lineHeight;
    final endWidget = textEnd == null || lineHeight == null
        ? null
        : widget.endBuilder(context, widget.editor, widget.nodeId, lineHeight,
            widget.isHovered);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.textComponent,
        if (endWidget != null)
          Positioned(
            left: (textEnd!.dx + _gap)
                .clamp(0.0, (_width - _endWidth).clamp(0.0, double.infinity)),
            top: textEnd.dy,
            height: lineHeight,
            child: KeyedSubtree(key: _endKey, child: endWidget),
          ),
      ],
    );
  }
}

class _TextWithTrailing extends StatefulWidget {
  const _TextWithTrailing({
    required this.textKey,
    required this.textComponent,
    required this.trailingBuilder,
    required this.maxTrailingWidth,
    required this.editor,
    required this.nodeId,
  });

  final GlobalKey textKey;
  final Widget textComponent;
  final TrailingWidgetsBuilder trailingBuilder;
  final double maxTrailingWidth;
  final Editor editor;
  final String nodeId;

  @override
  State<_TextWithTrailing> createState() => _TextWithTrailingState();
}

class _TextWithTrailingState extends State<_TextWithTrailing> {
  double? lineHeight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = widget.textKey.currentState;
      if (state is TextComponentState) {
        final height =
            // ignore: invalid_use_of_visible_for_testing_member, super_editor bietet (noch) keinen öffentlichen Zugriff auf das TextLayout
            state.textLayout.getLineHeightAtPosition(TextPosition(offset: 0));
        if (mounted) {
          setState(() {
            lineHeight = height;
          });
        }
      } else {
        debugPrint('TextComponentState not yet ready');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: widget.textComponent),
        const SizedBox(width: 8),
        SizedBox(
          // ConstrainedBox(
          // constraints: BoxConstraints(
          //   maxWidth: widget.maxTrailingWidth,
          // ),
          child: lineHeight == null
              ? const SizedBox(
                  height: 30,
                  width: 30,
                  child: ColoredBox(color: Color(0xFFFF0000)))
              : widget.trailingBuilder(
                  context,
                  widget.editor,
                  widget.nodeId,
                  lineHeight!,
                ),
        ),
      ],
    );
  }
}
