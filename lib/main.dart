import 'package:flutter/material.dart';

import 'services/library_store.dart';
import 'services/player_controller.dart';
import 'services/youtube_service.dart';
import 'ui/home_shell.dart';
import 'ui/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final library = LibraryStore();
  await library.load();
  final youtube = YouTubeService();
  final player = PlayerController(youtube, library);
  await player.init();

  runApp(SonoraApp(library: library, player: player, youtube: youtube));
}

class SonoraApp extends StatefulWidget {
  final LibraryStore library;
  final PlayerController player;
  final YouTubeService youtube;

  const SonoraApp({
    super.key,
    required this.library,
    required this.player,
    required this.youtube,
  });

  @override
  State<SonoraApp> createState() => _SonoraAppState();
}

class _SonoraAppState extends State<SonoraApp> {
  late bool _showOnboarding;

  @override
  void initState() {
    super.initState();
    _showOnboarding =
        widget.library.settings['has_completed_onboarding'] != true;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sonora',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFA243C),
          surface: Color(0xFF1C1C1E),
        ),
      ),
      home: _showOnboarding
          ? OnboardingScreen(
              library: widget.library,
              onComplete: () => setState(() => _showOnboarding = false),
            )
          : HomeShell(
              library: widget.library,
              player: widget.player,
              youtube: widget.youtube,
            ),
    );
  }
}
