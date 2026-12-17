import 'package:outline_editor/outline_editor.dart';
import 'package:outline_editor/src/reactions/node_visibility_reaction.dart';
import 'package:outline_editor/src/util/logging.dart';

/// Folds a [CompanionSection] away in one treenode, or unfolds it.
class SetCompanionSectionHiddenRequest implements EditRequest {
  SetCompanionSectionHiddenRequest({
    required this.treenodeId,
    required this.sectionKey,
    required this.isHidden,
  });

  /// The treenode whose section is folded; if null, the section is folded in
  /// all treenodes that have it.
  final String? treenodeId;
  final String sectionKey;
  final bool isHidden;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SetCompanionSectionHiddenRequest &&
          other.treenodeId == treenodeId &&
          other.sectionKey == sectionKey &&
          other.isHidden == isHidden;

  @override
  int get hashCode =>
      treenodeId.hashCode ^ sectionKey.hashCode ^ isHidden.hashCode;
}

class SetCompanionSectionHiddenCommand<T extends OutlineTreenode<T>>
    extends EditCommand {
  SetCompanionSectionHiddenCommand({
    required this.treenodeId,
    required this.sectionKey,
    required this.isHidden,
  });

  final String? treenodeId;
  final String sectionKey;
  final bool isHidden;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final outlineDoc = context.document as OutlineEditableDocument<T>;
    if (treenodeId == null) {
      outlineDoc.root.traverseUpDown((treenode) {
        if (treenode.companionSection(sectionKey) != null) {
          executor.executeCommand(
            SetCompanionSectionHiddenCommand<T>(
              treenodeId: treenode.id,
              sectionKey: sectionKey,
              isHidden: isHidden,
            ),
          );
        }
      });
      return;
    }
    commandLog.fine(
      'executing SetCompanionSectionHiddenCommand, setting '
      '$sectionKey in $treenodeId to $isHidden',
    );
    final treenode = outlineDoc.getTreenodeById(treenodeId!);
    final section = treenode.companionSection(sectionKey);
    if (section == null || section.isHidden == isHidden) return;
    outlineDoc.root = outlineDoc.root.replaceTreenodeById(
      treenodeId!,
      (p) => p.copyWithCompanionSection(section.copyWith(isHidden: isHidden)),
    );
    executor.logChanges([
      DocumentEdit(NodeChangeEvent(treenode.titleNode.id)),
      for (final node in section.nodes) DocumentEdit(NodeChangeEvent(node.id)),
      NodeVisibilityChangeEvent(const NodeVisibilityChange()),
    ]);
  }
}

/// Hides or shows the [CompanionSection]s with [sectionKey] in all treenodes,
/// eg. a document-wide switch for notes. This is view state: it is not
/// undoable and not part of the document content.
class SetCompanionSectionHiddenGloballyRequest implements EditRequest {
  SetCompanionSectionHiddenGloballyRequest({
    required this.sectionKey,
    required this.isHidden,
  });

  final String sectionKey;
  final bool isHidden;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SetCompanionSectionHiddenGloballyRequest &&
          other.sectionKey == sectionKey &&
          other.isHidden == isHidden;

  @override
  int get hashCode => sectionKey.hashCode ^ isHidden.hashCode;
}

class SetCompanionSectionHiddenGloballyCommand<T extends OutlineTreenode<T>>
    extends EditCommand {
  SetCompanionSectionHiddenGloballyCommand({
    required this.sectionKey,
    required this.isHidden,
  });

  final String sectionKey;
  final bool isHidden;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.nonHistorical;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final outlineDoc = context.document as OutlineEditableDocument<T>;
    if (outlineDoc.globallyHiddenSectionKeys.contains(sectionKey) == isHidden) {
      return;
    }
    outlineDoc.setCompanionSectionHiddenGlobally(sectionKey, isHidden);
    final changedNodeIds = <String>[];
    outlineDoc.root.traverseUpDown((treenode) {
      final section = treenode.companionSection(sectionKey);
      if (section != null) {
        changedNodeIds.addAll(section.nodes.map((n) => n.id));
      }
    });
    executor.logChanges([
      for (final id in changedNodeIds) DocumentEdit(NodeChangeEvent(id)),
      NodeVisibilityChangeEvent(const NodeVisibilityChange()),
    ]);
  }
}
