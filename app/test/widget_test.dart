import 'package:airec/format.dart';
import 'package:airec/main.dart';
import 'package:airec/services/llm.dart';
import 'package:airec/services/settings.dart';
import 'package:airec/services/storage_memory.dart' as mem;
import 'package:airec/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('format helpers', () {
    expect(timecode(75.3), '01:15');
    expect(timecode(3665), '1:01:05');
    expect(durationLabel(40), '40 с');
    expect(durationLabel(1020), '17 мин');
    expect(durationLong(86), '1 мин 26 с');
    expect(dateFromRecorderName('20261121161707'), DateTime(2026, 11, 21, 16, 17, 7));
  });

  test('LlmClient.parseJson strips think tags and markdown', () {
    final parsed = LlmClient.parseJson('<think>hmm</think>\n```json\n{"title":"Тест"}\n```');
    expect(parsed['title'], 'Тест');
  });

  testWidgets('first launch shows onboarding and leads into recordings', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = await Settings.load();
    final store = RecordingStore(settings, await mem.open());
    await store.init();

    await tester.pumpWidget(App(store: store));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Пропустить'), findsOneWidget);
    await tester.tap(find.text('Пропустить'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Подготовка доклада к совету Сколково'), findsOneWidget);
    expect(find.text('Закупка партии диктофонов AIREC'), findsOneWidget);

    await tester.tap(find.text('Подготовка доклада к совету Сколково'));
    await tester.pumpAndSettle();

    expect(find.text('Текст'), findsOneWidget);
    expect(find.text('Кратко'), findsOneWidget);
    expect(find.text('Протокол'), findsOneWidget);
  });
}
