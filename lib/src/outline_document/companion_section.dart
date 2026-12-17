import 'package:collection/collection.dart';
import 'package:outline_editor/outline_editor.dart';

/// Area key of a treenode's [TitleNode], as returned by
/// [OutlineTreenode.areaOf].
const titleAreaKey = '#title';

/// Area key of a treenode's `contentNodes`, as returned by
/// [OutlineTreenode.areaOf].
const contentAreaKey = '#content';

/// A named area of [DocumentNode]s that sits between a treenode's title and
/// its content, e.g. notes that accompany the content.
///
/// The package only knows the [key]; what a section means, how it looks and
/// whether it is exported is up to the app. The order of a treenode's
/// sections is the order of its `companionSections` list, so apps should
/// create treenodes with all their sections (possibly empty) in a fixed
/// order.
class CompanionSection {
  CompanionSection({
    required this.key,
    List<DocumentNode>? nodes,
    this.isHidden = false,
  }) : nodes = UnmodifiableListView(nodes ?? []);

  /// Identifies the kind of section, e.g. `'notes'`. Must be unique within a
  /// treenode and must not be [titleAreaKey] or [contentAreaKey].
  final String key;

  /// The [DocumentNode]s of this section, in presentation order. May be
  /// empty.
  final UnmodifiableListView<DocumentNode> nodes;

  /// Whether this section is folded away in this treenode.
  final bool isHidden;

  CompanionSection copyWith({List<DocumentNode>? nodes, bool? isHidden}) =>
      CompanionSection(
        key: key,
        nodes: nodes ?? [...this.nodes],
        isHidden: isHidden ?? this.isHidden,
      );

  /// Returns a copy that also copies the [DocumentNode]s themselves.
  CompanionSection copyWithDeep() => CompanionSection(
    key: key,
    nodes: nodes.map((n) => (n as TextNode).copy()).toList(),
    isHidden: isHidden,
  );

  bool hasEquivalentContent(CompanionSection other) {
    if (key != other.key || nodes.length != other.nodes.length) return false;
    for (var i = 0; i < nodes.length; i++) {
      if (!nodes[i].hasEquivalentContent(other.nodes[i])) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompanionSection &&
          other.key == key &&
          other.isHidden == isHidden &&
          const DeepCollectionEquality().equals(other.nodes, nodes);

  @override
  int get hashCode => key.hashCode ^ isHidden.hashCode ^ nodes.hashCode;

  @override
  String toString() =>
      '[CompanionSection $key, ${nodes.length} nodes${isHidden ? ', hidden' : ''}]';
}
