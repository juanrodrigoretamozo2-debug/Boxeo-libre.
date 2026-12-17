import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoxeoLibreApp());
}

class BoxeoLibreApp extends StatelessWidget {
  const BoxeoLibreApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Boxeo Libre',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF080B13),
      colorScheme: const ColorScheme.dark(primary: Colors.greenAccent),
    ),
    home: const BoxeoHome(),
  );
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

  Map<PoseLandmarkType, Offset> body = {};
  Map<PoseLandmarkType, Offset> previous = {};
  bool cameraReady = false, processing = false, detected = false;
  bool training = false, starting = false, guardWasSeen = false;
  int points = 0, combo = 0, level = 1, seconds = 180, moves = 0;
  int opponentHits = 0;
  String status = 'BUSCANDO TU CUERPO';
  String command = 'MOSTRÁ TODO EL CUERPO';
  String action = 'ESPERANDO';
  Timer? clock, startTimer, commandTimer, guardTimer;
  DateTime lastScore = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime lastCommand = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime lastVoice = DateTime.fromMillisecondsSinceEpoch(0);
  int movementCooldown = 0;

  final List<String> commands = [
    'JAB IZQUIERDO', 'CROSS DERECHO', 'GANCHO IZQUIERDO',
    'GANCHO DERECHO', 'UPPERCUT IZQUIERDO', 'UPPERCUT DERECHO',
    'ESQUIVA A LA IZQUIERDA', 'ESQUIVA A LA DERECHA', 'AGACHATE',
    'BLOQUEO ALTO', 'BLOQUEO BAJO', 'PASO ADELANTE',
    'PASO ATRAS', 'COMBINACIÓN LIBRE', 'MOVIMIENTO LIBRE',
    'DOS GOLPES Y VOLVÉ A GUARDIA'
  ];

  @override
  void initState() {
    super.initState();
    setupTts();
    detector = PoseDetector(options: PoseDetectorOptions(mode: PoseDetectionMode.stream));
    setupCamera();
  }

  Future<void> setupTts() async {
    await tts.setLanguage('es-AR');
    await tts.setSpeechRate(0.48);
    await tts.setVolume(1);
    await tts.setPitch(1);
  }

  Future<void> setupCamera() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) {
        setState(() => status = 'NO HAY CÁMARA');
        return;
      }
      final selected = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cams.first,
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
        status = 'COLOCATE A 2 METROS';
      });
      await camera!.startImageStream(processImage);
    } catch (e) {
      if (mounted) {
        setState(() => status = 'ERROR DE CÁMARA: REINICIÁ LA APP');
      }
    }
  }

  Future<void> processImage(CameraImage image) async {
    if (processing || detector == null || camera == null || image.planes.length != 3) return;
    processing = true;
    try {
      final WriteBuffer buffer = WriteBuffer();
      for (final Plane plane in image.planes) {
        buffer.putUint8List(plane.bytes);
      }
      final rotation = InputImageRotationValue.fromRawValue(
        camera!.description.sensorOrientation,
      );
      if (rotation == null) return;
      final input = InputImage.fromBytes(
        bytes: buffer.done().buffer.asUint8List(),
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.yuv420,
          bytesPerRow: image.planes[0].bytesPerRow,
        ),
      );
      final poses = await detector!.processImage(input);
      if (!mounted) return;
      if (poses.isEmpty) {
        setState(() {
          body = {};
          detected = false;
          status = 'BUSCANDO TU CUERPO';
        });
      } else {
        updateBody(poses.first, image.width, image.height);
      }
    } catch (_) {
      // Algunos teléfonos entregan frames incompatibles; se omite ese frame.
    } finally {
      processing = false;
    }
  }

  void updateBody(Pose p, int width, int height) {
    final next = <PoseLandmarkType, Offset>{};
    p.landmarks.forEach((type, lm) {
      if (lm.likelihood > 0.45) {
        next[type] = Offset(lm.x / width, lm.y / height);
      }
    });
    previous = body;
    body = next;
    final full = [
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.leftElbow,
      PoseLandmarkType.rightElbow,
      PoseLandmarkType.leftWrist,
      PoseLandmarkType.rightWrist,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.rightHip,
    ].every(body.containsKey);
    if (!full) {
      status = 'MOSTRÁ TORSO Y BRAZOS';
      setState(() {});
      return;
    }
    detected = true;
    final guard = guardDetected();
    if (!training && guard) {
      if (!guardWasSeen && !starting) {
        guardWasSeen = true;
        starting = true;
        status = 'GUARDIA DETECTADA · 3';
        speak('Guardia detectada. Tres, dos, uno. Preparado.');
        startTimer?.cancel();
        startTimer = Timer(const Duration(seconds: 3), startTraining);
      }
    } else if (!guard) {
      guardWasSeen = false;
      if (starting) {
        starting = false;
        startTimer?.cancel();
        status = 'VOLVÉ A PONERTE EN GUARDIA';
      }
    }
    if (training) analyzeMovement();
    setState(() {});
  }

  bool guardDetected() {
    final ls = body[PoseLandmarkType.leftShoulder];
    final rs = body[PoseLandmarkType.rightShoulder];
    final lw = body[PoseLandmarkType.leftWrist];
    final rw = body[PoseLandmarkType.rightWrist];
    final le = body[PoseLandmarkType.leftElbow];
    final re = body[PoseLandmarkType.rightElbow];
    if ([ls, rs, lw, rw, le, re].any((p) => p == null)) return false;
    final shoulderY = (ls!.dy + rs!.dy) / 2;
    final faceY = body[PoseLandmarkType.nose]?.dy ?? shoulderY - 0.12;
    return lw!.dy < shoulderY + 0.08 &&
        rw!.dy < shoulderY + 0.08 &&
        lw.dy < faceY + 0.20 &&
        rw.dy < faceY + 0.20 &&
        (lw.dx - rw.dx).abs() > 0.04;
  }  double displacement(PoseLandmarkType type) {
    final a = body[type], b = previous[type];
    return a == null || b == null ? 0 : (a - b).distance;
  }

  void analyzeMovement() {
    final now = DateTime.now();
    if (now.difference(lastScore).inMilliseconds < 900) return;
    final left = displacement(PoseLandmarkType.leftWrist);
    final right = displacement(PoseLandmarkType.rightWrist);
    final hip = (displacement(PoseLandmarkType.leftHip) +
        displacement(PoseLandmarkType.rightHip)) / 2;
    final shoulder = (displacement(PoseLandmarkType.leftShoulder) +
        displacement(PoseLandmarkType.rightShoulder)) / 2;
    final strongest = math.max(left, right);
    if (strongest > 0.045 || hip > 0.035 || shoulder > 0.035) {
      lastScore = now;
      final isPunchLike = strongest > 0.065;
      final earned = isPunchLike ? 20 : 10;
      points += earned;
      combo++;
      moves++;
      level = 1 + points ~/ 250;
      action = isPunchLike ? '¡GOLPE ESTIMADO!' : '¡MOVIMIENTO!';
      status = '+$earned PUNTOS · COMBO x$combo';
      if (isPunchLike) opponentHits++;
      if (combo % 4 == 0) speak('Combo $combo. Seguí así.');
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
    speak('Entrenamiento iniciado. Guardia arriba. Vamos.');
    clock?.cancel();
    clock = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        seconds--;
        if (seconds <= 0) {
          seconds = 0;
          t.cancel();
          finishTraining();
        }
      });
    });
    changeCommand();
    commandTimer?.cancel();
    commandTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => changeCommand(),
    );
  }

  void changeCommand() {
    if (!training) return;
    final r = math.Random();
    String next;
    do {
      next = commands[r.nextInt(commands.length)];
    } while (next == command);
    command = next;
    status = '¡TENÉS 3 SEGUNDOS PARA REACCIONAR!';
    speak(command);
    setState(() {});
  }

  Future<void> speak(String text) async {
    final now = DateTime.now();
    if (now.difference(lastVoice).inMilliseconds < 700) return;
    lastVoice = now;
    try {
      await tts.stop();
      await tts.speak(text);
    } catch (_) {}
  }

  void finishTraining() {
    training = false;
    starting = false;
    guardWasSeen = false;
    clock?.cancel();
    commandTimer?.cancel();
    startTimer?.cancel();
    command = 'RONDA TERMINADA';
    status = '¡SUMASTE $points PUNTOS!';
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
      guardWasSeen = false;
      points = 0;
      combo = 0;
      level = 1;
      moves = 0;
      opponentHits = 0;
      seconds = 180;
      command = 'PONETE EN GUARDIA';
      status = 'BUSCANDO TU CUERPO';
    });
    speak('Entrenamiento reiniciado.');
  }

  @override
  void dispose() {
    clock?.cancel();
    commandTimer?.cancel();
    startTimer?.cancel();
    guardTimer?.cancel();
    camera?.dispose();
    detector?.close();
    tts.stop();
    super.dispose();
  }

  String timeText() =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Scaffold(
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

  Widget header() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Row(
      children: [
        const Icon(Icons.sports_mma, color: Colors.redAccent, size: 34),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'BOXEO LIBRE',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Colors.greenAccent,
            ),
          ),
        ),
        Column(
          children: [
            Text(
              timeText(),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text('NIVEL $level'),
          ],
        ),
      ],
    ),
  );

  Widget trainingView() {
    if (!cameraReady || camera == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.greenAccent),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(camera!),
        CustomPaint(
          painter: SkeletonPainter(
            body,
            camera!.description.lensDirection == CameraLensDirection.front,
          ),
        ),
        CustomPaint(painter: FramePainter(detected, training)),
        CustomPaint(
          painter: HumanOpponentPainter(hit: opponentHits, active: training),
        ),
        Positioned(
          top: 10,
          left: 10,
          right: 10,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(.82),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: training ? Colors.greenAccent : Colors.white24,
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
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  command,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: 10,
          left: 10,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(.8),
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
          ),
        ),
        Positioned(
          bottom: 10,
          right: 10,
          child: ElevatedButton.icon(
            onPressed: training ? finishTraining : startTraining,
            style: ElevatedButton.styleFrom(
              backgroundColor: training ? Colors.redAccent : Colors.green,
              foregroundColor: Colors.white,
            ),
            icon: Icon(training ? Icons.stop : Icons.play_arrow),
            label: Text(training ? 'TERMINAR' : 'COMENZAR'),
          ),
        ),
      ],
    );
  }

  Widget footer() => Container(
    color: const Color(0xFF101827),
    padding: const EdgeInsets.all(6),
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
}class SkeletonPainter extends CustomPainter {
  final Map<PoseLandmarkType, Offset> points;
  final bool mirror;
  SkeletonPainter(this.points, this.mirror);

  @override
  void paint(Canvas canvas, Size size) {
    Offset? p(PoseLandmarkType t) {
      final v = points[t];
      if (v == null) return null;
      return Offset(
        (mirror ? 1 - v.dx : v.dx) * size.width,
        v.dy * size.height,
      );
    }

    const links = [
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
      ..color = Colors.greenAccent.withOpacity(.25)
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;

    final line = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    for (final l in links) {
      final a = p(l[0]), b = p(l[1]);
      if (a != null && b != null) {
        canvas.drawLine(a, b, glow);
        canvas.drawLine(a, b, line);
      }
    }

    for (final t in points.keys) {
      final q = p(t);
      if (q != null) {
        canvas.drawCircle(q, 5, Paint()..color = Colors.greenAccent);
      }
    }

    final head = p(PoseLandmarkType.nose);
    if (head != null) {
      canvas.drawCircle(
        head,
        18,
        Paint()
          ..color = Colors.greenAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SkeletonPainter oldDelegate) => true;
}

class FramePainter extends CustomPainter {
  final bool detected, active;
  FramePainter(this.detected, this.active);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = active
          ? Colors.greenAccent
          : detected
              ? Colors.lightGreenAccent
              : Colors.orangeAccent
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final r = Rect.fromLTWH(
      size.width * .12,
      size.height * .08,
      size.width * .76,
      size.height * .84,
    );

    const c = 30.0;

    for (final pair in [
      [r.topLeft, r.topLeft + const Offset(c, 0)],
      [r.topLeft, r.topLeft + const Offset(0, c)],
      [r.topRight, r.topRight - const Offset(c, 0)],
      [r.topRight, r.topRight + const Offset(0, c)],
      [r.bottomLeft, r.bottomLeft + const Offset(c, 0)],
      [r.bottomLeft, r.bottomLeft - const Offset(0, c)],
      [r.bottomRight, r.bottomRight - const Offset(c, 0)],
      [r.bottomRight, r.bottomRight - const Offset(0, c)],
    ]) {
      canvas.drawLine(pair[0], pair[1], paint);
    }
  }

  @override
  bool shouldRepaint(covariant FramePainter oldDelegate) => true;
}

// Rival ilustrado con anatomía humana estilizada.
// Reacciona al contador de golpes estimados.
class HumanOpponentPainter extends CustomPainter {
  final int hit;
  final bool active;

  HumanOpponentPainter({required this.hit, required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 390;
    final x = size.width * .78;
    final y = size.height * .59;
    final reaction = hit.isOdd ? -9.0 : 9.0;
    final lean = hit > 0 ? reaction * s : 0.0;

    final skin = Paint()..color = const Color(0xFFB77A57);
    final shirt = Paint()..color = const Color(0xFF25364F);
    final shorts = Paint()..color = const Color(0xFF111827);
    final glove = Paint()
      ..color = hit > 0 && hit % 3 == 0
          ? Colors.orangeAccent
          : const Color(0xFFE53935);
    final dark = Paint()..color = const Color(0xFF080B13);

    final limb = Paint()
      ..color = const Color(0xFFB77A57)
      ..strokeWidth = 18 * s
      ..strokeCap = StrokeCap.round;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, y + 100 * s),
        width: 100 * s,
        height: 18 * s,
      ),
      Paint()..color = Colors.black.withOpacity(.45),
    );

    // Piernas y zapatillas
    canvas.drawLine(
      Offset(x - 15 * s, y + 28 * s),
      Offset(x - 25 * s, y + 94 * s),
      Paint()
        ..color = shorts.color
        ..strokeWidth = 25 * s
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawLine(
      Offset(x + 15 * s, y + 28 * s),
      Offset(x + 27 * s, y + 94 * s),
      Paint()
        ..color = shorts.color
        ..strokeWidth = 25 * s
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawLine(
      Offset(x - 25 * s, y + 94 * s),
      Offset(x - 42 * s, y + 103 * s),
      Paint()
        ..color = dark.color
        ..strokeWidth = 17 * s
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawLine(
      Offset(x + 27 * s, y + 94 * s),
      Offset(x + 44 * s, y + 103 * s),
      Paint()
        ..color = dark.color
        ..strokeWidth = 17 * s
        ..strokeCap = StrokeCap.round,
    );

    // Torso, cuello y cabeza
    final torso = Path()
      ..moveTo(x - 34 * s, y - 70 * s)
      ..lineTo(x + 34 * s, y - 70 * s)
      ..lineTo(x + 45 * s, y + 30 * s)
      ..lineTo(x - 45 * s, y + 30 * s)
      ..close();

    canvas.drawPath(torso, shirt);

    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(x, y - 77 * s),
        width: 15 * s,
        height: 22 * s,
      ),
      skin,
    );

    canvas.drawCircle(Offset(x + lean, y - 112 * s), 23 * s, skin);

    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(x + lean, y - 120 * s),
        width: 47 * s,
        height: 29 * s,
      ),
      math.pi,
      math.pi,
      true,
      dark,
    );

    // Brazos en guardia
    canvas.drawLine(
      Offset(x - 30 * s, y - 57 * s),
      Offset(x - 45 * s, y - 27 * s),
      limb,
    );

    canvas.drawLine(
      Offset(x + 30 * s, y - 57 * s),
      Offset(x + 45 * s, y - 27 * s),
      limb,
    );

    canvas.drawCircle(Offset(x - 48 * s, y - 25 * s), 20 * s, glove);
    canvas.drawCircle(Offset(x + 48 * s, y - 25 * s), 20 * s, glove);

    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(x - 52 * s, y - 31 * s),
        width: 24 * s,
        height: 9 * s,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withOpacity(.45)
        ..strokeWidth = 2 * s,
    );

    // Contorno y barra de energía
    if (active) {
      canvas.drawCircle(
        Offset(x + lean, y - 112 * s),
        30 * s,
        Paint()
          ..color = hit > 0
              ? Colors.orangeAccent.withOpacity(.7)
              : Colors.redAccent.withOpacity(.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * s,
      );
    }

    final bar = Rect.fromLTWH(x - 45 * s, y + 120 * s, 90 * s, 8 * s);

    canvas.drawRRect(
      RRect.fromRectAndRadius(bar, Radius.circular(4 * s)),
      Paint()..color = Colors.black,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bar.left,
          bar.top,
          bar.width * (1 - (hit % 20) / 25),
          bar.height,
        ),
        Radius.circular(4 * s),
      ),
      Paint()..color = Colors.redAccent,
    );
  }

  @override
  bool shouldRepaint(covariant HumanOpponentPainter oldDelegate) =>
      oldDelegate.hit != hit || oldDelegate.active != active;
}
