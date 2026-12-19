import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speaksmart_ai/app_state.dart';
import 'package:speaksmart_ai/main.dart';

/// Lets transitions finish. pumpAndSettle can't be used: the home microphone
/// animates forever.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('first launch asks for a name, then the tabs work', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await appState.load();
    await tester.pumpWidget(const SpeakSmartApp());
    await settle(tester);

    expect(find.text('Welcome to SpeakSmart AI'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Asha');
    await tester.tap(find.text("Let's start"));
    await settle(tester);

    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Ready to practice English?'), findsOneWidget);
    expect(find.text('Practice Daily Conversations'), findsOneWidget);

    await tester.tap(find.text('Role Play'));
    await settle(tester);
    expect(find.text('Job Interview'), findsOneWidget);

    await tester.tap(find.text('Progress'));
    await settle(tester);
    expect(find.text('Sentences spoken'), findsOneWidget);
  });

  test('progress is counted and the streak starts at one', () async {
    SharedPreferences.setMockInitialValues({});
    await appState.load();
    appState.recordSentence(isCorrect: true, firstOfSession: true);
    appState.recordSentence(
        isCorrect: false, firstOfSession: false, review: Review('he go', 'He goes.', 'Add s.'));
    expect(appState.sentences, 2);
    expect(appState.accuracy, '50%');
    expect(appState.sessions, 1);
    expect(appState.streak, 1);
    expect(appState.reviews.single.corrected, 'He goes.');
  });
}
