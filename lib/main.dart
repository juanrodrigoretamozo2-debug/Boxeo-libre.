
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoxeoLibreApp());
}

const green = Color(0xFF35E66B);
const dark = Color(0xFF080B0A);
const panel = Color(0xFF111A17);
const red = Color(0xFFE53935);
const blue = Color(0xFF2196F3);

enum GameMode { home, fight, gym, training, history, settings }

class GymStation {
  final String name;
  final String description;
  final String objective;
  final IconData icon;
  final int duration;
  final List<String> moves;

  const GymStation({
    required this.name,
    required this.description,
    required this.objective,
    required this.icon,
    required this.duration,
    required this.moves,
  });
}

const stations = <GymStation>[
  GymStation(
    name: 'Saco pesado',
    description: 'Potencia, técnica y coordinación de golpes.',
    objective: 'Golpea con técnica y vuelve a la guardia.',
    icon: Icons.sports_mma,
    duration: 60,
    moves: ['JAB', 'CROSS', 'HOOK'],
  ),
  GymStation(
    name: 'Pera rápida',
    description: 'Velocidad de manos, ritmo y reflejos.',
    objective: 'Movimientos rápidos y controlados.',
    icon: Icons.speed,
    duration: 60,
    moves: ['JAB', 'CROSS'],
  ),
  GymStation(
    name: 'Cuerda',
    description: 'Resistencia cardiovascular y coordinación.',
    objective: 'Mantén el ritmo y mueve el cuerpo.',
    icon: Icons.directions_run,
    duration: 90,
    moves: ['PASOS', 'RITMO'],
  ),
  GymStation(
    name: 'Boxeo de sombra',
    description: 'Técnica individual frente al espejo.',
    objective: 'Combina golpes, guardia y desplazamientos.',
    icon: Icons.person,
    duration: 90,
    moves: ['JAB', 'CROSS', 'HOOK', 'ESQUIVA'],
  ),
  GymStation(
    name: 'Manoplas',
    description: 'Precisión, distancia y reacción.',
    objective: 'Golpea cuando aparece el objetivo.',
    icon: Icons.pan_tool,
    duration: 60,
    moves: ['JAB', 'CROSS'],
  ),
  GymStation(
    name: 'Defensa y esquives',
    description: 'Guardia, cintura y movimiento defensivo.',
    objective: 'Defiende y evita los ataques.',
    icon: Icons.shield,
    duration: 60,
    moves: ['GUARDIA', 'ESQUIVA'],
  ),
  GymStation(
    name: 'Velocidad de manos',
    description: 'Rapidez de ejecución y recuperación.',
    objective: 'Golpea y vuelve rápidamente a la guardia.',
    icon: Icons.flash_on,
    duration: 60,
    moves: ['JAB', 'CROSS'],
  ),
  GymStation(
    name: 'Fuerza de piernas',
    description: 'Estabilidad, desplazamiento y postura.',
    objective: 'Mantén la base y cambia de posición.',
    icon: Icons.fitness_center,
    duration: 90,
    moves: ['PASOS', 'ESQUIVA'],
  ),
  GymStation(
    name: 'Abdominales y core',
    description: 'Control del tronco y estabilidad.',
    objective: 'Trabaja de forma controlada.',
    icon: Icons.accessibility_new,
    duration: 60,
    moves: ['CORE', 'POSTURA'],
  ),
  GymStation(
    name: 'Cardio boxeo',
    description: 'Ritmo, desplazamiento y resistencia.',
    objective: 'Combina pasos y golpes sin perder técnica.',
    icon: Icons.favorite,
    duration: 90,
    moves: ['JAB', 'PASOS', 'CROSS'],
  ),
  GymStation(
    name: 'Coordinación',
    description: 'Sincronización de brazos y piernas.',
    objective: 'Coordina los movimientos con precisión.',
    icon: Icons.sync,
    duration: 60,
    moves: ['JAB', 'ESQUIVA', 'PASOS'],
  ),
  GymStation(
    name: 'Resistencia de combate',
    description: 'Trabajo por intervalos y recuperación.',
    objective: 'Mantén una técnica estable.',
    icon: Icons.timer,
    duration: 120,
    moves: ['JAB', 'CROSS', 'GUARDIA'],
  ),
  GymStation(
    name: 'Trabajo de guardia',
    description: 'Defensa, posición de manos y protección.',
    objective: 'Mantén la guardia correctamente.',
    icon: Icons.security,
    duration: 60,
    moves: ['GUARDIA', 'ESQUIVA'],
  ),
  GymStation(
    name: 'Entrenamiento libre',
    description: 'Elige tu propio ritmo y combinación.',
    objective: 'Entrena todos los movimientos.',
    icon: Icons.sports,
    duration: 120,
    moves: ['JAB', 'CROSS', 'HOOK', 'UPPER', 'GUARDIA'],
  ),
];

class BoxeoLibreApp extends StatelessWidget {
  const BoxeoLibreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Boxeo Libre 7.0 Deluxe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const BoxeoLibreHome(),
    );
  }
}

class BoxeoLibreHome extends StatefulWidget {
  const BoxeoLibreHome({super.key});

  @override
  State<BoxeoLibreHome> createState() => _BoxeoLibreHomeState();
}

class _BoxeoLibreHomeState extends State<BoxeoLibreHome>
    with WidgetsBindingObserver {
  CameraController? camera;
  PoseDetector? detector;
  FlutterTts? tts;

  Pose? pose;
  Size? imageSize;
  InputImageRotation rotation = InputImageRotation.rotation0deg;

  GameMode mode = GameMode.home;
  int stationIndex = 0;

  bool cameraReady = false;
  bool processing = false;
  bool training = false;
  bool showSkeleton = true;
  bool mirror = true;
  bool voice = true;
  bool aiEnabled = true;
  bool bodyControl = true;
  bool paused = false;
  bool roundRunning = false;

  int score = 0;
  int combo = 0;
  int bestCombo = 0;
  int level = 1;
  int round = 1;
  int energy = 100;
  int opponentHealth = 100;
  int trainingSeconds = 0;
  int roundSeconds = 180;
  int victories = 0;
  int punches = 0;
  int dodges = 0;
  int guards = 0;

  String status = 'Preparando cámara';
  String coach = 'Coloca el cuerpo completo dentro del encuadre';
  String lastMove = '—';

  DateTime lastFrame = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime lastMoveAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime lastGestureAt = DateTime.fromMillisecondsSinceEpoch(0);

  double lastLeftX = 0;
  double lastLeftY = 0;
  double lastRightX = 0;
  double lastRightY = 0;

  Timer? workoutTimer;
  Timer? roundTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    initDetector();
    initTts();
    initCamera();
  }

  void initDetector() {
    detector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.base,
      ),
    );
  }

  Future<void> initTts() async {
    tts = FlutterTts();
    await tts!.setLanguage('es-ES');
    await tts!.setSpeechRate(0.45);
    await tts!.setVolume(1);
    await tts!.setPitch(1);
  }

  Future<void> speak(String text) async {
    if (!voice) return;
    try {
      await tts?.stop();
      await tts?.speak(text);
    } catch (_) {}
  }

  Future<void> initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => status = 'No se encontró cámara');
        return;
      }

      CameraDescription selected = cameras.first;
      for (final c in cameras) {
        if (c.lensDirection == CameraLensDirection.front) {
          selected = c;
          break;
        }
      }

      final controller = CameraController(
        selected,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await controller.initialize();
      camera = controller;

      rotation =
          InputImageRotationValue.fromRawValue(selected.sensorOrientation) ??
              InputImageRotation.rotation0deg;

      await controller.startImageStream(onCameraImage);

      if (!mounted) return;
      setState(() {
        cameraReady = true;
        status = 'Cámara activa';
        coach = 'Ponte frente a la cámara';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        cameraReady = false;
        status = 'Cámara no disponible';
        coach = 'Comprueba los permisos de cámara';
      });
    }
  }

  void onCameraImage(CameraImage image) async {
    if (processing || detector == null) return;

    final now = DateTime.now();
    if (now.difference(lastFrame).inMilliseconds < 65) return;
    lastFrame = now;
    processing = true;

    try {
      final bytes = convertYuv420ToNv21(image);

      final input = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.width,
        ),
      );

      final poses = await detector!.processImage(input);
      if (!mounted) return;

      if (poses.isEmpty) {
        setState(() {
          pose = null;
          status = 'Buscando cuerpo';
          coach = 'Aléjate y muestra cabeza, manos y piernas';
        });
        return;
      }

      final found = poses.first;

      setState(() {
        pose = found;
        imageSize = Size(image.width.toDouble(), image.height.toDouble());
        status = 'Cuerpo detectado';
        coach = training
            ? '¡Bien! Sigue los movimientos'
            : 'Cuerpo detectado. Puedes comenzar';
      });

      if (bodyControl && training && !paused) {
        detectMove(found);
      }
    } catch (_) {
      // Los frames inválidos se descartan para mantener el flujo.
    } finally {
      processing = false;
    }
  }

  Uint8List convertYuv420ToNv21(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final y = image.planes[0];
    final u = image.planes[1];
    final v = image.planes[2];

    final output = Uint8List(width * height + width * height ~/ 2);
    var index = 0;

    for (var row = 0; row < height; row++) {
      final start = row * y.bytesPerRow;
      for (var col = 0; col < width; col++) {
        output[index++] = y.bytes[start + col];
      }
    }

    for (var row = 0; row < height ~/ 2; row++) {
      for (var col = 0; col < width ~/ 2; col++) {
        final ui = row * u.bytesPerRow + col * (u.bytesPerPixel ?? 1);
        final vi = row * v.bytesPerRow + col * (v.bytesPerPixel ?? 1);
        output[index++] = v.bytes[vi];
        output[index++] = u.bytes[ui];
      }
    }
    return output;
  }

  double distance(PoseLandmark a, PoseLandmark b) {
    return math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));
  }

  void detectMove(Pose p) {
    final lw = p.landmarks[PoseLandmarkType.leftWrist];
    final rw = p.landmarks[PoseLandmarkType.rightWrist];
    final le = p.landmarks[PoseLandmarkType.leftElbow];
    final re = p.landmarks[PoseLandmarkType.rightElbow];
    final ls = p.landmarks[PoseLandmarkType.leftShoulder];
    final rs = p.landmarks[PoseLandmarkType.rightShoulder];
    final lh = p.landmarks[PoseLandmarkType.leftHip];
    final rh = p.landmarks[PoseLandmarkType.rightHip];
    final nose = p.landmarks[PoseLandmarkType.nose];

    if (lw == null || rw == null || le == null || re == null ||
        ls == null || rs == null || lh == null || rh == null || nose == null) {
      return;
    }

    final now = DateTime.now();
    if (now.difference(lastGestureAt).inMilliseconds < 260) return;

    final shoulderWidth = math.max(distance(ls, rs), 1.0);
    final leftArm = distance(lw, ls);
    final rightArm = distance(rw, rs);

    final leftExtended = distance(lw, le) > shoulderWidth * 0.75 &&
        distance(le, ls) > shoulderWidth * 0.35;

    final rightExtended = distance(rw, re) > shoulderWidth * 0.75 &&
        distance(re, rs) > shoulderWidth * 0.35;

    final leftPunch = leftExtended && lw.y < ls.y + shoulderWidth * 0.45;
    final rightPunch = rightExtended && rw.y < rs.y + shoulderWidth * 0.45;

    final guard = lw.y < nose.y + shoulderWidth * 0.75 &&
        rw.y < nose.y + shoulderWidth * 0.75 &&
        leftArm < shoulderWidth * 1.2 &&
        rightArm < shoulderWidth * 1.2;

    final torsoY = (ls.y + rs.y) / 2;
    final hipY = (lh.y + rh.y) / 2;
    final dodge = (hipY - torsoY) > shoulderWidth * 1.25;

    final movedSideways = (lw.x - lastLeftX).abs() > shoulderWidth * 0.7 ||
        (rw.x - lastRightX).abs() > shoulderWidth * 0.7;

    lastLeftX = lw.x;
    lastLeftY = lw.y;
    lastRightX = rw.x;
    lastRightY = rw.y;

    if (leftPunch && rightPunch) {
      registerMove('COMBO', '¡Combinación detectada!', 15);
    } else if (leftPunch) {
      registerMove('JAB', '¡Jab detectado!', 10);
    } else if (rightPunch) {
      registerMove('CROSS', '¡Cross detectado!', 12);
    } else if (guard) {
      registerMove('GUARDIA', '¡Buena guardia!', 5);
    } else if (dodge) {
      registerMove('ESQUIVA', '¡Esquiva detectada!', 10);
    } else if (movedSideways) {
      registerMove('DESPLAZAMIENTO', '¡Buen desplazamiento!', 5);
    }
  }

  void registerMove(String move, String message, int points) {
    if (lastMove == move) return;

    final now = DateTime.now();
    if (now.difference(lastMoveAt).inMilliseconds < 420) return;

    lastMoveAt = now;
    lastGestureAt = now;

    setState(() {
      lastMove = move;
      score += points;
      combo++;
      bestCombo = math.max(bestCombo, combo);
      energy = math.max(0, energy - 1);
      if (move == 'GUARDIA') guards++;
      if (move == 'ESQUIVA') dodges++;
      if (move == 'JAB' || move == 'CROSS' || move == 'COMBO') punches++;
      if (score >= level * 250) level++;
      coach = message;

      if (mode == GameMode.fight && roundRunning) {
        opponentHealth = math.max(0, opponentHealth - points);
        if (opponentHealth == 0) {
          victories++;
          score += 100;
          opponentHealth = 100;
          coach = '¡Victoria! Rival derrotado';
          roundRunning = false;
        }
      }
    });

    speak(message);
  }

  void startTraining() {
    if (pose == null || !cameraReady) {
      setState(() => coach = 'Primero necesitamos detectar tu cuerpo');
      speak('Colócate frente a la cámara');
      return;
    }

    setState(() {
      training = true;
      paused = false;
      combo = 0;
      score = 0;
      energy = 100;
      coach = '¡Vamos! Jab, cross, guardia y esquiva';
      lastMove = '';
    });

    workoutTimer?.cancel();
    trainingSeconds = stations[stationIndex].duration;

    workoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || paused || !training) return;

      setState(() {
        trainingSeconds--;
        energy = math.max(0, energy - 1);
        if (trainingSeconds <= 0) {
          training = false;
          timer.cancel();
          score += 50;
          coach = '¡Entrenamiento completado! +50 puntos';
        }
      });
    });

    speak('Comienza el entrenamiento');
  }

  void stopTraining() {
    workoutTimer?.cancel();
    setState(() {
      training = false;
      paused = true;
      coach = 'Entrenamiento pausado';
    });
    speak('Entrenamiento pausado');
  }

  void startFight() {
    setState(() {
      mode = GameMode.fight;
      round = 1;
      opponentHealth = 100;
      roundSeconds = 180;
      roundRunning = true;
      coach = '¡Comienza el combate!';
    });

    roundTimer?.cancel();
    roundTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || !roundRunning) return;
      setState(() {
        roundSeconds--;
        if (roundSeconds <= 0) {
          roundRunning = false;
          timer.cancel();
          coach = 'Fin del round. Descansa.';
        }
      });
    });
    speak('Comienza el combate');
  }

  void nextRound() {
    setState(() {
      round++;
      roundSeconds = 180;
      opponentHealth = 100;
      roundRunning = true;
      energy = math.min(100, energy + 25);
      coach = '¡Round $round! Prepárate';
    });
    speak('Round $round');
  }

  void touchMove(String move) {
    if (move == 'JAB' || move == 'CROSS' || move == 'HOOK' ||
        move == 'UPPER' || move == 'COMBO') {
      registerMove(move, '$move ejecutado con mando táctil', 10);
    } else if (move == 'GUARDIA') {
      registerMove(move, 'Guardia activada', 5);
    } else if (move == 'ESQUIVA') {
      registerMove(move, 'Esquiva ejecutada', 10);
    } else {
      registerMove(move, 'Movimiento ejecutado', 5);
    }
  }

  void resetProgress() {
    setState(() {
      score = 0;
      combo = 0;
      bestCombo = 0;
      level = 1;
      energy = 100;
      round = 1;
      punches = 0;
      guards = 0;
      dodges = 0;
      victories = 0;
      opponentHealth = 100;
      coach = 'Progreso reiniciado';
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      camera?.dispose();
      camera = null;
      cameraReady = false;
      processing = false;
    } else if (state == AppLifecycleState.resumed) {
      initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    workoutTimer?.cancel();
    roundTimer?.cancel();
    camera?.dispose();
    detector?.close();
    tts?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            header(),
            navigation(),
            Expanded(child: buildPage()),
          ],
        ),
      ),
    );
  }

  Widget header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: panel,
        border: Border(bottom: BorderSide(color: green, width: 1.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.sports_mma, color: green, size: 32),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BOXEO LIBRE 7.0 DELUXE',
                  style: TextStyle(
                    color: green,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text('COMBATE • GYM • DETECCIÓN CORPORAL',
                    style: TextStyle(fontSize: 10, color: Colors.white70)),
              ],
            ),
          ),
          Column(
            children: [
              Text('$score', style: const TextStyle(color: green, fontSize: 23,
                  fontWeight: FontWeight.bold)),
              const Text('PUNTOS', style: TextStyle(fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }

  Widget navigation() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          navButton('INICIO', Icons.home, GameMode.home),
          navButton('COMBATE', Icons.sports_mma, GameMode.fight),
          navButton('GIMNASIO', Icons.fitness_center, GameMode.gym),
          navButton('ENTRENAR', Icons.sports, GameMode.training),
          navButton('HISTORIA', Icons.emoji_events, GameMode.history),
          navButton('AJUSTES', Icons.settings, GameMode.settings),
        ],
      ),
    );
  }

  Widget navButton(String text, IconData icon, GameMode target) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: FilledButton.tonalIcon(
        onPressed: () => setState(() => mode = target),
        icon: Icon(icon, size: 16),
        label: Text(text, style: const TextStyle(fontSize: 10)),
        style: FilledButton.styleFrom(
          backgroundColor: mode == target ? green : panel,
          foregroundColor: mode == target ? Colors.black : Colors.white,
        ),
      ),
    );
  }

  Widget buildPage() {
    switch (mode) {
      case GameMode.home:
        return homePage();
      case GameMode.fight:
        return fightPage();
      case GameMode.gym:
        return gymPage();
      case GameMode.training:
        return trainingPage();
      case GameMode.history:
        return historyPage();
      case GameMode.settings:
        return settingsPage();
    }
  }

  Widget homePage() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        arenaCard(),
        const SizedBox(height: 12),
        statsGrid(),
        const SizedBox(height: 12),
        sectionTitle('CENTRO DE ENTRENAMIENTO'),
        modeCard('COMBATE', 'Entrena contra un rival virtual',
            Icons.sports_mma, () => startFight()),
        modeCard('GIMNASIO', '14 estaciones de entrenamiento',
            Icons.fitness_center, () => setState(() => mode = GameMode.gym)),
        modeCard('DETECCIÓN CORPORAL', 'Cámara, esqueleto y seguimiento',
            Icons.accessibility_new, () => setState(() => mode = GameMode.training)),
        coachCard(),
      ],
    );
  }

  Widget arenaCard() {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: green),
        gradient: const LinearGradient(
          colors: [Color(0xFF182921), Color(0xFF080B0A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: ArenaPainter())),
          const Positioned(
            top: 14,
            left: 14,
            child: Text('DELUXE ARENA',
                style: TextStyle(color: green, fontWeight: FontWeight.bold)),
          ),
          Positioned(
            bottom: 12,
            left: 12,
            right: 12,
            child: Row(
              children: [
                const Expanded(
                  child: Text('BOXEO LIBRE 7.0',
                      style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
                ),
                FilledButton(
                  onPressed: startFight,
                  style: FilledButton.styleFrom(backgroundColor: green,
                      foregroundColor: Colors.black),
                  child: const Text('ENTRAR AL RING'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget statsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      childAspectRatio: 1.4,
      children: [
        statCard('NIVEL', '$level', Icons.trending_up),
        statCard('COMBO', '$bestCombo', Icons.flash_on),
        statCard('ENERGÍA', '$energy%', Icons.favorite),
        statCard('GOLPES', '$punches', Icons.sports_mma),
        statCard('ESQUIVES', '$dodges', Icons.shield),
        statCard('VICTORIAS', '$victories', Icons.emoji_events),
      ],
    );
  }

  Widget statCard(String label, String value, IconData icon) {
    return Card(
      color: panel,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: green, size: 19),
          Text(value, style: const TextStyle(color: green,
              fontWeight: FontWeight.bold, fontSize: 20)),
          Text(label, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  Widget fightPage() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        sectionTitle('COMBATE DELUXE'),
        SizedBox(height: 240, child: CustomPaint(painter: FightPainter(
          playerGuard: lastMove == 'GUARDIA',
          playerDodge: lastMove == 'ESQUIVA',
          playerMove: lastMove,
          enemyHealth: opponentHealth,
        ))),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: statCard('ROUND', '$round', Icons.timer)),
            Expanded(child: statCard('TIEMPO',
                '${roundSeconds ~/ 60}:${(roundSeconds % 60).toString().padLeft(2, '0')}',
                Icons.hourglass_bottom)),
            Expanded(child: statCard('RIVAL', '$opponentHealth%', Icons.favorite)),
          ],
        ),
        coachCard(),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            controlButton('JAB', Icons.sports_mma),
            controlButton('CROSS', Icons.sports_mma),
            controlButton('HOOK', Icons.bolt),
            controlButton('UPPER', Icons.arrow_upward),
            controlButton('GUARDIA', Icons.shield),
            controlButton('ESQUIVA', Icons.swap_horiz),
            controlButton('COMBO', Icons.flash_on),
          ],
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: startFight,
          child: const Text('NUEVO COMBATE'),
        ),
        OutlinedButton(
          onPressed: nextRound,
          child: const Text('SIGUIENTE ROUND'),
        ),
      ],
    );
  }

  Widget controlButton(String move, IconData icon) {
    return SizedBox(
      width: 105,
      child: FilledButton.tonalIcon(
        onPressed: () => touchMove(move),
        icon: Icon(icon, size: 16),
        label: Text(move, style: const TextStyle(fontSize: 11)),
      ),
    );
  }

  Widget gymPage() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        sectionTitle('GYM COMPLETO DELUXE'),
        const Text('Selecciona una estación y comienza tu rutina.',
            style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stations.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.18,
          ),
          itemBuilder: (context, index) {
            final s = stations[index];
            final selected = stationIndex == index;
            return InkWell(
              onTap: () => setState(() => stationIndex = index),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFF1C3C29) : panel,
                  border: Border.all(color: selected ? green : Colors.white12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(s.icon, color: green, size: 27),
                    const SizedBox(height: 7),
                    Text(s.name, style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 4),
                    Expanded(child: Text(s.description,
                        style: const TextStyle(fontSize: 11, color: Colors.white70))),
                    Text('${s.duration} SEG',
                        style: const TextStyle(color: green, fontSize: 11)),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () {
            setState(() => mode = GameMode.training);
            startTraining();
          },
          icon: const Icon(Icons.play_arrow),
          label: Text('INICIAR ${stations[stationIndex].name.toUpperCase()}'),
          style: FilledButton.styleFrom(backgroundColor: green,
              foregroundColor: Colors.black),
        ),
      ],
    );
  }

  Widget trainingPage() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        sectionTitle('ENTRENAMIENTO CORPORAL'),
        cameraPanel(),
        const SizedBox(height: 12),
        coachCard(),
        Row(
          children: [
            Expanded(child: statCard('TIEMPO', '$trainingSeconds s', Icons.timer)),
            Expanded(child: statCard('ENERGÍA', '$energy%', Icons.favorite)),
            Expanded(child: statCard('COMBO', '$combo', Icons.flash_on)),
          ],
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          value: bodyControl,
          activeColor: green,
          title: const Text('Control por movimientos corporales'),
          subtitle: const Text('Reconocimiento mediante ML Kit'),
          onChanged: (v) => setState(() => bodyControl = v),
        ),
        SwitchListTile(
          value: showSkeleton,
          activeColor: green,
          title: const Text('Mostrar esqueleto detectado'),
          onChanged: (v) => setState(() => showSkeleton = v),
        ),
        FilledButton.icon(
          onPressed: training ? stopTraining : startTraining,
          icon: Icon(training ? Icons.pause : Icons.play_arrow),
          label: Text(training ? 'PAUSAR' : 'COMENZAR ENTRENAMIENTO'),
          style: FilledButton.styleFrom(backgroundColor: green,
              foregroundColor: Colors.black),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          children: [
            controlButton('JAB', Icons.sports_mma),
            controlButton('CROSS', Icons.sports_mma),
            controlButton('GUARDIA', Icons.shield),
            controlButton('ESQUIVA', Icons.swap_horiz),
          ],
        ),
      ],
    );
  }

  Widget cameraPanel() {
    if (!cameraReady || camera == null) {
      return Container(
        height: 230,
        decoration: BoxDecoration(color: panel,
            borderRadius: BorderRadius.circular(15)),
        child: Center(child: Text(status)),
      );
    }

    final preview = camera!.value.previewSize;
    return Container(
      height: 270,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(15)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (preview != null)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: preview.height,
                height: preview.width,
                child: CameraPreview(camera!),
              ),
            )
          else
            CameraPreview(camera!),
          if (showSkeleton)
            CustomPaint(
              painter: PoseOverlayPainter(
                pose: pose,
                imageSize: imageSize,
                rotation: rotation,
                mirrorX: mirror,
                showSkeleton: showSkeleton,
              ),
            ),
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.black54,
                  borderRadius: BorderRadius.circular(8)),
              child: Text(status, style: const TextStyle(color: green)),
            ),
          ),
        ],
      ),
    );
  }

  Widget historyPage() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        sectionTitle('TU HISTORIA DE BOXEO'),
        statsGrid(),
        coachCard(),
        ListTile(
          leading: const Icon(Icons.sports_mma, color: green),
          title: const Text('Golpes detectados'),
          trailing: Text('$punches'),
        ),
        ListTile(
          leading: const Icon(Icons.shield, color: green),
          title: const Text('Defensas y esquives'),
          trailing: Text('${guards + dodges}'),
        ),
        ListTile(
          leading: const Icon(Icons.emoji_events, color: green),
          title: const Text('Victorias virtuales'),
          trailing: Text('$victories'),
        ),
        ListTile(
          leading: const Icon(Icons.flash_on, color: green),
          title: const Text('Mejor combo'),
          trailing: Text('$bestCombo'),
        ),
        OutlinedButton.icon(
          onPressed: resetProgress,
          icon: const Icon(Icons.restart_alt),
          label: const Text('REINICIAR ESTADÍSTICAS'),
        ),
        const Text('Las estadísticas de esta versión se mantienen durante la sesión.',
            style: TextStyle(fontSize: 11, color: Colors.white54)),
      ],
    );
  }

  Widget settingsPage() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        sectionTitle('AJUSTES DELUXE'),
        SwitchListTile(
          value: voice,
          activeColor: green,
          title: const Text('Entrenador por voz'),
          onChanged: (v) => setState(() => voice = v),
        ),
        SwitchListTile(
          value: showSkeleton,
          activeColor: green,
          title: const Text('Esqueleto corporal'),
          onChanged: (v) => setState(() => showSkeleton = v),
        ),
        SwitchListTile(
          value: mirror,
          activeColor: green,
          title: const Text('Invertir esqueleto horizontal'),
          onChanged: (v) => setState(() => mirror = v),
        ),
        SwitchListTile(
          value: bodyControl,
          activeColor: green,
          title: const Text('Control corporal'),
          onChanged: (v) => setState(() => bodyControl = v),
        ),
        SwitchListTile(
          value: aiEnabled,
          activeColor: green,
          title: const Text('Rival virtual activo'),
          onChanged: (v) => setState(() => aiEnabled = v),
        ),
        ListTile(
          leading: const Icon(Icons.camera_alt, color: green),
          title: const Text('Estado de cámara'),
          subtitle: Text(status),
        ),
        ListTile(
          leading: const Icon(Icons.info, color: green),
          title: const Text('Boxeo Libre 7.0 Deluxe'),
          subtitle: const Text('Versión de prueba para Android'),
        ),
        const Text('Antes de publicar, prueba cámara, orientación, rendimiento y permisos en distintos teléfonos.',
            style: TextStyle(color: Colors.white60, fontSize: 12)),
      ],
    );
  }

  Widget modeCard(String title, String subtitle, IconData icon, VoidCallback onTap) {
    return Card(
      color: panel,
      child: ListTile(
        leading: Icon(icon, color: green, size: 28),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text, style: const TextStyle(
          color: green, fontSize: 18, fontWeight: FontWeight.w900)),
    );
  }

  Widget coachCard() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: green.withOpacity(.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.record_voice_over, color: green, size: 30),
          const SizedBox(width: 10),
          Expanded(child: Text(coach,
              style: const TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }
}

class ArenaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    p.color = const Color(0xFF202D29);
    canvas.drawRect(Rect.fromLTWH(0, size.height * .55, size.width,
        size.height * .45), p);

    p.color = const Color(0xFF6A1520);
    canvas.drawRect(Rect.fromLTWH(size.width * .12, size.height * .36,
        size.width * .76, size.height * .48), p);

    p.color = const Color(0xFFB9C5C0);
    canvas.drawRect(Rect.fromLTWH(size.width * .14, size.height * .40,
        size.width * .72, 4), p);
    canvas.drawRect(Rect.fromLTWH(size.width * .14, size.height * .56,
        size.width * .72, 4), p);
    canvas.drawRect(Rect.fromLTWH(size.width * .14, size.height * .72,
        size.width * .72, 4), p);

    p.color = green;
    canvas.drawRect(Rect.fromLTWH(size.width * .12, size.height * .35,
        size.width * .76, 4), p);
    canvas.drawRect(Rect.fromLTWH(size.width * .12, size.height * .82,
        size.width * .76, 4), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class FightPainter extends CustomPainter {
  FightPainter({
    required this.playerGuard,
    required this.playerDodge,
    required this.playerMove,
    required this.enemyHealth,
  });

  final bool playerGuard;
  final bool playerDodge;
  final String playerMove;
  final int enemyHealth;

  void drawBoxer(Canvas canvas, Offset center, Color color,
      bool guard, bool dodge, bool enemy) {
    final p = Paint()..color = color;
    final scale = dodge ? .85 : 1.0;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(enemy ? -scale : scale, scale);

    p.color = const Color(0xFF15191D);
    canvas.drawRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(-22, 30, 18, 60), const Radius.circular(6)), p);
    canvas.drawRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(6, 30, 18, 60), const Radius.circular(6)), p);

    p.color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(-34, -42, 68, 78), const Radius.circular(20)), p);

    p.color = const Color(0xFFBC8C6A);
    canvas.drawCircle(const Offset(0, -65), 24, p);

    p.color = const Color(0xFF242424);
    canvas.drawArc(const Rect.fromCircle(center: const Offset(0, -70), radius: 24),
        math.pi, math.pi, false, p..style = PaintingStyle.fill);

    p.color = const Color(0xFFBC8C6A);
    p.strokeWidth = 17;
    p.strokeCap = StrokeCap.round;
    p.style = PaintingStyle.stroke;

    if (guard) {
      canvas.drawLine(const Offset(-25, -30), const Offset(-5, -65), p);
      canvas.drawLine(const Offset(25, -30), const Offset(5, -65), p);
    } else {
      canvas.drawLine(const Offset(-25, -30), const Offset(-42, 5), p);
      canvas.drawLine(const Offset(25, -30), const Offset(42, 5), p);
    }

    p.style = PaintingStyle.fill;
    p.color = color;
    canvas.drawCircle(guard ? const Offset(-5, -65) : const Offset(-42, 5), 17, p);
    canvas.drawCircle(guard ? const Offset(5, -65) : const Offset(42, 5), 17, p);

    if (!enemy && (playerMove == 'JAB' || playerMove == 'CROSS')) {
      p.color = const Color(0xFFBC8C6A);
      p.strokeWidth = 18;
      p.style = PaintingStyle.stroke;
      canvas.drawLine(const Offset(25, -30), const Offset(85, -40), p);
      p.style = PaintingStyle.fill;
      p.color = color;
      canvas.drawCircle(const Offset(85, -40), 18, p);
    }

    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();

    p.color = const Color(0xFF111A17);
    canvas.drawRect(Offset.zero & size, p);

    p.color = const Color(0xFF24342C);
    canvas.drawRect(Rect.fromLTWH(0, size.height * .65,
        size.width, size.height * .35), p);

    p.color = const Color(0xFF7A1926);
    canvas.drawRect(Rect.fromLTWH(size.width * .06, size.height * .27,
        size.width * .88, size.height * .55), p);

    p.color = Colors.white70;
    canvas.drawRect(Rect.fromLTWH(size.width * .06, size.height * .40,
        size.width * .88, 3), p);
    canvas.drawRect(Rect.fromLTWH(size.width * .06, size.height * .56,
        size.width * .88, 3), p);

    p.color = green;
    canvas.drawRect(Rect.fromLTWH(size.width * .06, size.height * .27,
        size.width * .88, 3), p);
    canvas.drawRect(Rect.fromLTWH(size.width * .06, size.height * .82,
        size.width * .88, 3), p);

    drawBoxer(canvas, Offset(size.width * .30, size.height * .58),
        green, playerGuard, playerDodge, false);

    drawBoxer(canvas, Offset(size.width * .70, size.height * .58),
        red, false, false, true);

    p.color = Colors.black;
    canvas.drawRect(Rect.fromLTWH(size.width * .12, 8,
        size.width * .76, 12), p);

    p.color = red;
    canvas.drawRect(Rect.fromLTWH(size.width * .12, 8,
        size.width * .76 * enemyHealth / 100, 12), p);
  }

  @override
  bool shouldRepaint(covariant FightPainter oldDelegate) {
    return oldDelegate.playerGuard != playerGuard ||
        oldDelegate.playerDodge != playerDodge ||
        oldDelegate.playerMove != playerMove ||
        oldDelegate.enemyHealth != enemyHealth;
  }
}

class PoseOverlayPainter extends CustomPainter {
  PoseOverlayPainter({
    required this.pose,
    required this.imageSize,
    required this.rotation,
    required this.mirrorX,
    required this.showSkeleton,
  });

  final Pose? pose;
  final Size? imageSize;
  final InputImageRotation rotation;
  final bool mirrorX;
  final bool showSkeleton;

  static const bones = <List<PoseLandmarkType>>[
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
    [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
    [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
    [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
    [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
    [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (!showSkeleton || pose == null || imageSize == null) return;

    final rotated = rotation == InputImageRotation.rotation90deg ||
        rotation == InputImageRotation.rotation270deg;

    final sourceW = rotated ? imageSize!.height : imageSize!.width;
    final sourceH = rotated ? imageSize!.width : imageSize!.height;

    final scale = math.max(size.width / sourceW, size.height / sourceH);
    final offsetX = (size.width - sourceW * scale) / 2;
    final offsetY = (size.height - sourceH * scale) / 2;

    Offset map(PoseLandmark point) {
      final x = point.x * scale + offsetX;
      final y = point.y * scale + offsetY;
      return Offset(mirrorX ? size.width - x : x, y);
    }

    final line = Paint()
      ..color = green
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final pointPaint = Paint()
      ..color = const Color(0xFFFFD54F);

    for (final bone in bones) {
      final a = pose!.landmarks[bone[0]];
      final b = pose!.landmarks[bone[1]];
      if (a == null || b == null) continue;
      if (a.likelihood < .35 || b.likelihood < .35) continue;
      canvas.drawLine(map(a), map(b), line);
    }

    for (final point in pose!.landmarks.values) {
      if (point.likelihood < .35) continue;
      canvas.drawCircle(map(point), 5, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant PoseOverlayPainter oldDelegate) {
    return oldDelegate.pose != pose ||
        oldDelegate.imageSize != imageSize ||
        oldDelegate.rotation != rotation ||
        oldDelegate.mirrorX != mirrorX ||
        oldDelegate.showSkeleton != showSkeleton;
  }
}
