import 'package:flutter_test/flutter_test.dart';
import 'package:outline_editor/outline_editor.dart';

import 'companion_section_document.dart';

void main() {
  group('companion sections in the document model >', () {
    late OutlineEditableDocument<BasicOutlineTreenode> doc;

    setUp(() => doc = companionSectionDoc());

    test('nodes come in the order title, sections, content', () {
      expect(ids(doc), [
        'title1', 'guide1', 'note1', 'note2', 'par1', //
        'title2', 'par2',
      ]);
      expect(doc.getNodeIndexById('par1'), 4);
    });

    test('areas of nodes are reported', () {
      expect(doc.getAreaOfDocumentNode('title1'), titleAreaKey);
      expect(doc.getAreaOfDocumentNode('guide1'), guideKey);
      expect(doc.getAreaOfDocumentNode('note2'), notesKey);
      expect(doc.getAreaOfDocumentNode('par1'), contentAreaKey);
      expect(doc.areInSameArea('note1', 'note2'), isTrue);
      expect(doc.areInSameArea('note2', 'par1'), isFalse);
      expect(doc.areInSameArea('par1', 'title2'), isFalse);
    });

    test('a hidden section hides its nodes, others stay visible', () {
      expect(doc.isVisible('guide1'), isFalse);
      expect(doc.isVisible('note1'), isTrue);
      expect(doc.isVisible('par1'), isTrue);
    });

    test('sections can be hidden in the whole document', () {
      doc.setCompanionSectionHiddenGlobally(notesKey, true);
      expect(doc.isVisible('note1'), isFalse);
      expect(doc.isVisible('par1'), isTrue);
      doc.setCompanionSectionHiddenGlobally(notesKey, false);
      expect(doc.isVisible('note1'), isTrue);
    });

    test('hiding the content leaves the sections to their own state', () {
      doc.replaceTreenode('tree1', (p) => p.copyWith(hasContentHidden: true));
      expect(doc.isVisible('par1'), isFalse);
      expect(doc.isVisible('note1'), isTrue);
      expect(doc.isVisible('guide1'), isFalse);
      expect(doc.isVisible('title1'), isTrue);
    });

    test('collapsing the treenode hides the sections', () {
      doc.replaceTreenode('tree1', (p) => p.copyWith(isCollapsed: true));
      expect(doc.isVisible('note1'), isFalse);
      expect(doc.isVisible('title1'), isTrue);
    });

    test('insertNodeAfter stays in the area of the existing node', () {
      doc.insertNodeAfter(
        existingNodeId: 'note2',
        newNode: ParagraphNode(id: 'note3', text: AttributedText('')),
      );
      final tree1 = doc.getTreenodeById('tree1');
      expect(ids(tree1.companionSection(notesKey)!.nodes), [
        'note1',
        'note2',
        'note3',
      ]);
      expect(ids(tree1.contentNodes), ['par1']);
    });

    test('insertNodeAfter a title puts the node first into the content', () {
      doc.insertNodeAfter(
        existingNodeId: 'title1',
        newNode: ParagraphNode(id: 'par0', text: AttributedText('')),
      );
      expect(ids(doc.getTreenodeById('tree1').contentNodes), ['par0', 'par1']);
    });

    test('insertNodeBefore stays in the area of the existing node', () {
      doc.insertNodeBefore(
        existingNodeId: 'note1',
        newNode: ParagraphNode(id: 'note0', text: AttributedText('')),
      );
      doc.insertNodeBefore(
        existingNodeId: 'par1',
        newNode: ParagraphNode(id: 'par0', text: AttributedText('')),
      );
      final tree1 = doc.getTreenodeById('tree1');
      expect(ids(tree1.companionSection(notesKey)!.nodes), [
        'note0',
        'note1',
        'note2',
      ]);
      expect(ids(tree1.contentNodes), ['par0', 'par1']);
    });

    test('section nodes can be replaced and deleted', () {
      doc.replaceNodeById(
        'note2',
        ParagraphNode(id: 'note2', text: AttributedText('neu')),
      );
      expect(
        (doc.getNodeById('note2') as ParagraphNode).text.toPlainText(),
        'neu',
      );
      doc.deleteNode('note1');
      expect(
        ids(doc.getTreenodeById('tree1').companionSection(notesKey)!.nodes),
        ['note2'],
      );
    });

    test('deep copies keep sections and their hidden state', () {
      final copy = doc.root.copyWithDeep();
      expect(copy.hasEquivalentContent(doc.root), isTrue);
      final tree1 = copy.getTreenodeById('tree1')!;
      expect(tree1.companionSection(guideKey)!.isHidden, isTrue);
      expect(
        identical(
          tree1.companionSection(notesKey)!.nodes.first,
          doc.getNodeById('note1'),
        ),
        isFalse,
      );
    });

    test('content equivalence considers sections', () {
      final changed = doc.root.replaceTreenodeById(
        'tree2',
        (p) => p.copyInsertNodeInCompanionSection(
          sectionKey: notesKey,
          docNode: ParagraphNode(id: 'x', text: AttributedText('x')),
        ),
      );
      expect(changed.hasEquivalentContent(doc.root), isFalse);
    });

    test('inserting into a missing section creates it', () {
      final tree2 = doc
          .getTreenodeById('tree2')
          .copyInsertNodeInCompanionSection(
            sectionKey: guideKey,
            docNode: ParagraphNode(id: 'g2', text: AttributedText('')),
          );
      expect(tree2.companionSections.map((s) => s.key), [notesKey, guideKey]);
      expect(ids(tree2.nodes), ['title2', 'g2', 'par2']);
    });
  });
}
