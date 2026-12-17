import 'dart:math';

import 'package:outline_editor/outline_editor.dart';

const isHiddenKey = 'isHidden';

/// Mixin to be used or implemented implemented by the Document
/// class to be used in an outline editor.
abstract mixin class OutlineDocument<T extends OutlineTreenode<T>>
    implements Document {
  T get root;

  ({T treenode, TreenodePath path}) getTreenodeForDocumentNodeId(
      String docNodeId) {
    final ret = root.getTreenodeContainingDocumentNode(docNodeId);
    if (ret == null) {
      throw Exception(
          'Did not find ${T.runtimeType} for DocumentNode $docNodeId');
    }
    return (treenode: ret.treenode, path: ret.path);
  }

  int getTreenodeDepth(String docNodeId) =>
      getTreenodeForDocumentNodeId(docNodeId).path.length;

  TreenodePath getTreenodePathByDocNodeId(String docNodeId) {
    final ret =
        root.getPathTo(getTreenodeForDocumentNodeId(docNodeId).treenode.id);
    if (ret == null) {
      throw Exception('DocumentNode $docNodeId not found in document');
    }
    return ret;
  }

  T getTreenodeByPath(TreenodePath path) {
    if (path.isEmpty) return root;
    final ret = root.getTreenodeByPath(path);
    if (ret == null) {
      throw Exception('Could not find ${T.runtimeType} for path $path');
    }
    return ret;
  }

  // test
  T getTreenodeById(String treenodeId) {
    final ret = root.getTreenodeById(treenodeId);
    if (ret == null) {
      throw Exception('Could not find ${T.runtimeType} for id $treenodeId');
    }
    return ret;
  }

  // test
  ({T treenode, TreenodePath path}) getTreenodeWithPathByDocumentNodeId(
      String docNodeId) {
    final ret = root.getTreenodeContainingDocumentNode(docNodeId);
    if (ret == null) {
      throw Exception(
          'Could not find ${T.runtimeType.toString()} for docNodeId $docNodeId');
    }
    return ret;
  }

  /// Returns the OutlineTreenode directly preceding this OutlineTreenode in
  /// presentation. This can be a sibling, a parent, or even just some cousin.
  T? getTreenodeBeforeTreenode(String treenodeId) {
    final flattenedTree = root.subtreeList;
    for (int i = 0; i < flattenedTree.length - 1; i++) {
      if (flattenedTree[i + 1].id == treenodeId) {
        return flattenedTree[i] as T?;
      }
    }
    return null;
  }

  /// Returns the OutlineTreenode directly following this OutlineTreenode in
  /// presentation. This can be a sibling, an uncle, or even just some cousin.
  T? getTreenodeAfterTreenode(String treenodeId) {
    final flattenedTree = root.subtreeList;
    for (int i = 0; i < flattenedTree.length - 1; i++) {
      if (flattenedTree[i].id == treenodeId) return flattenedTree[i + 1];
    }
    return null;
  }

  TreenodePath getLowestCommonAncestorPath(T tn1, T tn2) {
    final TreenodePath lowestAncestorPath = [];
    final tn1path = root.getPathTo(tn1.id)!;
    final tn2path = root.getPathTo(tn2.id)!;
    for (int i = 0; i < min(tn1path.length, tn2path.length); i++) {
      if (tn1path[i] == tn2path[i]) {
        lowestAncestorPath.add(tn1path[i]);
      } else {
        break;
      }
    }
    return lowestAncestorPath;
  }

  /// At which position in the parent's content a certain [DocumentNode] is
  /// located, ie. 0 for the first child, 1 for the second, etc. Returns -1 if
  /// it does not find nodeId. The result is used for component building.
  int getIndexInChildren(String docNodeId) {
    final treeNode = getTreenodeForDocumentNodeId(docNodeId).treenode;
    for (var i = 0; i < treeNode.nodes.length; i++) {
      if (treeNode.nodes[i].id == docNodeId) {
        return i;
      }
    }
    return -1;
  }

  /// At which position in a treenode's or its children's documentNodes
  /// the DocumentNode with nodeId is located, ie. 0 for first position, 1 for the
  /// second, etc. Returns -1 if it does not find nodeId.
  /// This is mainly used for component building: For example, the first
  /// node in a treenodes content might be decorated with a button or similar.
  int getIndexInSubtree(T treenode, String nodeId) {
    int index = treenode.nodes.indexOf(getNodeById(nodeId)!);
    if (index != -1) {
      return index;
    }
    for (var child in treenode.children) {
      index = getIndexInSubtree(child, nodeId);
      if (index != -1) {
        return index;
      }
    }
    return -1;
  }

  /// Returns a [DocumentRange] that spans the entire subtree of the given
  /// [OutlineTreenode], ie. from the first node of this treenode to the last
  /// node of the last ancestor.
  DocumentRange getDocumentRangeForSubtree(T treenode) {
    final start = treenode.firstDocumentNodeInSubtree;
    if (start == null) {
      throw Exception('not a single document node found in subtree');
    }
    final end = treenode.lastDocumentNodeInSubtree!;
    return getRangeBetween(
      DocumentPosition(
        nodeId: start.id,
        nodePosition: start.beginningPosition,
      ),
      DocumentPosition(
        nodeId: end.id,
        nodePosition: end.endPosition,
      ),
    );
  }

  /// Returns a [DocumentRange] that spans the subtree of all children of the
  /// given [OutlineTreenode], ie. from the first node of this treeNodes
  /// first child node to the last node of the last ancestor.
  DocumentRange getDocumentRangeForChildren(T treenode) {
    final start = treenode.firstDocumentNodeInChildren;
    if (start == null) {
      throw Exception('not a single document node found in subtree');
    }
    final end = treenode.lastDocumentNodeInChildren!;
    return getRangeBetween(
      DocumentPosition(
        nodeId: start.id,
        nodePosition: start.beginningPosition,
      ),
      DocumentPosition(
        nodeId: end.id,
        nodePosition: end.endPosition,
      ),
    );
  }

  @override
  DocumentNode? getNodeById(String docNodeId) {
    return root.getDocumentNodeById(docNodeId);
  }

  /// Returns whether the specified [OutlineTreenode] with id `treeNodeID` '
  /// is collapsed (ie. child [OutlineTreenode]s with their
  /// [DocumentNode]s hidden, not this [OutlineTreenode]'s own [DocumentNode]s).
  bool isCollapsed(String treeNodeId);

  /// Sets whether the specified [OutlineTreenode] with id `treeNodeID`
  /// is collapsed (ie. child [OutlineTreenode]s with their
  ///
  void setCollapsed(String treeNodeId, bool isCollapsed);

  /// Returns whether the specified [DocumentNode] with id `nodeId` is
  /// hidden.
  bool isHidden(String documentNodeId);

  void setHidden(String documentNodeId, bool isHidden);

  /// Keys of companion sections that are currently hidden in all treenodes
  /// (eg. all notes switched off), see [CompanionSection].
  Set<String> get globallyHiddenSectionKeys => const {};

  /// Returns the area of its treenode that holds the [DocumentNode] with
  /// [docNodeId]: [titleAreaKey], the key of a [CompanionSection] or
  /// [contentAreaKey]. Useful for component builders that style areas
  /// differently.
  String getAreaOfDocumentNode(String docNodeId) =>
      getTreenodeForDocumentNodeId(docNodeId).treenode.areaOf(docNodeId)!;

  /// Whether the two [DocumentNode]s belong to the same treenode and the
  /// same area of it (title, one companion section or content). Editing
  /// operations like merging paragraphs must not cross such a border.
  bool areInSameArea(String docNodeId1, String docNodeId2) {
    final tn1 = root.getTreenodeContainingDocumentNode(docNodeId1)?.treenode;
    final tn2 = root.getTreenodeContainingDocumentNode(docNodeId2)?.treenode;
    if (tn1 == null || tn2 == null || tn1.id != tn2.id) return false;
    return tn1.areaOf(docNodeId1) == tn2.areaOf(docNodeId2);
  }

  /// Return visibility of the [DocumentNode] with the given id, taking
  /// folding state of tree nodes as well as document nodes into account.
  bool isVisible(String documentNodeId) {
    if (globallyHiddenSectionKeys.isNotEmpty) {
      final section = getTreenodeForDocumentNodeId(documentNodeId)
          .treenode
          .companionSectionContaining(documentNodeId);
      if (section != null &&
          globallyHiddenSectionKeys.contains(section.key)) {
        return false;
      }
    }
    return root.isDocumentNodeVisible(documentNodeId);
  }

  /// Returns the nearest visible [DocumentNode] before the node with
  /// [docNodeId], or null.
  DocumentNode? getPreviousVisibleDocumentNode(String docNodeId) {
    final nodes = toList();
    for (var i = nodes.indexWhere((n) => n.id == docNodeId) - 1; i >= 0; i--) {
      final node = nodes[i];
      if (isVisible(node.id)) return node;
    }
    return null;
  }

  /// Returns the nearest visible [DocumentNode] after the node with
  /// [docNodeId], or null.
  DocumentNode? getFollowingVisibleDocumentNode(String docNodeId) {
    final nodes = toList();
    final start = nodes.indexWhere((n) => n.id == docNodeId);
    if (start == -1) return null;
    for (var i = start + 1; i < nodes.length; i++) {
      final node = nodes[i];
      if (isVisible(node.id)) return node;
    }
    return null;
  }

  /// Returns the last visible [DocumentNode] in the document before `pos`, or the node
  /// at `pos` itself, if it is visible. Note that
  /// this may not correspond to a selectable component later on. The first
  /// node in a document is always visible, so this method will always return
  /// a node.
  DocumentNode getLastVisibleDocumentNode(DocumentPosition pos) {
    if (isVisible(pos.nodeId)) {
      // nothing to do; the position is not in a hidden node.
      return getNodeById(pos.nodeId)!;
    }
    // because the node at [0] must always be a root node, and root nodes must
    // always be visible, pos.nodeId must at this point be >0
    assert(getNodeIndexById(pos.nodeId) > 0);
    for (var i = getNodeIndexById(pos.nodeId) - 1; i >= 0; i--) {
      if (isVisible(elementAt(i).id)) {
        return elementAt(i);
      }
    }
    throw Exception('No visible node found before $pos');
  }

  /// Returns the first visible node in the document after `pos`, or the node
  /// at `pos` itself, if it is visible. Note that
  /// this may not correspond to a selectable component later on. Returns
  /// null, if there is no visible node later in the document.
  DocumentNode? getNextVisibleDocumentnode(DocumentPosition pos);
}
