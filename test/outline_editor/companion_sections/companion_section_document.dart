import 'package:outline_editor/outline_editor.dart';

const guideKey = 'guide';
const notesKey = 'notes';

/// Two treenodes; the first has a hidden section "guide" and a section
/// "notes" with two paragraphs, the second an empty "notes" section.
///
/// Node order: title1, guide1, note1, note2, par1, title2, par2.
OutlineEditableDocument<BasicOutlineTreenode> companionSectionDoc() =>
    OutlineEditableDocument<BasicOutlineTreenode>(
      rootTreeNodes: [
        BasicOutlineTreenode(
          id: 'tree1',
          titleNode: TitleNode(id: 'title1', text: AttributedText('Titel')),
          companionSections: [
            CompanionSection(
              key: guideKey,
              isHidden: true,
              nodes: [
                ParagraphNode(id: 'guide1', text: AttributedText('Leitnotiz')),
              ],
            ),
            CompanionSection(
              key: notesKey,
              nodes: [
                ParagraphNode(id: 'note1', text: AttributedText('Notiz eins')),
                ParagraphNode(id: 'note2', text: AttributedText('Notiz zwei')),
              ],
            ),
          ],
          contentNodes: [
            ParagraphNode(id: 'par1', text: AttributedText('Text')),
          ],
        ),
        BasicOutlineTreenode(
          id: 'tree2',
          titleNode: TitleNode(id: 'title2', text: AttributedText('Zwei')),
          companionSections: [CompanionSection(key: notesKey)],
          contentNodes: [
            ParagraphNode(id: 'par2', text: AttributedText('Text zwei')),
          ],
        ),
      ],
      treenodeBuilder: basicOutlineTreenodeBuilder,
    );

List<String> ids(Iterable<DocumentNode> nodes) =>
    nodes.map((n) => n.id).toList();
