import 'package:outline_editor/outline_editor.dart';

class MoveDocumentNodeIntoTreenodeRequest implements EditRequest {
  MoveDocumentNodeIntoTreenodeRequest({
    required this.documentNodeId,
    required this.targetTreenodeId,
    this.index = -1,
    this.sectionKey,
  });

  final String documentNodeId;
  final String targetTreenodeId;

  /// If -1, will append the DocumentNode, else insert it at index.
  final int index;

  /// If given, the node is moved into the [CompanionSection] with this key
  /// of the target treenode instead of into its content.
  final String? sectionKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MoveDocumentNodeIntoTreenodeRequest &&
          runtimeType == other.runtimeType &&
          documentNodeId == other.documentNodeId &&
          targetTreenodeId == other.targetTreenodeId &&
          index == other.index &&
          sectionKey == other.sectionKey;

  @override
  int get hashCode =>
      super.hashCode ^ documentNodeId.hashCode ^ targetTreenodeId.hashCode;
}

class MoveDocumentNodeIntoTreenodeCommand<T extends OutlineTreenode<T>>
    extends EditCommand {
  MoveDocumentNodeIntoTreenodeCommand({
    required this.documentNodeId,
    required this.targetTreenodeId,
    required this.index,
    this.sectionKey,
  });

  final String documentNodeId;
  final String targetTreenodeId;
  final int index;
  final String? sectionKey;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final outlineDoc = context.document as OutlineEditableDocument<T>;

    final currentRoot = outlineDoc.root;
    final (treenode: sourceTreenode, path: sourcePath) =
        outlineDoc.root.getTreenodeContainingDocumentNode(documentNodeId) ??
            (throw Exception('Source treenode for $documentNodeId not found'));

    final documentNode = outlineDoc.root.getDocumentNodeById(documentNodeId) ??
        (throw Exception('DocumentNode $documentNodeId not found'));

    if (outlineDoc.root.getTreenodeById(targetTreenodeId) == null) {
      throw Exception('Target treenode $targetTreenodeId not found');
    }

    // 1. Remove from old treenode (content or companion section)
    final rootWithoutNode = currentRoot.replaceTreenodeById(sourceTreenode.id,
        (p) => p.copyRemoveContentNode(docNodeId: documentNodeId));

    // 2. Insert into new treenode (looked up again, as it may be the source)
    final targetTreenode = rootWithoutNode.getTreenodeById(targetTreenodeId)!;
    final T updatedTargetTreenode;
    if (sectionKey != null) {
      updatedTargetTreenode = targetTreenode.copyInsertNodeInCompanionSection(
          sectionKey: sectionKey!, docNode: documentNode, atIndex: index);
    } else {
      final updatedTargetContent =
          List<DocumentNode>.from(targetTreenode.contentNodes);
      if (index >= 0 && index <= updatedTargetContent.length) {
        updatedTargetContent.insert(index, documentNode);
      } else {
        updatedTargetContent.add(documentNode);
      }
      updatedTargetTreenode =
          targetTreenode.copyWith(contentNodes: updatedTargetContent);
    }

    // 3. Update the root
    final newRoot = rootWithoutNode.replaceTreenodeById(
        updatedTargetTreenode.id, (_) => updatedTargetTreenode);

    outlineDoc.root = newRoot;

    // 4. Log changes
    executor.logChanges([
      DocumentEdit(NodeMovedEvent(
        nodeId: documentNodeId,
        from: outlineDoc.getNodeIndexById(documentNodeId),
        to: outlineDoc.getNodeIndexById(documentNodeId),
      )),
    ]);
  }
}
