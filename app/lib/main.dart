import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/settings.dart';
import 'services/storage.dart';
import 'store.dart';
import 'theme.dart';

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
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: 'Диктофон',
        debugShowCheckedModeBanner: false,
        theme: buildGlassTheme(),
        home: store.settings.onboardingSeen ? const HomeShell() : const OnboardingScreen(),
      ),
    );
  }
}
