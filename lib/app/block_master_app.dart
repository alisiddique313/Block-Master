// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/theme/block_theme.dart';
import '../features/gameplay/game_screen.dart';
import '../features/splash/splash_screen.dart';

class BlockMasterApp extends StatelessWidget {
  const BlockMasterApp({super.key, this.showSplash = true});

  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    final theme = buildBlockMasterTheme();
    return MaterialApp(
      title: 'Block Master',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: theme,
      darkTheme: theme,
      home: showSplash ? const SplashGate() : const GameScreen(),
    );
  }
}
