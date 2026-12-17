import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_test_runners/flutter_test_runners.dart';
import 'package:outline_editor/outline_editor.dart';

import '../supereditor_test_tools.dart';
import 'companion_section_document.dart';

DocumentSelection _caret(String nodeId, int offset) =>
    DocumentSelection.collapsed(
      position: DocumentPosition(
        nodeId: nodeId,
        nodePosition: TextNodePosition(offset: offset),
      ),
    );

String _text(OutlineEditableDocument doc, String nodeId) =>
    (doc.getNodeById(nodeId) as TextNode).text.toPlainText();

void main() {
  group('editing companion sections >', () {
    Future<(OutlineEditableDocument<BasicOutlineTreenode>, SuperEditorContext)>
    pumpDoc(WidgetTester tester, DocumentSelection selection) async {
      final context = await tester
          .createDocument()
          .withCustomContent(companionSectionDoc())
          .withSelection(selection)
          .autoFocus(true)
          .pump();
      final editContext = context.findEditContext();
      return (
        editContext.document as OutlineEditableDocument<BasicOutlineTreenode>,
        editContext,
      );
    }

    testWidgetsOnWindowsAndLinux(
      'Shift+Enter in a note adds a paragraph to the notes',
      (tester) async {
        final (doc, editContext) = await pumpDoc(tester, _caret('note2', 10));
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        final tree1 = doc.getTreenodeById('tree1');
        expect(tree1.companionSection(notesKey)!.nodes.length, 3);
        expect(ids(tree1.contentNodes), ['par1']);
        expect(doc.root.children.length, 2);
        expect(
          tree1.companionSectionContaining(
            editContext.composer.selection!.extent.nodeId,
          ),
          isNotNull,
        );
      },
    );

    testWidgetsOnWindowsAndLinux(
      'Enter in a note jumps to the start of the content',
      (tester) async {
        final (doc, editContext) = await pumpDoc(tester, _caret('note1', 3));
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        final tree1 = doc.getTreenodeById('tree1');
        expect(tree1.companionSection(notesKey)!.nodes.length, 2);
        expect(_text(doc, 'note1'), 'Notiz eins');
        expect(editContext.composer.selection!.extent.nodeId, 'par1');
        expect(
          editContext.composer.selection!.extent.nodePosition,
          const TextNodePosition(offset: 0),
        );
      },
    );

    testWidgetsOnWindowsAndLinux(
      'Enter in a note adds a paragraph when the content is hidden',
      (tester) async {
        final (doc, editContext) = await pumpDoc(tester, _caret('note2', 10));
        editContext.editor.execute([
          HideShowContentNodesRequest(treeNodeId: 'tree1', hideContent: true),
        ]);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        final tree1 = doc.getTreenodeById('tree1');
        expect(tree1.companionSection(notesKey)!.nodes.length, 3);
      },
    );

    testWidgetsOnWindowsAndLinux(
      'Backspace at the start of the content does not merge into the notes',
      (tester) async {
        final (doc, editContext) = await pumpDoc(tester, _caret('par1', 0));
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        expect(_text(doc, 'note2'), 'Notiz zwei');
        expect(_text(doc, 'par1'), 'Text');
        expect(editContext.composer.selection!.extent.nodeId, 'note2');
      },
    );

    testWidgetsOnWindowsAndLinux(
      'Backspace at the start of the notes skips the hidden guide',
      (tester) async {
        final (doc, editContext) = await pumpDoc(tester, _caret('note1', 0));
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        expect(_text(doc, 'note1'), 'Notiz eins');
        expect(editContext.composer.selection!.extent.nodeId, 'title1');
      },
    );

    testWidgetsOnWindowsAndLinux(
      'Delete at the end of the notes does not merge the content into them',
      (tester) async {
        final (doc, editContext) = await pumpDoc(tester, _caret('note2', 10));
        await tester.sendKeyEvent(LogicalKeyboardKey.delete);
        expect(_text(doc, 'note2'), 'Notiz zwei');
        expect(_text(doc, 'par1'), 'Text');
        expect(editContext.composer.selection!.extent.nodeId, 'par1');
      },
    );

    testWidgetsOnWindowsAndLinux(
      'Enter in a title jumps to the content, past the notes',
      (tester) async {
        final (_, editContext) = await pumpDoc(tester, _caret('title1', 2));
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(editContext.composer.selection!.extent.nodeId, 'par1');
      },
    );

    testWidgetsOnWindowsAndLinux('a section can be unfolded and folded again', (
      tester,
    ) async {
      final (doc, editContext) = await pumpDoc(tester, _caret('title1', 0));
      editContext.editor.execute([
        SetCompanionSectionHiddenRequest(
          treenodeId: 'tree1',
          sectionKey: guideKey,
          isHidden: false,
        ),
      ]);
      await tester.pumpAndSettle();
      expect(doc.isVisible('guide1'), isTrue);
      editContext.editor.execute([
        SetCompanionSectionHiddenRequest(
          treenodeId: null,
          sectionKey: guideKey,
          isHidden: true,
        ),
      ]);
      await tester.pumpAndSettle();
      expect(doc.isVisible('guide1'), isFalse);
    });

    testWidgetsOnWindowsAndLinux('notes can be hidden in the whole document', (
      tester,
    ) async {
      final (doc, editContext) = await pumpDoc(tester, _caret('title1', 0));
      editContext.editor.execute([
        SetCompanionSectionHiddenGloballyRequest(
          sectionKey: notesKey,
          isHidden: true,
        ),
      ]);
      await tester.pumpAndSettle();
      expect(doc.isVisible('note1'), isFalse);
      expect(doc.isVisible('par1'), isTrue);
    });

    testWidgetsOnWindowsAndLinux(
      'a paragraph can be inserted into an empty section',
      (tester) async {
        final (doc, editContext) = await pumpDoc(tester, _caret('title2', 0));
        editContext.editor.execute([
          InsertDocumentNodeInOutlineTreenodeRequest(
            documentNode: ParagraphNode(id: 'n2', text: AttributedText('')),
            outlineTreenodeId: 'tree2',
            sectionKey: notesKey,
          ),
        ]);
        expect(ids(doc.getTreenodeById('tree2').nodes), [
          'title2',
          'n2',
          'par2',
        ]);
      },
    );

    testWidgetsOnWindowsAndLinux(
      'merging treenodes keeps notes in the notes section',
      (tester) async {
        final (doc, editContext) = await pumpDoc(tester, _caret('title1', 0));
        editContext.editor.execute([
          InsertDocumentNodeInOutlineTreenodeRequest(
            documentNode: ParagraphNode(id: 'n2', text: AttributedText('N')),
            outlineTreenodeId: 'tree2',
            sectionKey: notesKey,
          ),
          MergeOutlineTreenodesRequest(
            treenodeMergedIntoId: 'tree1',
            mergedTreenodeId: 'tree2',
          ),
        ]);
        final tree1 = doc.getTreenodeById('tree1');
        expect(ids(tree1.companionSection(notesKey)!.nodes), [
          'note1',
          'note2',
          'n2',
        ]);
        expect(ids(tree1.contentNodes), ['par1', 'par2']);
      },
    );

    testWidgetsOnWindowsAndLinux(
      'Ctrl+Enter in a note inserts a child without splitting',
      (tester) async {
        final (doc, _) = await pumpDoc(tester, _caret('note1', 3));
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        final tree1 = doc.getTreenodeById('tree1');
        expect(tree1.children.length, 1);
        expect(ids(tree1.companionSection(notesKey)!.nodes), [
          'note1',
          'note2',
        ]);
        expect(ids(tree1.contentNodes), ['par1']);
      },
    );
  });
}
