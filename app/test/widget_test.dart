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
    expect(dateFromRecorderName('20261121161707'), DateTime(2026, 11, 21, 16, 17, 7));
  });

  test('LlmClient.parseJson strips think tags and markdown', () {
    final parsed = LlmClient.parseJson('<think>hmm</think>\n```json\n{"title":"Тест"}\n```');
    expect(parsed['title'], 'Тест');
  });

  testWidgets('app opens with demo recordings and navigates to recording tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = await Settings.load();
    final store = RecordingStore(settings, await mem.open());
    await store.init();

    await tester.pumpWidget(App(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Переезд сервиса и пилот'), findsOneWidget);
    expect(find.text('Закупка партии диктофонов AIREC'), findsOneWidget);

    await tester.tap(find.text('Переезд сервиса и пилот'));
    await tester.pumpAndSettle();

    expect(find.text('Текст'), findsOneWidget);
    expect(find.text('Кратко'), findsOneWidget);
    expect(find.text('Протокол'), findsOneWidget);
  });
}
