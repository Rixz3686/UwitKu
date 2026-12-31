import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_shell.dart';
import 'state/app_controller.dart';
import 'theme/uwitku_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final savedTheme = prefs.getString('uwitku-theme') == 'dark' ? ThemeMode.dark : ThemeMode.light;
  final controller = AppController(initialThemeMode: savedTheme, initialPrefs: prefs)..init();
  runApp(UwitKuApp(controller: controller));
}

class UwitKuApp extends StatefulWidget {
  final AppController? controller;
  const UwitKuApp({super.key, this.controller});

  @override
  State<UwitKuApp> createState() => _UwitKuAppState();
}

class _UwitKuAppState extends State<UwitKuApp> {
  late final AppController _controller;
  late final ThemeData _lightTheme = buildUwitKuTheme(Brightness.light);
  late final ThemeData _darkTheme = buildUwitKuTheme(Brightness.dark);

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? (AppController()..init());
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => MaterialApp(
        title: 'UwitKu',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const _UwitKuScrollBehavior(),
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: _controller.themeMode,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final scale = mq.size.width < 600 ? 0.90 : 0.93;
          return MediaQuery(
            data: mq.copyWith(textScaler: TextScaler.linear(scale)),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: HomeShell(controller: _controller),
      ),
    );
  }
}

class _UwitKuScrollBehavior extends MaterialScrollBehavior {
  const _UwitKuScrollBehavior();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    // Skip auto-scrollbar when no controller is attached; prevents PrimaryScrollController
    // assertion on Web/Desktop for horizontal and nested scrollables.
    if (details.controller == null) return child;
    return super.buildScrollbar(context, child, details);
  }
}
