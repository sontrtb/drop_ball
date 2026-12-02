import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/constants/game_constants.dart';
import 'core/services/ad_service.dart';
import 'core/services/sound_service.dart';
import 'core/services/storage_service.dart';
import 'game/drop_ball_game.dart';
import 'ui/overlays/game_over_overlay.dart';
import 'ui/overlays/home_overlay.dart';
import 'ui/overlays/hud_overlay.dart';
import 'ui/overlays/pause_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  final storageService = StorageService();
  await storageService.init();
  final soundService = SoundService(storageService);
  await soundService.init();
  final adService = AdService();
  unawaited(adService.init());

  runApp(
    DropBallApp(
      storageService: storageService,
      soundService: soundService,
      adService: adService,
    ),
  );
}

class DropBallApp extends StatefulWidget {
  const DropBallApp({
    super.key,
    required this.storageService,
    required this.soundService,
    this.adService,
  });

  final StorageService storageService;
  final SoundService soundService;
  final AdService? adService;

  @override
  State<DropBallApp> createState() => _DropBallAppState();
}

class _DropBallAppState extends State<DropBallApp> {
  late final DropBallGame _game;

  @override
  void initState() {
    super.initState();
    _game = DropBallGame(
      storageService: widget.storageService,
      soundService: widget.soundService,
      adService: widget.adService,
    );
  }

  @override
  void dispose() {
    widget.adService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DROP BALL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: GameConstants.backgroundTop,
        textTheme: ThemeData.dark(
          useMaterial3: true,
        ).textTheme.apply(fontFamily: GameConstants.fontFamily),
      ),
      home: Scaffold(
        body: GameWidget<DropBallGame>(
          game: _game,
          initialActiveOverlays: const [GameConstants.homeOverlay],
          overlayBuilderMap: {
            GameConstants.homeOverlay: (context, game) =>
                HomeOverlay(game: game),
            GameConstants.hudOverlay: (context, game) =>
                HudOverlay(game: game),
            GameConstants.pauseOverlay: (context, game) =>
                PauseOverlay(game: game),
            GameConstants.gameOverOverlay: (context, game) =>
                GameOverOverlay(game: game),
          },
        ),
      ),
    );
  }
}
