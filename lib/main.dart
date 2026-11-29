import 'package:animated_theme_switcher_plus/animated_theme_switcher_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:nexar_app/components/design_system.dart';
import 'package:nexar_app/screens/home_screen.dart';
import 'package:nexar_app/services/audio_handler.dart';
import 'package:nexar_app/services/providers.dart';
import 'package:nexar_app/themes/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  final player = Player();
  final handler = await NexarAudioHandler.init(player);

  runApp(
    ProviderScope(
      overrides: [
        playerProvider.overrideWithValue(player),
        audioHandlerProvider.overrideWithValue(handler),
      ],
      child: ThemeProvider(
        initTheme: buildAppTheme(LiquidGlassDesign()),
        duration: const Duration(milliseconds: 699),
        builder: (context, theme) {
          return MaterialApp(
            title: 'Nexar',
            debugShowCheckedModeBanner: false,
            theme: theme,
            home: const HomeScreen(),
          );
        },
      ),
    ),
  );
}