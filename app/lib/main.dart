import 'package:material_ui/material_ui.dart';

import 'screens/list_screen.dart';
import 'services/settings.dart';
import 'services/storage.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await Settings.load();
  final store = RecordingStore(settings, await RecordingStorage.open());
  await store.init();
  runApp(App(store: store));
}

/// Доступ к хранилищу записей из любого экрана: `StoreScope.of(context)`.
class StoreScope extends InheritedNotifier<RecordingStore> {
  const StoreScope({super.key, required RecordingStore store, required super.child}) : super(notifier: store);

  static RecordingStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

class App extends StatelessWidget {
  const App({super.key, required this.store});
  final RecordingStore store;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) {
      final base = ThemeData(
        brightness: b,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFD9382C), brightness: b),
      );
      return base.copyWith(
        appBarTheme: const AppBarTheme(centerTitle: false),
        listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 20)),
      );
    }

    return StoreScope(
      store: store,
      child: MaterialApp(
        title: 'Диктофон',
        debugShowCheckedModeBanner: false,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        home: const ListScreen(),
      ),
    );
  }
}
