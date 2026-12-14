import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'community/auth.dart';
import 'core/appearance.dart';
import 'core/i18n.dart';
import 'core/theme.dart';
import 'data/saved.dart';
import 'firebase_options.dart';
import 'update/updater.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([I18n.init(), Saved.init(), Appearance.init(), Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)]);
  Auth.init();
  runApp(const PathikApp());
}

class PathikApp extends StatefulWidget {
  const PathikApp({super.key});
  @override
  State<PathikApp> createState() => _PathikAppState();
}

class _PathikAppState extends State<PathikApp> {
  @override
  void initState() {
    super.initState();
    // Quietly look for a newer GitHub release a few seconds after start-up.
    Future.delayed(const Duration(seconds: 4), () => Updater.checkOnLaunch(rootKey));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([I18n.lang, Appearance.changes]),
        builder: (_, _) {
          final b = Appearance.brightness;
          final theme = buildTheme(b); // also switches the C.* palette
          return MaterialApp.router(
            key: ValueKey('${I18n.lang.value}-${b.name}'), // rebuild every page when language or theme changes
            title: 'পথিক',
            debugShowCheckedModeBanner: false,
            theme: theme,
            routerConfig: router,
          );
        },
      );
}
