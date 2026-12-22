import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_test_runners/flutter_test_runners.dart';
import 'package:outline_editor/outline_editor.dart';

import '../supereditor_test_tools.dart';

BasicOutlineTreenode _treenode(
  String id, [
  List<BasicOutlineTreenode> children = const [],
]) => BasicOutlineTreenode(
  id: id,
  titleNode: TitleNode(id: 'title$id', text: AttributedText('Titel $id')),
  contentNodes: [
    ParagraphNode(id: 'par$id', text: AttributedText('Text $id')),
  ],
  children: children,
);

/// A, B (with B1, B2 (with B2a), B3), C, D, E.
OutlineEditableDocument<BasicOutlineTreenode> _document() =>
    OutlineEditableDocument<BasicOutlineTreenode>(
      rootTreeNodes: [
        _treenode('A'),
        _treenode('B', [
          _treenode('B1'),
          _treenode('B2', [_treenode('B2a')]),
          _treenode('B3'),
        ]),
        _treenode('C'),
        _treenode('D'),
        _treenode('E'),
      ],
      treenodeBuilder: basicOutlineTreenodeBuilder,
    );

DocumentPosition _position(String nodeId, int offset) => DocumentPosition(
  nodeId: nodeId,
  nodePosition: TextNodePosition(offset: offset),
);

void main() {
  group('selecting across treenodes >', () {
    Future<SuperEditorContext> pumpAndSelect(
      WidgetTester tester, {
      required String base,
      required String extent,
    }) async {
      final context = await tester
          .createDocument()
          .withCustomContent(_document())
          .withSelection(
            DocumentSelection.collapsed(position: _position('titleA', 0)),
          )
          .autoFocus(true)
          .pump();
      final editContext = context.findEditContext();
      editContext.editor.execute([
        ChangeSelectionRequest(
          DocumentSelection(
            base: _position(base, 1),
            extent: _position(extent, 2),
          ),
          SelectionChangeType.expandSelection,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();
      return editContext;
    }

    void expectSelection(SuperEditorContext context, String from, String to) {
      final selection = context.composer.selection!;
      final end = context.document.getNodeById(to)! as TextNode;
      expect(selection.base, _position(from, 0));
      expect(selection.extent, _position(to, end.text.length));
    }

    testWidgetsOnWindowsAndLinux('covers only the touched siblings', (
      tester,
    ) async {
      final context = await pumpAndSelect(tester, base: 'parC', extent: 'parD');
      expectSelection(context, 'titleC', 'parD');
    });

    testWidgetsOnWindowsAndLinux('keeps the direction of the selection', (
      tester,
    ) async {
      final context = await pumpAndSelect(tester, base: 'parD', extent: 'parC');
      final selection = context.composer.selection!;
      expect(selection.base, _position('parD', 'Text D'.length));
      expect(selection.extent, _position('titleC', 0));
    });

    testWidgetsOnWindowsAndLinux('covers touched siblings with their children', (
      tester,
    ) async {
      final context = await pumpAndSelect(
        tester,
        base: 'parB1',
        extent: 'parB2',
      );
      expectSelection(context, 'titleB1', 'parB2a');
    });

    testWidgetsOnWindowsAndLinux(
      'covers whole branches when the levels differ',
      (tester) async {
        final context = await pumpAndSelect(
          tester,
          base: 'parB2a',
          extent: 'parC',
        );
        expectSelection(context, 'titleB', 'parC');
      },
    );

    testWidgetsOnWindowsAndLinux(
      'covers the whole subtree when reaching into a child',
      (tester) async {
        final context = await pumpAndSelect(
          tester,
          base: 'parB',
          extent: 'parB1',
        );
        expectSelection(context, 'titleB', 'parB3');
      },
    );

    testWidgetsOnWindowsAndLinux('Delete removes only the touched treenodes', (
      tester,
    ) async {
      final context = await pumpAndSelect(tester, base: 'parC', extent: 'parD');
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      final document =
          context.document as OutlineEditableDocument<BasicOutlineTreenode>;
      // The deleted treenodes are replaced by a single empty one.
      final ids = document.root.children.map((tn) => tn.id).toList();
      expect(ids, hasLength(4));
      expect([ids[0], ids[1], ids[3]], ['A', 'B', 'E']);
      expect(document.root.children[2].titleNode.text.toPlainText(), isEmpty);
    });
  });

  testWidgetsOnWindowsAndLinux(
    'detaching the plugin removes everything it has attached',
    (tester) async {
      final document = _document();
      final editor = createDefaultDocumentEditor(
        document: document,
        composer: MutableDocumentComposer(),
      );
      final handlers = [...editor.requestHandlers];
      final reactions = [...editor.reactionPipeline];
      OutlineEditorPlugin<BasicOutlineTreenode> newPlugin() =>
          OutlineEditorPlugin<BasicOutlineTreenode>(
            editor: editor,
            documentLayoutKey: GlobalKey(),
          );
      final first = newPlugin()..attach(editor);
      final attachedReactions = editor.reactionPipeline.length;
      // A new view may attach before the old one is gone.
      final second = newPlugin()..attach(editor);
      first.detach(editor);
      expect(editor.reactionPipeline, hasLength(attachedReactions));
      second.detach(editor);
      expect(editor.requestHandlers, handlers);
      expect(editor.reactionPipeline, reactions);
    },
  );
}
