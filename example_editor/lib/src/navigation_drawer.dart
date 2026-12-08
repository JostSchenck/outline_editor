import 'package:example_editor/src/outline_editor/outline_tree_document_view.dart';
import 'package:material_ui/material_ui.dart';

class OutlineExampleNavigationDrawer extends StatelessWidget {
  const OutlineExampleNavigationDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return NavigationDrawer(
      children: [
        const DrawerHeader(
          decoration: BoxDecoration(color: Colors.blue),
          child: Text('Example configurations'),
        ),
        // ListTile(
        //   title: const Text('by depth metadata'),
        //   onTap: () {
        //     Navigator.popAndPushNamed(
        //         context, MutableDocumentDepthMetadataView.routeName);
        //   },
        // ),
        // ListTile(
        //   title: const Text('by heading blockType'),
        //   onTap: () {
        //     Navigator.popAndPushNamed(
        //         context, MutableDocumentHeadingMetadataView.routeName);
        //   },
        // ),
        ListTile(
          title: const Text('tree document'),
          onTap: () {
            // Already on this view: just close the drawer. Pushing the same
            // view again would put two editors on screen during the route
            // transition, which super_editor reports as duplicate IME inputs.
            if (context.findAncestorWidgetOfExactType<
                    OutlineTreeDocumentView>() !=
                null) {
              Navigator.pop(context);
              return;
            }
            Navigator.popAndPushNamed(
                context, OutlineTreeDocumentView.routeName);
          },
        ),
      ],
    );
  }
}
