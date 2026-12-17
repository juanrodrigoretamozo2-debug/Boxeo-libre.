
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/foundation.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoxeoLibreApp());
}

class BoxeoLibreApp extends StatelessWidget {
  const BoxeoLibreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Boxeo Libre',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF080B13),
        colorScheme: const ColorScheme.dark(
          primary: Colors.greenAccent,
          secondary: Colors.redAccent,
        ),
      ),
      home: const BoxeoHome(),
    );
  }
}

class BoxeoHome extends StatefulWidget {
  const BoxeoHome({super.key});

  @override
  State<BoxeoHome> createState() => _BoxeoHomeState();
}

class _BoxeoHomeState extends State<BoxeoHome> {
  CameraController? camera;
  PoseDetector? detector;
  final FlutterTts tts = FlutterTts();

  Pose? pose;
  Map<PoseLandmarkType, Offset> cuerpo = {};
  Map<PoseLandmarkType, Offset> cuerpoAnterior = {};

  bool cameraReady = false;
  bool processing = false;
  bool detected = false;
  bool training = false;
  bool starting = false;

  int points = 0;
  int combo = 0;
  int level = 1;
  int seconds = 180;
  int moves = 0;

  String status = 'BUSCANDO TU CUERPO';
  String command = 'PONETE EN GUARDIA';
  String action = 'ESPERANDO MOVIMIENTO';

  Timer? clock;
  Timer? startTimer;
  Timer? commandTimer;

  DateTime lastScore = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime lastVoice = DateTime.fromMillisecondsSinceEpoch(0);

  final List<String> commands = [
    'JAB IZQUIERDO',
    'CROSS DERECHO',
    'GANCHO IZQUIERDO',
    'GANCHO DERECHO',
    'UPPERCUT',
    'ESQUIVA A LA IZQUIERDA',
    'ESQUIVA A LA DERECHA',
    'AGACHATE',
    'BLOQUEO ALTO',
    'BLOQUEO BAJO',
    'PASO ADELANTE',
    'PASO ATRAS',
    'MOVIMIENTO LIBRE',
    'COMBINACIÓN LIBRE',
    'MANTENÉ TU GUARDIA',
    'MOVETE Y GOLPEÁ',
  ];

  @override
  void initState() {
    super.initState();
    setupTts();
    setupDetector();
    setupCamera();
  }

  Future<void> setupTts() async {
    await tts.setLanguage('es-AR');
    await tts.setSpeechRate(0.46);
    await tts.setVolume(1.0);
    await tts.setPitch(1.0);
  }

  void setupDetector() {
    detector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
      ),
    );
  }

  Future<void> setupCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        setState(() => status = 'NO HAY CÁMARA');
        return;
      }

      final selected = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      camera = CameraController(
        selected,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await camera!.initialize();

      if (!mounted) return;

      setState(() {
        cameraReady = true;
        status = 'COLOCATE FRENTE A LA CÁMARA';
      });

      await camera!.startImageStream(processImage);
    } catch (e) {
      if (mounted) {
        setState(() => status = 'ERROR DE CÁMARA');
      }
    }
  }

  Future<void> processImage(CameraImage image) async {
    if (processing || detector == null || camera == null) return;
    if (image.planes.length < 3) return;

    processing = true;

    try {
      final bytes = WriteBuffer();
      for (final plane in image.planes) {
        bytes.putUint8List(plane.bytes);
      }

      final rotation = InputImageRotationValue.fromRawValue(
        camera!.description.sensorOrientation,
      );

      if (rotation == null) return;

      final input = InputImage.fromBytes(
        bytes: bytes.done().buffer.asUint8List(),
        metadata: InputImageMetadata(
          size: Size(
            image.width.toDouble(),
            image.height.toDouble(),
          ),
          rotation: rotation,
          format: InputImageFormat.yuv420,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );

      final results = await detector!.processImage(input);

      if (!mounted) return;

      if (results.isNotEmpty) {
        updateBody(results.first, image.width, image.height);
      } else {
        setState(() {
          cuerpo = {};
          pose = null;
          if (!training) status = 'BUSCANDO TU CUERPO';
        });
      }
    } catch (_) {
      // Ignora frames que no puedan procesarse.
    } finally {
      processing = false;
    }
  }

  void updateBody(Pose newPose, int width, int height) {
    final next = <PoseLandmarkType, Offset>{};

    newPose.landmarks.forEach((type, landmark) {
      if (landmark.likelihood > 0.35) {
        next[type] = Offset(
          landmark.x / width,
          landmark.y / height,
        );
      }
    });

    cuerpoAnterior = Map.from(cuerpo);
    cuerpo = next;
    pose = newPose;

    final visible =
        cuerpo.containsKey(PoseLandmarkType.leftShoulder) &&
        cuerpo.containsKey(PoseLandmarkType.rightShoulder) &&
        cuerpo.containsKey(PoseLandmarkType.leftHip) &&
        cuerpo.containsKey(PoseLandmarkType.rightHip);

    if (!visible) {
      status = 'MOSTRÁ EL TORSO Y LOS BRAZOS';
      setState(() {});
      return;
    }

    if (!detected) {
      detected = true;
      status = '¡CUERPO DETECTADO!';
      speak('Cuerpo detectado. Ponete en guardia.');
    }

    if (!training && guardDetected()) {
      if (!starting) {
        starting = true;
        status = 'GUARDIA DETECTADA';
        speak('Preparado. Comenzamos en dos segundos.');
        startTimer?.cancel();
        startTimer = Timer(
          const Duration(seconds: 2),
          startTraining,
        );
      }
    }

    if (training) {
      evaluateMovement();
    }

    setState(() {});
  }

  bool guardDetected() {
    final leftShoulder = cuerpo[PoseLandmarkType.leftShoulder];
    final rightShoulder = cuerpo[PoseLandmarkType.rightShoulder];
    final leftWrist = cuerpo[PoseLandmarkType.leftWrist];
    final rightWrist = cuerpo[PoseLandmarkType.rightWrist];

    if (leftShoulder == null ||
        rightShoulder == null ||
        leftWrist == null ||
        rightWrist == null) {
      return false;
    }

    final leftGuard =
        leftWrist.dy < leftShoulder.dy + 0.20;
    final rightGuard =
        rightWrist.dy < rightShoulder.dy + 0.20;

    return leftGuard && rightGuard;
  }

  double bodyMovement() {
    double sum = 0;
    int count = 0;

    final relevant = [
      PoseLandmarkType.leftWrist,
      PoseLandmarkType.rightWrist,
      PoseLandmarkType.leftElbow,
      PoseLandmarkType.rightElbow,
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.rightHip,
      PoseLandmarkType.leftKnee,
      PoseLandmarkType.rightKnee,
      PoseLandmarkType.leftAnkle,
      PoseLandmarkType.rightAnkle,
    ];

    for (final type in relevant) {
      final current = cuerpo[type];
      final previous = cuerpoAnterior[type];

      if (current != null && previous != null) {
        sum += (current - previous).distance;
        count++;
      }
    }

    if (count == 0) return 0;
    return sum / count;
  }

  void evaluateMovement() {
    final now = DateTime.now();

    if (now.difference(lastScore).inMilliseconds < 650) {
      return;
    }

    final movement = bodyMovement();

    if (movement > 0.012) {
      lastScore = now;

      final earned = movement > 0.035 ? 15 : 8;

      points += earned;
      combo++;
      moves++;
      level = 1 + points ~/ 300;

      action = '¡MOVIMIENTO DETECTADO!';
      status = '+$earned PUNTOS';

      if (combo > 1) {
        status = '¡COMBO x$combo!';
      }

      if (combo % 5 == 0) {
        speak('Combo $combo. Excelente.');
      }

      setState(() {});
    }
  }

  void startTraining() {
    if (!mounted || training) return;

    setState(() {
      starting = false;
      training = true;
      seconds = 180;
      status = 'ENTRENAMIENTO ACTIVO';
      command = 'MOVIMIENTO LIBRE';
    });

    speak('Entrenamiento iniciado. Movete libremente. Vamos.');

    clock?.cancel();
    clock = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) return;

        setState(() {
          seconds--;

          if (seconds <= 0) {
            seconds = 0;
            timer.cancel();
            finishTraining();
          }
        });
      },
    );

    changeCommand();

    commandTimer?.cancel();
    commandTimer = Timer.periodic(
      const Duration(seconds: 7),
      (_) => changeCommand(),
    );
  }

  void changeCommand() {
    if (!training) return;

    final random = math.Random();
    command = commands[random.nextInt(commands.length)];

    speak(command);
    setState(() {});
  }

  Future<void> speak(String text) async {
    final now = DateTime.now();

    if (now.difference(lastVoice).inMilliseconds < 900) return;
    lastVoice = now;

    try {
      await tts.stop();
      await tts.speak(text);
    } catch (_) {}
  }

  void finishTraining() {
    training = false;
    starting = false;
    clock?.cancel();
    commandTimer?.cancel();

    command = 'RONDA TERMINADA';
    status = '¡EXCELENTE TRABAJO!';

    speak('Entrenamiento terminado. Sumaste $points puntos.');
    setState(() {});
  }

  void resetTraining() {
    clock?.cancel();
    commandTimer?.cancel();
    startTimer?.cancel();

    setState(() {
      training = false;
      starting = false;
      points = 0;
      combo = 0;
      level = 1;
      moves = 0;
      seconds = 180;
      command = 'PONETE EN GUARDIA';
      status = 'COLOCATE FRENTE A LA CÁMARA';
    });

    speak('Entrenamiento reiniciado.');
  }

  @override
  void dispose() {
    clock?.cancel();
    commandTimer?.cancel();
    startTimer?.cancel();
    camera?.dispose();
    detector?.close();
    tts.stop();
    super.dispose();
  }

  String timeText() {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            header(),
            Expanded(child: trainingView()),
            footer(),
          ],
        ),
      ),
    );
  }

  Widget header() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.sports_mma,
            color: Colors.redAccent,
            size: 36,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'BOXEO LIBRE',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                color: Colors.greenAccent,
              ),
            ),
          ),
          Column(
            children: [
              Text(
                timeText(),
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text('NIVEL $level'),
            ],
          ),
        ],
      ),
    );
  }

  Widget trainingView() {
    if (!cameraReady || camera == null) {
      return const Center(
        child: CircularProgressIndicator(
          color: Colors.greenAccent,
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(camera!),

        CustomPaint(
          painter: SkeletonPainter(
            landmarks: cuerpo,
            mirror: camera!.description.lensDirection ==
                CameraLensDirection.front,
          ),
        ),

        CustomPaint(
          painter: FramePainter(
            detected: detected,
            active: training,
          ),
        ),

        CustomPaint(
          painter: OpponentPainter(
            moves: moves,
            active: training,
          ),
        ),

        Positioned(
          top: 12,
          left: 10,
          right: 10,
          child: statusPanel(),
        ),

        Positioned(
          bottom: 12,
          left: 12,
          child: scorePanel(),
        ),

        Positioned(
          bottom: 12,
          right: 12,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  training ? Colors.redAccent : Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            onPressed: training
                ? finishTraining
                : startTraining,
            icon: Icon(
              training ? Icons.stop : Icons.play_arrow,
            ),
            label: Text(
              training ? 'TERMINAR' : 'COMENZAR',
            ),
          ),
        ),
      ],
    );
  }

  Widget statusPanel() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.82),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: training
              ? Colors.greenAccent
              : Colors.white24,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Text(
            status,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.greenAccent,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            command,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.orangeAccent,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget scorePanel() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.greenAccent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PUNTOS: $points'),
          Text('COMBO: x$combo'),
          Text('MOVIMIENTOS: $moves'),
          Text('NIVEL: $level'),
        ],
      ),
    );
  }

  Widget footer() {
    return Container(
      color: const Color(0xFF101827),
      padding: const EdgeInsets.all(8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          const Column(
            children: [
              Icon(Icons.sports_mma, color: Colors.greenAccent),
              Text('BOXEO', style: TextStyle(fontSize: 10)),
            ],
          ),
          Column(
            children: [
              const Icon(Icons.flash_on, color: Colors.orangeAccent),
              Text('$points XP', style: const TextStyle(fontSize: 10)),
            ],
          ),
          Column(
            children: [
              const Icon(Icons.emoji_events, color: Colors.amber),
              Text('NIVEL $level', style: const TextStyle(fontSize: 10)),
            ],
          ),
          IconButton(
            onPressed: resetTraining,
            icon: const Icon(Icons.refresh),
            tooltip: 'Reiniciar',
          ),
        ],
      ),
    );
  }
}

class SkeletonPainter extends CustomPainter {
  final Map<PoseLandmarkType, Offset> landmarks;
  final bool mirror;

  SkeletonPainter({
    required this.landmarks,
    required this.mirror,
  });

  @override
  void paint(Canvas canvas, Size size) {
    Offset? point(PoseLandmarkType type) {
      final p = landmarks[type];
      if (p == null) return null;

      return Offset(
        (mirror ? 1 - p.dx : p.dx) * size.width,
        p.dy * size.height,
      );
    }

    final links = [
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

    final glow = Paint()
      ..color = Colors.greenAccent.withOpacity(0.28)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    final line = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    for (final link in links) {
      final a = point(link[0]);
      final b = point(link[1]);

      if (a != null && b != null) {
        canvas.drawLine(a, b, glow);
        canvas.drawLine(a, b, line);
      }
    }

    final joint = Paint()..color = Colors.greenAccent;

    for (final type in landmarks.keys) {
      final p = point(type);
      if (p != null) {
        canvas.drawCircle(p, 5, joint);
      }
    }

    final head = point(PoseLandmarkType.nose);
    if (head != null) {
      canvas.drawCircle(
        head,
        18,
        Paint()
          ..color = Colors.greenAccent.withOpacity(0.8)
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SkeletonPainter oldDelegate) => true;
}

class FramePainter extends CustomPainter {
  final bool detected;
  final bool active;

  FramePainter({
    required this.detected,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final color = active
        ? Colors.greenAccent
        : detected
            ? Colors.lightGreenAccent
            : Colors.orangeAccent;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final rect = Rect.fromLTWH(
      size.width * 0.12,
      size.height * 0.08,
      size.width * 0.76,
      size.height * 0.84,
    );

    const corner = 32.0;

    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(corner, 0), paint);
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(0, corner), paint);

    canvas.drawLine(rect.topRight, rect.topRight - const Offset(corner, 0), paint);
    canvas.drawLine(rect.topRight, rect.topRight + const Offset(0, corner), paint);

    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(corner, 0), paint);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft - const Offset(0, corner), paint);

    canvas.drawLine(rect.bottomRight, rect.bottomRight - const Offset(corner, 0), paint);
    canvas.drawLine(rect.bottomRight, rect.bottomRight - const Offset(0, corner), paint);
  }

  @override
  bool shouldRepaint(covariant FramePainter oldDelegate) => true;
}

class OpponentPainter extends CustomPainter {
  final int moves;
  final bool active;

  OpponentPainter({
    required this.moves,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 400;
    final x = size.width * 0.79;
    final y = size.height * 0.60;

    final glow = Paint()
      ..color = Colors.redAccent.withOpacity(0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);

    canvas.drawCircle(
      Offset(x, y - 60 * scale),
      75 * scale,
      glow,
    );

    final skin = Paint()..color = const Color(0xFFB98260);
    final suit = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF37465E),
          Color(0xFF121A2B),
          Color(0xFF53627B),
        ],
      ).createShader(
        Rect.fromLTWH(
          x - 60 * scale,
          y - 120 * scale,
          120 * scale,
          200 * scale,
        ),
      );

    final pants = Paint()..color = const Color(0xFF161B29);
    final red = Paint()..color = const Color(0xFFE53935);
    final black = Paint()..color = const Color(0xFF10131B);

    // Sombra del rival.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, y + 110 * scale),
        width: 120 * scale,
        height: 22 * scale,
      ),
      Paint()..color = Colors.black.withOpacity(0.6),
    );

    // Cabeza.
    canvas.drawCircle(
      Offset(x, y - 120 * scale),
      26 * scale,
      skin,
    );

    // Cabello.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(x, y - 128 * scale),
        width: 54 * scale,
        height: 38 * scale,
      ),
      math.pi,
      math.pi,
      true,
      black,
    );

    // Cuello.
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(x, y - 85 * scale),
        width: 18 * scale,
        height: 20 * scale,
      ),
      skin,
    );

    // Torso.
    final torso = Path()
      ..moveTo(x - 42 * scale, y - 80 * scale)
      ..lineTo(x + 42 * scale, y - 80 * scale)
      ..lineTo(x + 55 * scale, y + 5 * scale)
      ..lineTo(x - 55 * scale, y + 5 * scale)
      ..close();

    canvas.drawPath(torso, suit);

    // Pantalón.
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(x, y + 25 * scale),
        width: 100 * scale,
        height: 48 * scale,
      ),
      pants,
    );

    // Piernas.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x - 43 * scale,
          y + 45 * scale,
          35 * scale,
          65 * scale,
        ),
        Radius.circular(10 * scale),
      ),
      pants,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x + 8 * scale,
          y + 45 * scale,
          35 * scale,
          65 * scale,
        ),
        Radius.circular(10 * scale),
      ),
      pants,
    );

    // Botas.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x - 53 * scale,
          y + 100 * scale,
          48 * scale,
          18 * scale,
        ),
        Radius.circular(8 * scale),
      ),
      black,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x + 3 * scale,
          y + 100 * scale,
          48 * scale,
          18 * scale,
        ),
        Radius.circular(8 * scale),
      ),
      black,
    );

    // Brazos.
    canvas.drawLine(
      Offset(x - 38 * scale, y - 65 * scale),
      Offset(x - 58 * scale, y - 30 * scale),
      Paint()
        ..color = skin.color
        ..strokeWidth = 23 * scale
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawLine(
      Offset(x + 38 * scale, y - 65 * scale),
      Offset(x + 58 * scale, y - 30 * scale),
      Paint()
        ..color = skin.color
        ..strokeWidth = 23 * scale
        ..strokeCap = StrokeCap.round,
    );

    // Guantes.
    canvas.drawCircle(
      Offset(x - 58 * scale, y - 28 * scale),
      23 * scale,
      red,
    );

    canvas.drawCircle(
      Offset(x + 58 * scale, y - 28 * scale),
      23 * scale,
      red,
    );

    // Reflejos de los guantes.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(x - 63 * scale, y - 35 * scale),
        width: 28 * scale,
        height: 12 * scale,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withOpacity(0.4)
        ..strokeWidth = 3 * scale,
    );

    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(x + 53 * scale, y - 35 * scale),
        width: 28 * scale,
        height: 12 * scale,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withOpacity(0.4)
        ..strokeWidth = 3 * scale,
    );

    // Indicador de rival activo.
    if (active) {
      canvas.drawCircle(
        Offset(x, y - 120 * scale),
        35 * scale,
        Paint()
          ..color = Colors.redAccent.withOpacity(0.5)
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke,
      );
    }

    // Barra de vida decorativa.
    final bar = Rect.fromLTWH(
      x - 50 * scale,
      y + 130 * scale,
      100 * scale,
      9 * scale,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(bar, Radius.circular(5 * scale)),
      Paint()..color = Colors.black,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bar.left,
          bar.top,
          bar.width * (1 - (moves % 10) / 20),
          bar.height,
        ),
        Radius.circular(5 * scale),
      ),
      Paint()..color = Colors.redAccent,
    );
  }

  @override
  bool shouldRepaint(covariant OpponentPainter oldDelegate) => true;
}
