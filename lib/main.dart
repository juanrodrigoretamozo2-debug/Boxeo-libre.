
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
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
        colorScheme: ColorScheme.dark(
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
  rope,
  shadow,
  defense,
  speed,
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin {
  GameMode mode = GameMode.gym;

  int points = 0;
  int level = 1;
  int wins = 0;
  int totalHits = 0;
  int combo = 0;

  double stamina = 100;
  double opponentHealth = 100;
  double playerHealth = 100;

  int round = 1;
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

  late AnimationController hitController;

  @override
  void initState() {
    super.initState();

    hitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 170),
    );
  }

  @override
  void dispose() {
    gameTimer?.cancel();
    actionTimer?.cancel();
    hitController.dispose();
    super.dispose();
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
  }

  void punch(String type) {
    if (stamina < 3) {
      setState(() {
        coachMessage = 'Estás cansado. Recuperá el aire.';
      });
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

    hitController.forward(from: 0);
  }

  void block() {
    setState(() {
      guard = true;
      dodging = false;
      coachMessage = 'Guardia alta. ¡Protegé la cabeza!';
    });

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
          const Icon(
            Icons.sports_mma,
            color: gold,
            size: 34,
          ),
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
              Text(
                '$points XP',
                style: const TextStyle(fontSize: 12),
              ),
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
                colors: [
                  Color(0xFF353C48),
                  Color(0xFF14191F),
                ],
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
                const Positioned(
                  left: 32,
                  bottom: 10,
                  child: BagWidget(),
                ),
                const Positioned(
                  right: 38,
                  bottom: 12,
                  child: BagWidget(),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 35,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF353B44),
                          Color(0xFF12161B),
                        ],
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
            Icons
                .directions_run,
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
                      statBox('ROUND', '$round'),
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
                  child: AnimatedBuilder(
                    animation: hitController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          math.sin(hitController.value * math.pi * 8) *
                              (hitController.value < 0.5 ? 5 : 0),
                          0,
                        ),
                        child: child,
                      );
                    },
                    child: mode == GameMode.rope
                        ? const RopeAthlete()
                        : const AthleteWidget(),
                  ),
                ),
                if (mode == GameMode.combat)
                  const Positioned(
                    right: 24,
                    bottom: 25,
                    child: RivalWidget(),
                  ),
                Positioned(
                  left: 15,
                  right: 15,
                  bottom: 0,
                  child: Container(
                    height: 20,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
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
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 9,
              ),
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
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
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
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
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
            child: Icon(
              Icons.record_voice_over,
              color: Colors.black,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              coachMessage,
              style: const TextStyle(fontSize: 12),
            ),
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
              controlButton(
                'JAB',
                gold,
                () => punch('JAB'),
              ),
              const SizedBox(width: 7),
              controlButton(
                'CROSS',
                gold,
                () => punch('CROSS'),
              ),
              const SizedBox(width: 7),
              controlButton(
                'GANCHO',
                red,
                () => punch('HOOK'),
              ),
              const SizedBox(width: 7),
              controlButton(
                'UPPER',
                red,
                () => punch('UPPER'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              controlButton(
                'GUARDIA',
                Colors.blueAccent,
                block,
              ),
              const SizedBox(width: 7),
              controlButton(
                'ESQUIVA',
                Colors.green,
                dodge,
              ),
              const SizedBox(width: 7),
              controlButton(
                'COMBO',
                Colors.orange,
                () {
                  punch('JAB');
                  punch('CROSS');
                  punch('HOOK');
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: running ? pauseTraining : startTraining,
                  icon: Icon(
                    running ? Icons.pause : Icons.play_arrow,
                  ),
                  label: Text(
                    running ? 'PAUSAR' : 'INICIAR',
                  ),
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

  Widget controlButton(
    String text,
    Color color,
    VoidCallback action,
  ) {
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
              style: const TextStyle(
                fontWeight: FontWeight.w900,
              ),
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
              label: const Text(
                'GIMNASIO',
                style: TextStyle(color: gold),
              ),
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

class BagWidget extends StatelessWidget {
  const BagWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 3,
          height: 20,
          color: Colors.grey,
        ),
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
        Container(
          width: 45,
          height: 4,
          color: Colors.black,
        ),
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
      child: CustomPaint(
        painter: AthletePainter(),
      ),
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
      child: CustomPaint(
        painter: RopePainter(),
      ),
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
      child: CustomPaint(
        painter: RivalPainter(),
      ),
    );
  }
}

class AthletePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF20252D)
      ..style = PaintingStyle.fill;

    final skin = Paint()
      ..color = const Color(0xFFB78665);

    final glove = Paint()
      ..color = red;

    final head = Offset(size.width * 0.5, 32);

    canvas.drawCircle(head, 23, skin);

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
      Rect.fromLTWH(
        size.width * 0.5 - 24,
        130,
        20,
        70,
      ),
      paint,
    );

    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.5 + 4,
        130,
        20,
        70,
      ),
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

    canvas.drawCircle(
      Offset(size.width * 0.5 - 60, 48),
      17,
      glove,
    );

    canvas.drawCircle(
      Offset(size.width * 0.5 + 58, 50),
      17,
      glove,
    );

    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.5 - 25,
        190,
        22,
        30,
      ),
      Paint()..color = Colors.black,
    );

    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.5 + 3,
        190,
        22,
        30,
      ),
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
      ..quadraticBezierTo(
        size.width * 0.5,
        240,
        size.width * 0.85,
        90,
      );

    canvas.drawPath(path, rope);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class RivalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final body = Paint()
      ..color = const Color(0xFF6B2931);

    final skin = Paint()
      ..color = const Color(0xFF8F674D);

    canvas.drawCircle(
      Offset(size.width * 0.5, 25),
      20,
      skin,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.5 - 30,
          50,
          60,
          75,
        ),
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
      Rect.fromLTWH(
        size.width * 0.5 - 25,
        120,
        20,
        60,
      ),
      body,
    );

    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.5 + 5,
        120,
        20,
        60,
      ),
      body,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
