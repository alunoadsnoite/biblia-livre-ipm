import 'package:biblia_app/models.dart';
import 'package:biblia_app/store.dart';
import 'package:biblia_app/tabs/bible_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppState.i.load();
  });

  for (final readingMode in [false, true]) {
    testWidgets(
      'rolar até o último versículo mantém o capítulo no modo '
      '${readingMode ? 'leitura' : 'normal'} e permite avançar manualmente',
      (tester) async {
        final originalBible = AppState.i.bible;
        addTearDown(() => AppState.i.bible = originalBible);
        final verses = List.generate(
          30,
          (index) => 'Versículo ${index + 1} do primeiro capítulo. '
              'Este texto permanece disponível para leitura até o fim.',
        );
        AppState.i.bible = [
          Book('Gn', 'Gênesis', [verses, ['Texto do segundo capítulo.']]),
        ];

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: BibleTab(initialKey: 'v:0:1:1')),
          ),
        );
        await tester.pumpAndSettle();
        if (readingMode) {
          await tester.tap(find.byTooltip('Modo leitura'));
          await tester.pumpAndSettle();
        }

        final list = find.byType(ListView);
        await tester.scrollUntilVisible(
          find.text(verses.last),
          350,
          scrollable: find.descendant(
            of: list,
            matching: find.byType(Scrollable),
          ),
        );
        final controller = tester.widget<ListView>(list).controller!;
        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pumpAndSettle();

        expect(find.text('Texto do segundo capítulo.'), findsNothing);
        expect(find.text(verses.last), findsOneWidget);
        expect(
          tester.getRect(find.text(verses.last)).overlaps(tester.getRect(list)),
          isTrue,
        );

        if (readingMode) {
          await tester.fling(list, const Offset(-500, 0), 1000);
        } else {
          expect(find.text('Gênesis 1'), findsOneWidget);
          await tester.tap(find.byIcon(Icons.chevron_right));
        }
        await tester.pumpAndSettle();
        expect(find.text('Texto do segundo capítulo.'), findsOneWidget);
      },
      timeout: const Timeout(Duration(minutes: 1)),
    );
  }
}
