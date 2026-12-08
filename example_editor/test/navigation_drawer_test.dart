import 'package:example_editor/src/app.dart';
import 'package:example_editor/src/settings/settings_controller.dart';
import 'package:example_editor/src/settings/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('selecting the current view in the drawer closes it without '
      'a second editor (no duplicate IME inputs)', (tester) async {
    final sc = SettingsController(SettingsService());
    await sc.loadSettings();
    await tester.pumpWidget(MyApp(settingsController: sc));
    await tester.pumpAndSettle();
    final scaffold = tester.state<ScaffoldState>(find.byType(Scaffold).first);
    scaffold.openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('tree document'));
    await tester.pumpAndSettle();

    expect(find.text('tree document'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
