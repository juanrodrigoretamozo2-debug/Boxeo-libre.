
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoxeoLibreApp());
}

const Color gold = Color(0xFFFFC247);
const Color red = Color(0xFFE43D3D);
const Color dark = Color(0xFF101319);
const Color panel = Color(0xFF1C222B);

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
        colorScheme: const ColorScheme.dark(
          primary: gold,
          secondary: red,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

enum GameMode {
  gym,
  combat,
  cameraTraining,
  rope,
  shadow,
  defense,
  speed,
}

enum Exercise {
  guardPosition,
  jab,
  cross,
  hook,
  uppercut,
  block,
  dodge,
  jump,
}

extension ExerciseInfo on Exercise {
  String get title {
    switch (this) {
      case Exercise.guardPosition:
        return 'POSICIÓN DE GUARDIA';
      case Exercise.jab:
        return 'JAB';
      case Exercise.cross:
        return 'CROSS';
      case Exercise.hook:
        return 'GANCHO';
      case Exercise.uppercut:
        return 'UPPERCUT';
      case Exercise.block:
        return 'BLOQUEO';
      case Exercise.dodge:
        return 'ESQUIVA';
      case Exercise.jump:
        return 'SALTO';
    }
  }

  String get instruction {
    switch (this) {
      case Exercise.guardPosition:
        return 'Colocá las manos arriba y adoptá tu guardia.';
      case Exercise.jab:
        return 'Extendé rápidamente tu brazo delantero.';
      case Exercise.cross:
        return 'Extendé el brazo trasero hacia adelante.';
      case Exercise.hook:
        return 'Llevá el codo hacia afuera y realizá un gancho.';
      case Exercise.uppercut:
        return 'Subí el puño desde abajo hacia arriba.';
      case Exercise.block:
        return 'Subí ambas manos para proteger la cabeza.';
      case Exercise.dodge:
        return 'Mové los hombros hacia un costado y regresá.';
      case Exercise.jump:
        return 'Realizá un salto corto y volvé a tu posición.';
    }
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameMode mode = GameMode.gym;

  int points = 0;
  int level = 1;
  int wins = 0;
  int totalHits = 0;
  int combo = 0;

  double stamina = 100;
  double opponentHealth = 100;
  double playerHealth = 100;

  int seconds = 180;
  int punches = 0;

  bool running = false;
  bool paused = false;
  bool guard = false;
  bool dodging = false;

  String coachMessage =
      '¡Bienvenido a Boxeo Libre Deluxe! Prepará tu guardia.';

  Timer? gameTimer;
  Timer? actionTimer;

  final FlutterTts tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    tts.setLanguage('es-AR');
    tts.setSpeechRate(0.48);
  }

  @override
  void dispose() {
    gameTimer?.cancel();
    actionTimer?.cancel();
    tts.stop();
    super.dispose();
  }

  Future<void> speak(String message) async {
    try {
      await tts.stop();
      await tts.speak(message);
    } catch (_) {}
  }

  void setMode(GameMode newMode) {
    gameTimer?.cancel();

    setState(() {
      mode = newMode;
      running = false;
      paused = false;
      guard = false;
      dodging = false;
      combo = 0;
      stamina = 100;
      seconds = 180;
      opponentHealth = 100;
      playerHealth = 100;
      punches = 0;
      coachMessage = modeMessage(newMode);
    });
  }

  String modeMessage(GameMode m) {
    switch (m) {
      case GameMode.gym:
        return 'Elegí tu estación de entrenamiento.';
      case GameMode.combat:
        return '¡A combatir! Usá técnica y cuidá tu defensa.';
      case GameMode.cameraTraining:
        return 'Entrenamiento corporal con cámara.';
      case GameMode.rope:
        return 'Saltá la cuerda y trabajá tu resistencia.';
      case GameMode.shadow:
        return 'Boxeo de sombra: técnica, velocidad y coordinación.';
      case GameMode.defense:
        return 'Practicá guardia, bloqueo y esquiva.';
      case GameMode.speed:
        return '¡Velocidad! Combiná golpes sin perder la guardia.';
    }
  }

  void startTraining() {
    if (running) return;

    setState(() {
      running = true;
      paused = false;
      coachMessage = '¡Vamos! Mantené el ritmo y no bajes la guardia.';
    });

    speak(coachMessage);
    gameTimer?.cancel();

    gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || paused || !running) return;

      setState(() {
        seconds--;

        if (mode == GameMode.combat) {
          opponentHealth += 0.07;
          if (opponentHealth > 100) opponentHealth = 100;

          if (!guard && !dodging && seconds % 9 == 0) {
            playerHealth -= 4;
            coachMessage = '¡Defendé! El rival está atacando.';
          }

          if (playerHealth <= 0) {
            playerHealth = 0;
            finishTraining(false);
            return;
          }
        } else {
          stamina -= 0.25;
          if (stamina < 0) stamina = 0;
        }

        if (seconds <= 0) {
          finishTraining(true);
        }
      });
    });
  }

  void pauseTraining() {
    setState(() {
      paused = !paused;
      coachMessage = paused ? 'Entrenamiento pausado.' : '¡Seguimos!';
    });

    speak(coachMessage);
  }

  void finishTraining(bool success) {
    gameTimer?.cancel();

    setState(() {
      running = false;
      paused = false;

      int earned = punches * 5 + (success ? 100 : 0);

      points += earned;

      if (success && mode == GameMode.combat) {
        wins++;
      }

      level = 1 + points ~/ 500;

      coachMessage = success
          ? '¡Excelente trabajo! Ganaste $earned puntos.'
          : 'Fin del entrenamiento. ¡Volvé a intentarlo!';
    });

    speak(coachMessage);
  }

  void punch(String type) {
    if (stamina < 3) {
      setState(() {
        coachMessage = 'Estás cansado. Recuperá el aire.';
      });
      speak(coachMessage);
      return;
    }

    setState(() {
      stamina -= 3.5;
      punches++;
      totalHits++;
      combo++;

      int damage;

      switch (type) {
        case 'JAB':
          damage = 5;
          coachMessage = '¡Jab! Rápido y directo.';
          break;
        case 'CROSS':
          damage = 8;
          coachMessage = '¡Cross! Girá la cadera.';
          break;
        case 'HOOK':
          damage = 9;
          coachMessage = '¡Gancho! Rotá el cuerpo.';
          break;
        case 'UPPER':
          damage = 10;
          coachMessage = '¡Uppercut! Subí desde las piernas.';
          break;
        default:
          damage = 5;
      }

      if (mode == GameMode.combat) {
        opponentHealth -= damage;

        if (opponentHealth <= 0) {
          opponentHealth = 0;
          points += 200;
          wins++;
          finishTraining(true);
          coachMessage = '¡Victoria! ¡Ganaste el combate!';
        }
      } else {
        points += damage * 2;
      }
    });

    speak(coachMessage);
  }

  void block() {
    setState(() {
      guard = true;
      dodging = false;
      coachMessage = 'Guardia alta. ¡Protegé la cabeza!';
    });

    speak(coachMessage);
    actionTimer?.cancel();

    actionTimer = Timer(const Duration(milliseconds: 850), () {
      if (!mounted) return;
      setState(() {
        guard = false;
      });
    });
  }

  void dodge() {
    setState(() {
      dodging = true;
      guard = false;
      coachMessage = '¡Esquivá! Movete y volvé a la guardia.';
      stamina -= 2;
    });

    speak(coachMessage);
    actionTimer?.cancel();

    actionTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      setState(() {
        dodging = false;
      });
    });
  }

  void jumpRope() {
    if (!running) startTraining();

    setState(() {
      stamina -= 1.2;
      points += 1;
      combo++;
      coachMessage = '¡Buen ritmo! Seguí saltando.';
    });
  }

  void resetTraining() {
    gameTimer?.cancel();

    setState(() {
      running = false;
      paused = false;
      seconds = 180;
      stamina = 100;
      opponentHealth = 100;
      playerHealth = 100;
      punches = 0;
      combo = 0;
      guard = false;
      dodging = false;
      coachMessage = 'Listo para el próximo entrenamiento.';
    });
  }

  String timeString() {
    final int minutes = seconds ~/ 60;
    final int secs = seconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            header(),
            Expanded(
              child: mode == GameMode.gym
                  ? gymScreen()
                  : mode == GameMode.cameraTraining
                      ? CameraTrainingScreen(
                          level: level,
                          onPoints: (value) {
                            setState(() {
                              points += value;
                              level = 1 + points ~/ 500;
                            });
                          },
                        )
                      : trainingScreen(),
            ),
            bottomNavigation(),
          ],
        ),
      ),
    );
  }

  Widget header() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      color: const Color(0xFF090B0E),
      child: Row(
        children: [
          const Icon(Icons.sports_mma, color: gold, size: 34),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BOXEO LIBRE',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 19,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  '7.0 DELUXE',
                  style: TextStyle(
                    color: gold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'NIVEL $level',
                style: const TextStyle(
                  color: gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text('$points XP', style: const TextStyle(fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Widget gymScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TU GIMNASIO',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Elegí una estación y comenzá a entrenar.',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 15),
          Container(
            height: 180,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [Color(0xFF353C48), Color(0xFF14191F)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              border: Border.all(color: Colors.white12),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 18,
                  top: 12,
                  child: Text(
                    'BOXING CLUB',
                    style: TextStyle(
                      color: gold.withOpacity(0.6),
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                    ),
                  ),
                ),
                const Positioned(left: 32, bottom: 10, child: BagWidget()),
                const Positioned(right: 38, bottom: 12, child: BagWidget()),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 35,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF353B44), Color(0xFF12161B)],
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Center(
                    child: Text(
                      'ENTRENAMIENTO • TÉCNICA • RESISTENCIA',
                      style: TextStyle(
                        fontSize: 9,
                        color: Colors.white54,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          stationCard(
            'ENTRENADOR CORPORAL',
            'Cámara, guardia, golpes y evaluación automática.',
            Icons.camera_alt,
            Colors.lightBlueAccent,
            GameMode.cameraTraining,
          ),
          stationCard(
            'COMBATE',
            'Enfrentate a un rival virtual.',
            Icons.sports_mma,
            red,
            GameMode.combat,
          ),
          stationCard(
            'SACO DE BOXEO',
            'Practicá golpes y combinaciones.',
            Icons.fitness_center,
            gold,
            GameMode.shadow,
          ),
          stationCard(
            'SOGA',
            'Saltos, ritmo y resistencia.',
            Icons.directions_run,
            Colors.lightBlueAccent,
            GameMode.rope,
          ),
          stationCard(
            'DEFENSA',
            'Guardia, bloqueos y esquivas.',
            Icons.shield,
            Colors.greenAccent,
            GameMode.defense,
          ),
          stationCard(
            'VELOCIDAD',
            'Golpes rápidos y coordinación.',
            Icons.bolt,
            Colors.orangeAccent,
            GameMode.speed,
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events, color: gold, size: 35),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TU CARRERA',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Victorias: $wins • Golpes: $totalHits',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget stationCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    GameMode newMode,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => setMode(newMode),
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white10),
          ),
          child: Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 17),
            ],
          ),
        ),
      ),
    );
  }

  Widget trainingScreen() {
    return Column(
      children: [
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF303946),
                  Color(0xFF141920),
                  Color(0xFF090B0F),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Row(
                    children: [
                      statBox('TIEMPO', timeString()),
                      const SizedBox(width: 7),
                      statBox('ROUND', '1'),
                      const SizedBox(width: 7),
                      statBox('COMBO', '$combo'),
                    ],
                  ),
                ),
                Positioned(
                  top: 75,
                  left: 15,
                  right: 15,
                  child: Column(
                    children: [
                      if (mode == GameMode.combat) ...[
                        healthBar('RIVAL', opponentHealth, red),
                        const SizedBox(height: 8),
                        healthBar('BOXEADOR', playerHealth, gold),
                      ],
                      const SizedBox(height: 10),
                      staminaBar(),
                    ],
                  ),
                ),
                if (mode == GameMode.combat)
                  const Positioned(
                    top: 150,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Text(
                        'VS',
                        style: TextStyle(
                          color: gold,
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 24,
                  left: 0,
                  right: 0,
                  child: mode == GameMode.rope
                      ? const RopeAthlete()
                      : const AthleteWidget(),
                ),
                if (mode == GameMode.combat)
                  const Positioned(
                    right: 24,
                    bottom: 25,
                    child: RivalWidget(),
                  ),
              ],
            ),
          ),
        ),
        coachPanel(),
        if (mode != GameMode.rope) punchControls(),
        if (mode == GameMode.rope) ropeControls(),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget statBox(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.65),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white54, fontSize: 9),
            ),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: gold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget healthBar(String label, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label ${value.toInt()}%',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: value / 100,
            minHeight: 9,
            backgroundColor: Colors.black54,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget staminaBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RESISTENCIA ${stamina.toInt()}%',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: stamina / 100,
            minHeight: 8,
            backgroundColor: Colors.black54,
            color: Colors.greenAccent,
          ),
        ),
      ],
    );
  }

  Widget coachPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: gold,
            child: Icon(Icons.record_voice_over, color: Colors.black),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(coachMessage, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget punchControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Column(
        children: [
          Row(
            children: [
              controlButton('JAB', gold, () => punch('JAB')),
              const SizedBox(width: 7),
              controlButton('CROSS', gold, () => punch('CROSS')),
              const SizedBox(width: 7),
              controlButton('GANCHO', red, () => punch('HOOK')),
              const SizedBox(width: 7),
              controlButton('UPPER', red, () => punch('UPPER')),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              controlButton('GUARDIA', Colors.blueAccent, block),
              const SizedBox(width: 7),
              controlButton('ESQUIVA', Colors.green, dodge),
              const SizedBox(width: 7),
              controlButton('COMBO', Colors.orange, () {
                punch('JAB');
                punch('CROSS');
                punch('HOOK');
              }),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: running ? pauseTraining : startTraining,
                  icon: Icon(running ? Icons.pause : Icons.play_arrow),
                  label: Text(running ? 'PAUSAR' : 'INICIAR'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: resetTraining,
                icon: const Icon(Icons.refresh),
                tooltip: 'Reiniciar',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget ropeControls() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: jumpRope,
              icon: const Icon(Icons.directions_run),
              label: const Text('¡SALTAR CUERDA!'),
              style: ElevatedButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: running ? pauseTraining : startTraining,
                  child: Text(running ? 'PAUSAR' : 'INICIAR'),
                ),
              ),
              IconButton(
                onPressed: resetTraining,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget controlButton(String text, Color color, VoidCallback action) {
    return Expanded(
      child: SizedBox(
        height: 46,
        child: ElevatedButton(
          onPressed: action,
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.black,
            padding: EdgeInsets.zero,
          ),
          child: FittedBox(
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ),
    );
  }

  Widget bottomNavigation() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      color: const Color(0xFF080A0D),
      child: Row(
        children: [
          Expanded(
            child: TextButton.icon(
              onPressed: () => setMode(GameMode.gym),
              icon: const Icon(Icons.home, color: gold),
              label: const Text('GIMNASIO', style: TextStyle(color: gold)),
            ),
          ),
          Expanded(
            child: TextButton.icon(
              onPressed: () => setMode(GameMode.combat),
              icon: const Icon(Icons.sports_mma),
              label: const Text('COMBATE'),
            ),
          ),
          Expanded(
            child: TextButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: panel,
                    title: const Text('Boxeo Libre Deluxe'),
                    content: Text(
                      'Nivel: $level\n'
                      'Puntos: $points\n'
                      'Victorias: $wins\n'
                      'Golpes: $totalHits\n\n'
                      'Entrená, progresá y mejorá tu técnica.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('CERRAR'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.person),
              label: const Text('PERFIL'),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// ENTRENADOR CORPORAL CON CÁMARA Y ML KIT
// ------------------------------------------------------------

class CameraTrainingScreen extends StatefulWidget {
  final int level;
  final ValueChanged<int> onPoints;

  const CameraTrainingScreen({
    super.key,
    required this.level,
    required this.onPoints,
  });

  @override
  State<CameraTrainingScreen> createState() =>
      _CameraTrainingScreenState();
}

class _CameraTrainingScreenState extends State<CameraTrainingScreen> {
  CameraController? cameraController;
  PoseDetector? poseDetector;
  final FlutterTts tts = FlutterTts();

  bool cameraReady = false;
  bool processing = false;
  bool poseFound = false;
  bool calibrated = false;
  bool countdownRunning = false;
  bool exerciseRunning = false;
  bool reviewMode = false;
  bool levelPassed = false;

  int countdown = 3;
  int attempts = 0;
  int correctMoves = 0;
  int exerciseIndex = 0;
  int levelNumber = 1;
  int reviewIndex = 0;

  String feedback = 'Prepará la cámara y colocate frente al teléfono.';
  String poseStatus = 'Esperando que detecte tu cuerpo...';

  List<Exercise> exercises = [];
  List<Exercise> failedExercises = [];
  List<Exercise> reviewExercises = [];

  Exercise currentExercise = Exercise.guardPosition;

  Pose? lastPose;
  Pose? startPose;
  Pose? previousPose;

  double shoulderWidth = 0;
  double bodyHeight = 0;

  DateTime lastDetection = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime exerciseStart = DateTime.fromMillisecondsSinceEpoch(0);

  Timer? countdownTimer;
  Timer? feedbackTimer;

  @override
  void initState() {
    super.initState();

    levelNumber = widget.level < 1 ? 1 : widget.level;

    exercises = [
      Exercise.guardPosition,
      Exercise.jab,
      Exercise.cross,
      Exercise.hook,
      Exercise.uppercut,
      Exercise.block,
      Exercise.dodge,
    ];

    poseDetector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.base,
      ),
    );

    tts.setLanguage('es-AR');
    tts.setSpeechRate(0.48);

    initializeCamera();
  }

  @override
  void dispose() {
    countdownTimer?.cancel();
    feedbackTimer?.cancel();
    cameraController?.dispose();
    poseDetector?.close();
    tts.stop();
    super.dispose();
  }

  Future<void> speak(String message) async {
    try {
      await tts.stop();
      await tts.speak(message);
    } catch (_) {}
  }

  Future<void> initializeCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        setState(() {
          feedback = 'No se encontró ninguna cámara.';
        });
        return;
      }

      CameraDescription selected = cameras.first;

      for (final camera in cameras) {
        if (camera.lensDirection == CameraLensDirection.front) {
          selected = camera;
          break;
        }
      }

      cameraController = CameraController(
        selected,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await cameraController!.initialize();

      await cameraController!.startImageStream((image) {
        processCameraImage(image);
      });

      if (!mounted) return;

      setState(() {
        cameraReady = true;
        feedback =
            'Cámara activa. Alejate lo suficiente para que se vea todo tu cuerpo.';
      });

      speak('Cámara activa. Colocate frente al teléfono.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        feedback = 'No se pudo iniciar la cámara. Revisá los permisos.';
      });
    }
  }

  InputImage? convertCameraImage(
    CameraImage image,
    CameraDescription description,
  ) {
    try {
      if (image.planes.length < 3) return null;

      final int width = image.width;
      final int height = image.height;

      final Plane yPlane = image.planes[0];
      final Plane uPlane = image.planes[1];
      final Plane vPlane = image.planes[2];

      final Uint8List nv21 = Uint8List(width * height + width * height ~/ 2);

      int outputIndex = 0;

      for (int row = 0; row < height; row++) {
        final int rowStart = row * yPlane.bytesPerRow;

        for (int col = 0; col < width; col++) {
          nv21[outputIndex++] = yPlane.bytes[rowStart + col];
        }
      }

      final int chromaHeight = height ~/ 2;
      final int chromaWidth = width ~/ 2;

      for (int row = 0; row < chromaHeight; row++) {
        for (int col = 0; col < chromaWidth; col++) {
          final int uIndex =
              row * uPlane.bytesPerRow + col * uPlane.bytesPerPixel!;
          final int vIndex =
              row * vPlane.bytesPerRow + col * vPlane.bytesPerPixel!;

          nv21[outputIndex++] = vPlane.bytes[vIndex];
          nv21[outputIndex++] = uPlane.bytes[uIndex];
        }
      }

      final rotation = InputImageRotationValue.fromRawValue(
        description.sensorOrientation,
      );

      if (rotation == null) return null;

      return InputImage.fromBytes(
        bytes: nv21,
        metadata: InputImageMetadata(
          size: Size(width.toDouble(), height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: width,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> processCameraImage(CameraImage image) async {
    if (processing || poseDetector == null || cameraController == null) {
      return;
    }

    if (DateTime.now().difference(lastDetection).inMilliseconds < 80) {
      return;
    }

    lastDetection = DateTime.now();
    processing = true;

    try {
      final converted = convertCameraImage(
        image,
        cameraController!.description,
      );

      if (converted == null) {
        processing = false;
        return;
      }

      final poses = await poseDetector!.processImage(converted);

      if (!mounted) {
        processing = false;
        return;
      }

      if (poses.isNotEmpty) {
        final pose = poses.first;

        setState(() {
          lastPose = pose;
          poseFound = isBodyVisible(pose);
          poseStatus = poseFound
              ? 'Cuerpo detectado correctamente'
              : 'Alejate un poco. Necesito ver hombros, cadera y brazos.';
        });

        if (poseFound) {
          handlePose(pose);
        }
      } else {
        setState(() {
          poseFound = false;
          poseStatus = 'No detecto tu cuerpo. Ajustá la posición.';
        });
      }
    } catch (_) {
      // Se evita detener el entrenamiento por un frame defectuoso.
    } finally {
      processing = false;
    }
  }

  PoseLandmark? landmark(Pose pose, PoseLandmarkType type) {
    return pose.landmarks[type];
  }

  bool goodLandmark(PoseLandmark? p) {
    return p != null && p.likelihood > 0.35;
  }

  bool isBodyVisible(Pose pose) {
    final leftShoulder =
        landmark(pose, PoseLandmarkType.leftShoulder);
    final rightShoulder =
        landmark(pose, PoseLandmarkType.rightShoulder);
    final leftHip = landmark(pose, PoseLandmarkType.leftHip);
    final rightHip = landmark(pose, PoseLandmarkType.rightHip);
    final leftWrist = landmark(pose, PoseLandmarkType.leftWrist);
    final rightWrist = landmark(pose, PoseLandmarkType.rightWrist);

    return goodLandmark(leftShoulder) &&
        goodLandmark(rightShoulder) &&
        goodLandmark(leftHip) &&
        goodLandmark(rightHip) &&
        goodLandmark(leftWrist) &&
        goodLandmark(rightWrist);
  }

  double distance(PoseLandmark a, PoseLandmark b) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  double angle(
    PoseLandmark a,
    PoseLandmark b,
    PoseLandmark c,
  ) {
    final abx = a.x - b.x;
    final aby = a.y - b.y;
    final cbx = c.x - b.x;
    final cby = c.y - b.y;

    final dot = abx * cbx + aby * cby;

    final len1 = math.sqrt(abx * abx + aby * aby);
    final len2 = math.sqrt(cbx * cbx + cby * cby);

    if (len1 == 0 || len2 == 0) return 0;

    final cosine = (dot / (len1 * len2)).clamp(-1.0, 1.0);

    return math.acos(cosine) * 180 / math.pi;
  }

  bool guardIsCorrect(Pose pose) {
    final nose = landmark(pose, PoseLandmarkType.nose);
    final leftWrist = landmark(pose, PoseLandmarkType.leftWrist);
    final rightWrist = landmark(pose, PoseLandmarkType.rightWrist);
    final leftShoulder =
        landmark(pose, PoseLandmarkType.leftShoulder);
    final rightShoulder =
        landmark(pose, PoseLandmarkType.rightShoulder);

    if (!goodLandmark(nose) ||
        !goodLandmark(leftWrist) ||
        !goodLandmark(rightWrist) ||
        !goodLandmark(leftShoulder) ||
        !goodLandmark(rightShoulder)) {
      return false;
    }

    final leftNearHead =
        distance(leftWrist!, nose!) < shoulderWidth * 1.5;
    final rightNearHead =
        distance(rightWrist!, nose) < shoulderWidth * 1.5;

    final leftRaised = leftWrist.y < leftShoulder!.y + shoulderWidth * 0.7;
    final rightRaised =
        rightWrist.y < rightShoulder!.y + shoulderWidth * 0.7;

    return leftNearHead &&
        rightNearHead &&
        leftRaised &&
        rightRaised;
  }

  bool detectPunch(
    Pose pose,
    Pose baseline,
    bool leftArm,
  ) {
    final shoulderType = leftArm
        ? PoseLandmarkType.leftShoulder
        : PoseLandmarkType.rightShoulder;
    final elbowType = leftArm
        ? PoseLandmarkType.leftElbow
        : PoseLandmarkType.rightElbow;
    final wristType = leftArm
        ? PoseLandmarkType.leftWrist
        : PoseLandmarkType.rightWrist;

    final shoulder = landmark(pose, shoulderType);
    final elbow = landmark(pose, elbowType);
    final wrist = landmark(pose, wristType);

    final baseShoulder = landmark(baseline, shoulderType);
    final baseElbow = landmark(baseline, elbowType);
    final baseWrist = landmark(baseline, wristType);

    if (!goodLandmark(shoulder) ||
        !goodLandmark(elbow) ||
        !goodLandmark(wrist) ||
        !goodLandmark(baseShoulder) ||
        !goodLandmark(baseElbow) ||
        !goodLandmark(baseWrist)) {
      return false;
    }

    final currentArmLength = distance(shoulder!, wrist!);
    final baselineArmLength = distance(baseShoulder!, baseWrist!);

    final currentAngle = angle(shoulder, elbow!, wrist);
    final baselineAngle = angle(baseShoulder, baseElbow!, baseWrist);

    final extended =
        currentArmLength > baselineArmLength + shoulderWidth * 0.45;
    final elbowOpen = currentAngle > baselineAngle + 18;

    return extended && elbowOpen;
  }

  bool detectBlock(Pose pose) {
    return guardIsCorrect(pose);
  }

  bool detectDodge(Pose pose, Pose baseline) {
    final leftShoulder =
        landmark(pose, PoseLandmarkType.leftShoulder);
    final rightShoulder =
        landmark(pose, PoseLandmarkType.rightShoulder);
    final leftHip = landmark(pose, PoseLandmarkType.leftHip);
    final rightHip = landmark(pose, PoseLandmarkType.rightHip);

    final baseLeftShoulder =
        landmark(baseline, PoseLandmarkType.leftShoulder);
    final baseRightShoulder =
        landmark(baseline, PoseLandmarkType.rightShoulder);
    final baseLeftHip = landmark(baseline, PoseLandmarkType.leftHip);
    final baseRightHip = landmark(baseline, PoseLandmarkType.rightHip);

    if (!goodLandmark(leftShoulder) ||
        !goodLandmark(rightShoulder) ||
        !goodLandmark(leftHip) ||
        !goodLandmark(rightHip) ||
        !goodLandmark(baseLeftShoulder) ||
        !goodLandmark(baseRightShoulder) ||
        !goodLandmark(baseLeftHip) ||
        !goodLandmark(baseRightHip)) {
      return false;
    }

    final shoulderCenter =
        (leftShoulder!.x + rightShoulder!.x) / 2;
    final hipCenter = (leftHip!.x + rightHip!.x) / 2;

    final baseShoulderCenter =
        (baseLeftShoulder!.x + baseRightShoulder!.x) / 2;
    final baseHipCenter = (baseLeftHip!.x + baseRightHip!.x) / 2;

    final shoulderMovement =
        (shoulderCenter - baseShoulderCenter).abs();
    final hipMovement = (hipCenter - baseHipCenter).abs();

    return shoulderMovement > shoulderWidth * 0.30 &&
        hipMovement < shoulderWidth * 0.75;
  }

  bool detectJump(Pose pose, Pose baseline) {
    final leftHip = landmark(pose, PoseLandmarkType.leftHip);
    final rightHip = landmark(pose, PoseLandmarkType.rightHip);
    final baseLeftHip = landmark(baseline, PoseLandmarkType.leftHip);
    final baseRightHip = landmark(baseline, PoseLandmarkType.rightHip);

    if (!goodLandmark(leftHip) ||
        !goodLandmark(rightHip) ||
        !goodLandmark(baseLeftHip) ||
        !goodLandmark(baseRightHip)) {
      return false;
    }

    final currentY = (leftHip!.y + rightHip!.y) / 2;
    final baseY = (baseLeftHip!.y + baseRightHip!.y) / 2;

    return baseY - currentY > bodyHeight * 0.04;
  }

  bool evaluateExercise(Pose pose) {
    if (startPose == null) return false;

    switch (currentExercise) {
      case Exercise.guardPosition:
        return guardIsCorrect(pose);
      case Exercise.jab:
        return detectPunch(pose, startPose!, true);
      case Exercise.cross:
        return detectPunch(pose, startPose!, false);
      case Exercise.hook:
        return detectPunch(pose, startPose!, true) ||
            detectPunch(pose, startPose!, false);
      case Exercise.uppercut:
        final left = landmark(pose, PoseLandmarkType.leftWrist);
        final right = landmark(pose, PoseLandmarkType.rightWrist);
        final baseLeft = landmark(startPose!, PoseLandmarkType.leftWrist);
        final baseRight = landmark(startPose!, PoseLandmarkType.rightWrist);

        if (!goodLandmark(left) ||
            !goodLandmark(right) ||
            !goodLandmark(baseLeft) ||
            !goodLandmark(baseRight)) {
          return false;
        }

        return left!.y < baseLeft!.y - shoulderWidth * 0.25 ||
            right!.y < baseRight!.y - shoulderWidth * 0.25;
      case Exercise.block:
        return detectBlock(pose);
      case Exercise.dodge:
        return detectDodge(pose, startPose!);
      case Exercise.jump:
        return detectJump(pose, startPose!);
    }
  }

  void handlePose(Pose pose) {
    if (!poseFound) return;

    if (!calibrated) {
      final leftShoulder =
          landmark(pose, PoseLandmarkType.leftShoulder);
      final rightShoulder =
          landmark(pose, PoseLandmarkType.rightShoulder);
      final leftHip = landmark(pose, PoseLandmarkType.leftHip);
      final rightHip = landmark(pose, PoseLandmarkType.rightHip);
      final nose = landmark(pose, PoseLandmarkType.nose);

      if (goodLandmark(leftShoulder) &&
          goodLandmark(rightShoulder) &&
          goodLandmark(leftHip) &&
          goodLandmark(rightHip) &&
          goodLandmark(nose)) {
        shoulderWidth = distance(leftShoulder!, rightShoulder!);
        bodyHeight = distance(nose!, leftHip!);

        if (shoulderWidth > 10 && bodyHeight > 30) {
          calibrated = true;
          feedback = '¡Cuerpo calibrado! Prepará tu guardia.';
          speak(feedback);
        }
      }

      return;
    }

    if (countdownRunning || levelPassed) return;

    if (!exerciseRunning) {
      if (currentExercise == Exercise.guardPosition) {
        if (guardIsCorrect(pose)) {
          startCountdown();
        } else {
          if (feedback !=
              'Colocate en posición de guardia para comenzar.') {
            feedback = 'Colocate en posición de guardia para comenzar.';
            speak(feedback);
          }
        }
      }

      return;
    }

    if (DateTime.now().difference(exerciseStart).inMilliseconds < 450) {
      return;
    }

    if (evaluateExercise(pose)) {
      exerciseSucceeded();
    }
  }

  void startCountdown() {
    if (countdownRunning || exerciseRunning) return;

    countdownTimer?.cancel();

    setState(() {
      countdownRunning = true;
      countdown = 3;
      feedback = 'Preparado...';
    });

    speak('Tres');

    countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        setState(() {
          countdown--;

          if (countdown == 2) {
            feedback = 'Dos';
            speak('Dos');
          } else if (countdown == 1) {
            feedback = 'Uno';
            speak('Uno');
          } else {
            timer.cancel();
            countdownRunning = false;
            exerciseRunning = true;
            startPose = lastPose;
            previousPose = lastPose;
            exerciseStart = DateTime.now();
            feedback = '¡YA! ${currentExercise.title}';
            speak('Comenzá. ${currentExercise.title}');
          }
        });
      },
    );
  }

  void exerciseSucceeded() {
    setState(() {
      exerciseRunning = false;
      attempts = 0;
      correctMoves++;

      feedback = '¡Excelente! Movimiento correcto.';
    });

    speak('Excelente. Movimiento correcto.');

    Future.delayed(const Duration(milliseconds: 1300), () {
      if (!mounted) return;
      nextExercise();
    });
  }

  void exerciseFailed() {
    setState(() {
      exerciseRunning = false;
      attempts++;

      if (attempts < 3) {
        feedback =
            'Movimiento incorrecto. Repetir movimiento. Intento $attempts de 3.';
      } else {
        feedback =
            'Tres intentos. Guardamos este movimiento para la revisión final.';
        failedExercises.add(currentExercise);
        attempts = 0;
      }
    });

    speak(feedback);

    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      nextExercise();
    });
  }

  void nextExercise() {
    if (reviewMode) {
      reviewIndex++;

      if (reviewIndex >= reviewExercises.length) {
        finishReview();
        return;
      }

      setState(() {
        currentExercise = reviewExercises[reviewIndex];
        exerciseRunning = false;
        countdownRunning = false;
        feedback =
            'Revisión final: ${currentExercise.title}. Prepará tu guardia.';
      });

      speak(feedback);
      return;
    }

    exerciseIndex++;

    if (exerciseIndex >= exercises.length) {
      beginFinalReview();
      return;
    }

    setState(() {
      currentExercise = exercises[exerciseIndex];
      exerciseRunning = false;
      countdownRunning = false;
      feedback =
          'Próximo movimiento: ${currentExercise.title}. Volvé a la guardia.';
    });

    speak(feedback);
  }

  void beginFinalReview() {
    if (failedExercises.isEmpty) {
      completeLevel();
      return;
    }

    reviewExercises = List.from(failedExercises);
    reviewIndex = 0;
    reviewMode = true;
    attempts = 0;

    setState(() {
      currentExercise = reviewExercises.first;
      exerciseRunning = false;
      countdownRunning = false;
      feedback =
          'Revisión final. Tenés que corregir los movimientos pendientes.';
    });

    speak(feedback);
  }

  void finishReview() {
    if (failedExercises.isNotEmpty) {
      setState(() {
        reviewExercises = List.from(failedExercises);
        reviewIndex = 0;
        currentExercise = reviewExercises.first;
        reviewMode = true;
        exerciseRunning = false;
        countdownRunning = false;
        feedback =
            'Todavía hay movimientos pendientes. Vamos a practicarlos otra vez.';
      });

      speak(feedback);
      return;
    }

    completeLevel();
  }

  void completeLevel() {
    setState(() {
      levelPassed = true;
      exerciseRunning = false;
      countdownRunning = false;
      feedback = '¡NIVEL COMPLETADO! Excelente trabajo.';
    });

    speak('Nivel completado. Excelente trabajo.');

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;

      setState(() {
        levelNumber++;
        exerciseIndex = 0;
        attempts = 0;
        correctMoves = 0;
        failedExercises.clear();
        reviewExercises.clear();
        reviewMode = false;
        levelPassed = false;
        calibrated = false;
        currentExercise = Exercise.guardPosition;
        feedback =
            'Nuevo nivel. Volvé a colocarte en posición inicial.';
        poseStatus = 'Cámara buscando tu cuerpo...';
      });

      speak('Nuevo nivel. Colocate en posición de guardia.');
    });

    widget.onPoints(150);
  }

  void retryCurrentExercise() {
    setState(() {
      exerciseRunning = false;
      countdownRunning = false;
      startPose = lastPose;
      feedback = 'Prepará tu guardia para repetir el movimiento.';
    });

    speak(feedback);
  }

  void resetLevel() {
    countdownTimer?.cancel();

    setState(() {
      exerciseIndex = 0;
      attempts = 0;
      correctMoves = 0;
      failedExercises.clear();
      reviewExercises.clear();
      reviewMode = false;
      levelPassed = false;
      calibrated = false;
      exerciseRunning = false;
      countdownRunning = false;
      currentExercise = Exercise.guardPosition;
      feedback = 'Nivel reiniciado. Colocate en posición inicial.';
    });

    speak(feedback);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: cameraReady && cameraController != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(cameraController!),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withOpacity(0.55),
                              Colors.transparent,
                              Colors.black.withOpacity(0.75),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 15,
                        left: 15,
                        right: 15,
                        child: Column(
                          children: [
                            Text(
                              'BOXEO LIBRE • NIVEL $levelNumber',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: gold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              poseStatus,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        bottom: 18,
                        left: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.78),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: gold),
                          ),
                          child: Column(
                            children: [
                              Text(
                                currentExercise.title,
                                style: const TextStyle(
                                  color: gold,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                currentExercise.instruction,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                feedback,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (countdownRunning)
                                Text(
                                  '$countdown',
                                  style: const TextStyle(
                                    fontSize: 55,
                                    color: gold,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Text(
                                'Intentos: $attempts/3 • Correctos: $correctMoves/${exercises.length}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const Center(
                  child: CircularProgressIndicator(color: gold),
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: retryCurrentExercise,
                  icon: const Icon(Icons.refresh),
                  label: const Text('REPETIR'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: resetLevel,
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('REINICIAR NIVEL'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: Colors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------
// ELEMENTOS VISUALES DEL GIMNASIO Y COMBATE
// ------------------------------------------------------------

class BagWidget extends StatelessWidget {
  const BagWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(width: 3, height: 20, color: Colors.grey),
        Container(
          width: 38,
          height: 105,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFFB92125),
                Color(0xFF501012),
                Color(0xFFB92125),
              ],
            ),
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: Colors.black54),
          ),
          child: const Center(
            child: Text(
              'BOX',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w900,
                fontSize: 10,
              ),
            ),
          ),
        ),
        Container(width: 45, height: 4, color: Colors.black),
      ],
    );
  }
}

class AthleteWidget extends StatelessWidget {
  const AthleteWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      width: 180,
      child: CustomPaint(painter: AthletePainter()),
    );
  }
}

class RopeAthlete extends StatelessWidget {
  const RopeAthlete({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      width: 180,
      child: CustomPaint(painter: RopePainter()),
    );
  }
}

class RivalWidget extends StatelessWidget {
  const RivalWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      width: 120,
      child: CustomPaint(painter: RivalPainter()),
    );
  }
}

class AthletePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF20252D);
    final skin = Paint()..color = const Color(0xFFB78665);
    final glove = Paint()..color = red;

    canvas.drawCircle(Offset(size.width * 0.5, 32), 23, skin);

    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, 64),
        width: 42,
        height: 13,
      ),
      Paint()..color = Colors.black,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width * 0.5, 100),
          width: 68,
          height: 68,
        ),
        const Radius.circular(14),
      ),
      paint,
    );

    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.5 - 24, 130, 20, 70),
      paint,
    );

    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.5 + 4, 130, 20, 70),
      paint,
    );

    canvas.drawLine(
      Offset(size.width * 0.5 - 30, 78),
      Offset(size.width * 0.5 - 60, 50),
      Paint()
        ..color = const Color(0xFFB78665)
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawLine(
      Offset(size.width * 0.5 + 30, 78),
      Offset(size.width * 0.5 + 58, 52),
      Paint()
        ..color = const Color(0xFFB78665)
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(Offset(size.width * 0.5 - 60, 48), 17, glove);
    canvas.drawCircle(Offset(size.width * 0.5 + 58, 50), 17, glove);

    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.5 - 25, 190, 22, 30),
      Paint()..color = Colors.black,
    );

    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.5 + 3, 190, 22, 30),
      Paint()..color = Colors.black,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class RopePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    AthletePainter().paint(canvas, size);

    final rope = Paint()
      ..color = gold
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(size.width * 0.15, 90)
      ..quadraticBezierTo(size.width * 0.5, 240, size.width * 0.85, 90);

    canvas.drawPath(path, rope);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class RivalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final body = Paint()..color = const Color(0xFF6B2931);
    final skin = Paint()..color = const Color(0xFF8F674D);

    canvas.drawCircle(Offset(size.width * 0.5, 25), 20, skin);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.5 - 30, 50, 60, 75),
        const Radius.circular(15),
      ),
      body,
    );

    canvas.drawLine(
      Offset(size.width * 0.5 - 20, 65),
      Offset(size.width * 0.5 - 50, 35),
      Paint()
        ..color = const Color(0xFF8F674D)
        ..strokeWidth = 15
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawLine(
      Offset(size.width * 0.5 + 20, 65),
      Offset(size.width * 0.5 + 45, 35),
      Paint()
        ..color = const Color(0xFF8F674D)
        ..strokeWidth = 15
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(
      Offset(size.width * 0.5 - 50, 35),
      15,
      Paint()..color = Colors.blue,
    );

    canvas.drawCircle(
      Offset(size.width * 0.5 + 45, 35),
      15,
      Paint()..color = Colors.blue,
    );

    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.5 - 25, 120, 20, 60),
      body,
    );

    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.5 + 5, 120, 20, 60),
      body,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
