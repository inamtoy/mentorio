import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentorio/core/widgets/form_widgets.dart';
import 'package:mentorio/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('"next" on a password field moves to the next field, not to the eye button', (tester) async {
    final first = TextEditingController();
    final second = TextEditingController();
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('uz'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Column(
            children: [
              PasswordField(controller: first, label: 'A'),
              PasswordField(controller: second, label: 'B', textInputAction: TextInputAction.done),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();

    final focusedField = tester.widget<EditableText>(find.byType(EditableText).last);
    expect(focusedField.focusNode.hasFocus, isTrue);
    // The first field stays hidden: "next" must not have hit its eye button.
    expect(tester.widget<EditableText>(find.byType(EditableText).first).obscureText, isTrue);
  });
}
