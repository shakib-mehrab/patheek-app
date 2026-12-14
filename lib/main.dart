import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'core/i18n.dart';
import 'core/theme.dart';
import 'data/saved.dart';
import 'update/updater.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([I18n.init(), Saved.init()]);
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
  Widget build(BuildContext context) => ValueListenableBuilder<Lang>(
        valueListenable: I18n.lang,
        builder: (_, lang, _) => MaterialApp.router(
          key: ValueKey(lang), // rebuild every page when the language changes
          title: 'পথিক',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          routerConfig: router,
        ),
      );
}
