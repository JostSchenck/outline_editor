import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:outline_editor/outline_editor.dart';

class OutlineSelectionReaction<T extends OutlineTreenode<T>>
    extends EditReaction {
  OutlineSelectionReaction();

  @override
  void modifyContent(EditContext editorContext,
      RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    assert(editorContext.document is OutlineEditableDocument);
    final outlineDoc = editorContext.document as OutlineEditableDocument<T>;

    final event = changeList
        .lastWhereOrNull((editevent) => editevent is SelectionChangeEvent);
    if (event == null) return;
    if ((event as SelectionChangeEvent).newSelection == null) return;
    final selection = event.newSelection!;
    if (selection.isCollapsed) {
      return;
    }
    // if the selection spans the same node, nothing to do
    if (selection.base.nodeId == selection.extent.nodeId) return;
    // if the selection spans more than one node, see if it spans TitleNodes or
    // OutlineTreenodes:
    final baseTreenode = outlineDoc
        .getTreenodeWithPathByDocumentNodeId(selection.base.nodeId)
        .treenode;
    final baseDocNode = outlineDoc.getNodeById(selection.base.nodeId);
    final extentTreenode = outlineDoc
        .getTreenodeWithPathByDocumentNodeId(selection.extent.nodeId)
        .treenode;
    final extentDocNode = outlineDoc.getNodeById(selection.extent.nodeId);
    final selectionAffinity = selection.calculateAffinity(outlineDoc);
    if (baseTreenode.id == extentTreenode.id) {
      // we're in the same treenode. If we span more than one area (title,
      // companion sections, content), span whole treenode, so that no
      // paragraphs of different areas get merged.
      final severalAreasSelected = baseDocNode != null &&
          extentDocNode != null &&
          baseTreenode.areaOf(baseDocNode.id) !=
              baseTreenode.areaOf(extentDocNode.id);
      if (severalAreasSelected) {
        stretchSelection(
          requestDispatcher: requestDispatcher,
          document: outlineDoc,
          affinity: selectionAffinity,
          baseTreenode: baseTreenode,
        );
      }
    } else {
      stretchSelection(
        requestDispatcher: requestDispatcher,
        document: outlineDoc,
        affinity: selectionAffinity,
        baseTreenode: baseTreenode,
        extentTreenode: extentTreenode,
      );
    }
  }

  void stretchSelection({
    required RequestDispatcher requestDispatcher,
    required OutlineEditableDocument<T> document,
    required TextAffinity affinity,
    required T baseTreenode,
    T? extentTreenode,
  }) {
    final downstream = affinity == TextAffinity.downstream;
    // if these are the same or extent is null, stretch over whole treenode
    if (extentTreenode == null || baseTreenode == extentTreenode) {
      requestDispatcher.execute([
        ChangeSelectionRequest(
            DocumentSelection(
              base: downstream
                  ? baseTreenode.firstPosition
                  : (extentTreenode ?? baseTreenode).lastPosition,
              extent: downstream
                  ? (extentTreenode ?? baseTreenode).lastPosition
                  : baseTreenode.firstPosition,
            ),
            SelectionChangeType.expandSelection,
            'conforming to outline structure')
      ]);
      return;
    }
    T tn1 = downstream ? baseTreenode : extentTreenode;
    T tn2 = downstream ? extentTreenode : baseTreenode;

    final lowestCommonAncestor = document
        .getTreenodeByPath(document.getLowestCommonAncestorPath(tn1, tn2));
    if (lowestCommonAncestor.id == tn1.id) {
      // The selection reaches from a treenode into its own subtree: span the
      // whole subtree.
      tn2 = lowestCommonAncestor.lastTreenodeInSubtree;
    } else {
      // Span exactly the touched branches below the common ancestor, but none
      // of their siblings before or after.
      tn1 = _childContaining(lowestCommonAncestor, tn1);
      tn2 = _childContaining(lowestCommonAncestor, tn2).lastTreenodeInSubtree;
    }
    requestDispatcher.execute([
      ChangeSelectionRequest(
          DocumentSelection(
            base: downstream ? tn1.firstPosition : tn2.lastPosition,
            extent: downstream ? tn2.lastPosition : tn1.firstPosition,
          ),
          SelectionChangeType.expandSelection,
          'conforming to outline structure')
    ]);
  }

  /// The direct child of [ancestor] whose subtree contains [descendant].
  T _childContaining(T ancestor, T descendant) => ancestor.children.firstWhere(
      (child) => child.subtreeList.any((tn) => tn.id == descendant.id));
}

// FIXME: prepare for NON-TextNodes in Content!
extension TextNodePositionExtension on TextNode {
  DocumentPosition get firstPosition => DocumentPosition(
      nodeId: id, nodePosition: const TextNodePosition(offset: 0));

  DocumentPosition get lastPosition => DocumentPosition(
      nodeId: id,
      nodePosition: TextNodePosition(offset: text.toPlainText().length));
}

// FIXME: prepare for NON-TextNodes in Content!
extension OutlineTreenodePositionExtension on OutlineTreenode {
  DocumentPosition get firstPosition => DocumentPosition(
      nodeId: titleNode.id, nodePosition: const TextNodePosition(offset: 0));

  DocumentPosition get lastPosition => DocumentPosition(
        nodeId: nodes.last.id,
        nodePosition: TextNodePosition(
            offset: (nodes.last as TextNode).text.toPlainText().length),
      );
}
