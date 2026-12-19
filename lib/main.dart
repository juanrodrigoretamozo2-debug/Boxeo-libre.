
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoxeoLibreApp());
}

class BoxeoLibreApp extends StatelessWidget {
  const BoxeoLibreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Boxeo Libre 3D Deluxe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF10141B),
        colorScheme: const ColorScheme.dark(
          primary: Colors.redAccent,
          secondary: Colors.orangeAccent,
        ),
      ),
      home: const BoxingGame(),
    );
  }
}

class Exercise {
  final String name;
  final String instruction;
  final String type;

  const Exercise(this.name, this.instruction, this.type);
}

class BoxingGame extends StatefulWidget {
  const BoxingGame({super.key});

  @override
  State<BoxingGame> createState() => _BoxingGameState();
}

class _BoxingGameState extends State<BoxingGame> {
  final FlutterTts tts = FlutterTts();

  final List<Exercise> exercises = const [
    Exercise('GUARDIA', 'Colocá los puños frente a tu rostro', 'guard'),
    Exercise('JAB', 'Lanzá un golpe recto con tu mano delantera', 'jab'),
    Exercise('CROSS', 'Lanzá un golpe recto con tu mano trasera', 'cross'),
    Exercise('GANCHO', 'Realizá un golpe lateral', 'hook'),
    Exercise('UPPERCUT', 'Lanzá un golpe ascendente', 'upper'),
    Exercise('BLOQUEO', 'Subí los brazos y protegé tu rostro', 'block'),
    Exercise('ESQUIVE', 'Mové tu torso hacia un costado', 'dodge'),
    Exercise('PASO LATERAL', 'Desplazate hacia un costado', 'side'),
    Exercise('DESPLAZAMIENTO', 'Mové tus piernas manteniendo la guardia', 'move'),
    Exercise('JAB Y CROSS', 'Realizá dos golpes rectos seguidos', 'combo'),
    Exercise('GANCHO DOBLE', 'Realizá dos golpes laterales', 'doublehook'),
    Exercise('SALTO DE SOGA', 'Saltá suavemente manteniendo el ritmo', 'jump'),
    Exercise('GUARDIA Y ESQUIVE', 'Protegete y mové tu torso', 'defend'),
    Exercise('COMBINACIÓN FINAL', 'Golpeá y desplazate manteniendo la guardia', 'final'),
  ];

  CameraController? cameraController;
  PoseDetector? poseDetector;

  bool cameraReady = false;
  bool cameraEnabled = false;
  bool processingFrame = false;
  bool gameStarted = false;
  bool waitingForGuard = true;
  bool countdownRunning = false;
  bool exerciseFinished = false;
  bool reviewing = false;

  int exerciseIndex = 0;
  int attempts = 0;
  int score = 0;
  int level = 1;
  int combo = 0;
  int countdown = 3;

  double stamina = 100;
  double wristLeftY = 0;
  double wristRightY = 0;
  double shoulderLeftY = 0;
  double shoulderRightY = 0;
  double hipCenterX = 0;
  double hipCenterY = 0;
  double headX = 0;
  double headY = 0;

  String message = 'PREPARATE PARA ENTRENAR';
  String feedback = 'Colocate frente a la cámara';
  String status = 'CÁMARA DESACTIVADA';

  final List<int> failedExercises = [];
  final List<int> completedExercises = [];

  Timer? countdownTimer;
  Timer? restTimer;

  Exercise get currentExercise => exercises[exerciseIndex];

  @override
  void initState() {
    super.initState();
    configureVoice();
    initializeCamera();
  }

  Future<void> configureVoice() async {
    await tts.setLanguage('es-ES');
    await tts.setSpeechRate(0.47);
    await tts.setPitch(0.9);
    await tts.setVolume(1);
  }

  Future<void> speak(String text) async {
    try {
      await tts.stop();
      await tts.speak(text);
    } catch (_) {}
  }

  Future<void> initializeCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        setState(() => status = 'NO HAY CÁMARA DISPONIBLE');
        return;
      }

      final selectedCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      cameraController = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await cameraController!.initialize();

      poseDetector = PoseDetector(
        options: PoseDetectorOptions(
          mode: PoseDetectionMode.stream,
        ),
      );

      if (mounted) {
        setState(() {
          cameraReady = true;
          cameraEnabled = true;
          status = 'CÁMARA LISTA';
        });
      }

      await cameraController!.startImageStream(processCameraImage);
    } catch (e) {
      if (mounted) {
        setState(() {
          cameraEnabled = false;
          status = 'NO SE PUDO INICIAR LA CÁMARA';
        });
      }
    }
  }

  Future<void> processCameraImage(CameraImage image) async {
    if (processingFrame || poseDetector == null) return;

    processingFrame = true;

    try {
      final WriteBuffer allBytes = WriteBuffer();

      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }

      final bytes = allBytes.done().buffer.asUint8List();

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(
            image.width.toDouble(),
            image.height.toDouble(),
          ),
          rotation: InputImageRotation.rotation0deg,
          format: InputImageFormat.yuv420,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );

      final poses = await poseDetector!.processImage(inputImage);

      if (poses.isNotEmpty) {
        analyzePose(poses.first);
      } else {
        if (mounted) {
          setState(() {
            feedback = 'MOSTRÁ TU CUERPO COMPLETO';
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          feedback = 'AJUSTÁ LA POSICIÓN FRENTE A LA CÁMARA';
        });
      }
    }

    processingFrame = false;
  }

  void analyzePose(Pose pose) {
    final leftShoulder =
        pose.landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder =
        pose.landmarks[PoseLandmarkType.rightShoulder];
    final leftWrist =
        pose.landmarks[PoseLandmarkType.leftWrist];
    final rightWrist =
        pose.landmarks[PoseLandmarkType.rightWrist];
    final leftHip =
        pose.landmarks[PoseLandmarkType.leftHip];
    final rightHip =
        pose.landmarks[PoseLandmarkType.rightHip];
    final nose = pose.landmarks[PoseLandmarkType.nose];

    if (leftShoulder == null ||
        rightShoulder == null ||
        leftWrist == null ||
        rightWrist == null ||
        leftHip == null ||
        rightHip == null) {
      return;
    }

    wristLeftY = leftWrist.y;
    wristRightY = rightWrist.y;
    shoulderLeftY = leftShoulder.y;
    shoulderRightY = rightShoulder.y;

    hipCenterX = (leftHip.x + rightHip.x) / 2;
    hipCenterY = (leftHip.y + rightHip.y) / 2;

    if (nose != null) {
      headX = nose.x;
      headY = nose.y;
    }

    final leftGuard = leftWrist.y < leftShoulder.y;
    final rightGuard = rightWrist.y < rightShoulder.y;

    final inGuard = leftGuard && rightGuard;

    if (waitingForGuard && inGuard && !countdownRunning) {
      beginCountdown();
      return;
    }

    if (!gameStarted || countdownRunning || exerciseFinished) {
      return;
    }

    detectExercise(
      leftWrist,
      rightWrist,
      leftShoulder,
      rightShoulder,
      hipCenterX,
      hipCenterY,
    );
  }

  void beginCountdown() {
    countdownRunning = true;
    waitingForGuard = false;
    countdown = 3;

    speak('Guardia detectada. Preparado.');

    countdownTimer?.cancel();

    countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (countdown > 1) {
          countdown--;
          speak('$countdown');
          if (mounted) setState(() {});
        } else {
          timer.cancel();
          countdown = 0;

          setState(() {
            countdownRunning = false;
            gameStarted = true;
            message = '¡A ENTRENAR!';
            feedback = 'Realizá el movimiento indicado';
          });

          speak('Uno. ¡Comenzamos!');

          announceExercise();
        }
      },
    );

    setState(() {});
  }

  void announceExercise() {
    if (!gameStarted || exerciseIndex >= exercises.length) {
      finishLevel();
      return;
    }

    final exercise = currentExercise;

    message = exercise.name;
    feedback = exercise.instruction;

    speak(exercise.instruction);

    setState(() {});
  }

  void detectExercise(
    PoseLandmark leftWrist,
    PoseLandmark rightWrist,
    PoseLandmark leftShoulder,
    PoseLandmark rightShoulder,
    double centerX,
    double centerY,
  ) {
    bool detected = false;

    switch (currentExercise.type) {
      case 'guard':
        detected =
            leftWrist.y < leftShoulder.y &&
            rightWrist.y < rightShoulder.y;
        break;

      case 'jab':
      case 'cross':
        detected =
            leftWrist.y < leftShoulder.y - 25 ||
            rightWrist.y < rightShoulder.y - 25;
        break;

      case 'hook':
      case 'doublehook':
        detected =
            (leftWrist.x - leftShoulder.x).abs() > 65 ||
            (rightWrist.x - rightShoulder.x).abs() > 65;
        break;

      case 'upper':
        detected =
            leftWrist.y < leftShoulder.y - 40 ||
            rightWrist.y < rightShoulder.y - 40;
        break;

      case 'block':
        detected =
            leftWrist.y < leftShoulder.y &&
            rightWrist.y < rightShoulder.y;
        break;

      case 'dodge':
      case 'defend':
        detected = (centerX - hipCenterX).abs() > 30;
        break;

      case 'side':
        detected = (centerX - hipCenterX).abs() > 50;
        break;

      case 'move':
        detected =
            (leftWrist.x - rightWrist.x).abs() > 80;
        break;

      case 'combo':
      case 'final':
        detected =
            leftWrist.y < leftShoulder.y - 25 &&
            rightWrist.y < rightShoulder.y - 25;
        break;

      case 'jump':
        detected =
            (leftWrist.y < leftShoulder.y - 30) &&
            (rightWrist.y < rightShoulder.y - 30);
        break;
    }

    if (detected) {
      correctExercise();
    }
  }

  void correctExercise() {
    if (exerciseFinished) return;

    exerciseFinished = true;
    attempts++;
    score += 100;
    combo++;
    stamina = math.max(0, stamina - 4);

    completedExercises.add(exerciseIndex);

    message = '¡EXCELENTE!';
    feedback = 'Movimiento correcto';

    speak('¡Excelente! Muy buen movimiento.');

    setState(() {});

    restTimer?.cancel();

    restTimer = Timer(
      const Duration(seconds: 2),
      nextExercise,
    );
  }

  void wrongExercise() {
    if (exerciseFinished) return;

    attempts++;

    combo = 0;

    message = '¡INTENTALO OTRA VEZ!';
    feedback = 'Movimiento incorrecto. Intento $attempts de 3';

    speak('Ese movimiento no salió bien. Intentá nuevamente.');

    if (attempts >= 3) {
      failedExercises.add(exerciseIndex);

      message = 'MOVIMIENTO PENDIENTE';
      feedback = 'Lo repasaremos al final del nivel';

      speak('Seguimos. Este movimiento queda pendiente para el repaso.');

      restTimer?.cancel();

      restTimer = Timer(
        const Duration(seconds: 3),
        nextExercise,
      );
    }

    setState(() {});
  }

  void nextExercise() {
    exerciseFinished = false;
    attempts = 0;

    exerciseIndex++;

    if (exerciseIndex >= exercises.length) {
      finishLevel();
      return;
    }

    announceExercise();

    setState(() {});
  }

  void finishLevel() {
    gameStarted = false;
    exerciseFinished = false;

    if (failedExercises.isNotEmpty && !reviewing) {
      reviewing = true;

      final firstFailed = failedExercises.first;

      exerciseIndex = firstFailed;

      message = 'REPASO FINAL';
      feedback = 'Vamos a practicar los movimientos pendientes';

      speak('Terminaste el nivel. Ahora vamos a repasar los movimientos que faltaron.');

      setState(() {});
      return;
    }

    level++;
    exerciseIndex = 0;
    failedExercises.clear();
    completedExercises.clear();
    reviewing = false;
    stamina = 100;

    message = '¡NIVEL COMPLETADO!';
    feedback = 'Preparado para el próximo entrenamiento';

    speak('Felicitaciones. Nivel completado.');

    setState(() {});
  }

  void startGameManually() {
    if (!cameraReady) {
      speak('Esperando cámara');
      return;
    }

    waitingForGuard = true;
    gameStarted = false;
    countdownRunning = false;
    exerciseFinished = false;
    exerciseIndex = 0;
    attempts = 0;
    reviewing = false;
    failedExercises.clear();
    completedExercises.clear();

    message = 'COLOCATE EN GUARDIA';
    feedback = 'La cámara detectará tu posición inicial';

    speak('Colocate en guardia para comenzar');

    setState(() {});
  }

  @override
  void dispose() {
    countdownTimer?.cancel();
    restTimer?.cancel();
    cameraController?.dispose();
    poseDetector?.close();
    tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: GymPainter(),
              ),
            ),

            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xAA080B10),
                      Color(0x33000000),
                      Color(0xCC080B10),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: header(),
            ),

            Positioned(
              top: 95,
              left: 12,
              right: 12,
              child: exercisePanel(),
            ),

            Positioned(
              left: 12,
              right: 12,
              bottom: 140,
              child: cameraPanel(),
            ),

            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: controls(),
            ),

            if (countdownRunning)
              Positioned.fill(
                child: Container(
                  color: Colors.black54,
                  child: Center(
                    child: Text(
                      countdown.toString(),
                      style: const TextStyle(
                        fontSize: 110,
                        fontWeight: FontWeight.w900,
                        color: Colors.orangeAccent,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget header() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.redAccent),
      ),
      child: Row(
        children: [
          const Icon(Icons.sports_mma, color: Colors.redAccent, size: 32),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'BOXEO LIBRE 3D DELUXE',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
          ),
          Text('LV $level'),
          const SizedBox(width: 10),
          Text('$score PTS'),
        ],
      ),
    );
  }

  Widget exercisePanel() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orangeAccent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Colors.orangeAccent,
            ),
          ),
          const SizedBox(height: 6),
          Text(feedback),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: stamina / 100,
            color: Colors.redAccent,
            backgroundColor: Colors.grey.shade800,
          ),
          const SizedBox(height: 5),
          Text('ENERGÍA ${stamina.toInt()}%'),
          const SizedBox(height: 5),
          Text('INTENTOS: $attempts / 3'),
        ],
      ),
    );
  }

  Widget cameraPanel() {
    if (cameraController == null ||
        !cameraReady ||
        !cameraController!.value.isInitialized) {
      return Container(
        height: 140,
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24),
        ),
        child: Center(
          child: Text(status),
        ),
      );
    }

    return Container(
      height: 160,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.greenAccent),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(cameraController!),
          Container(
            alignment: Alignment.bottomCenter,
            color: Colors.black26,
            padding: const EdgeInsets.all(8),
            child: const Text(
              'RECONOCIMIENTO CORPORAL',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.greenAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget controls() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.redAccent),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: startGameManually,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('INICIAR ENTRENAMIENTO'),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: wrongExercise,
                child: const Text('REPETIR'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            status,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.greenAccent,
            ),
          ),
        ],
      ),
    );
  }
}

class GymPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF252D38),
          Color(0xFF11151C),
          Color(0xFF050609),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      bg,
    );

    final floor = Paint()
      ..color = const Color(0xFF343A42);

    final floorPath = Path()
      ..moveTo(0, size.height * 0.62)
      ..lineTo(size.width, size.height * 0.62)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(floorPath, floor);

    final grid = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..strokeWidth = 1;

    for (int i = 0; i < 12; i++) {
      final y = size.height * 0.62 +
          (size.height * 0.38) * i / 12;

      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        grid,
      );
    }

    for (int i = 0; i < 8; i++) {
      canvas.drawLine(
        Offset(size.width / 2, size.height * 0.62),
        Offset(size.width * i / 8, size.height),
        grid,
      );
    }

    drawBag(
      canvas,
      Offset(size.width * 0.16, size.height * 0.37),
      0.8,
      const Color(0xFF191D23),
    );

    drawBag(
      canvas,
      Offset(size.width * 0.34, size.height * 0.40),
      0.58,
      const Color(0xFF6C1018),
    );

    drawBag(
      canvas,
      Offset(size.width * 0.79, size.height * 0.39),
      0.68,
      const Color(0xFF282D35),
    );

    drawBag(
      canvas,
      Offset(size.width * 0.91, size.height * 0.42),
      0.48,
      const Color(0xFF8B151E),
    );

    drawOpponent(
      canvas,
      Offset(size.width * 0.63, size.height * 0.49),
      0.9,
    );

    drawRope(canvas, size);
  }

  void drawBag(
    Canvas canvas,
    Offset center,
    double scale,
    Color color,
  ) {
    final width = 35 * scale;
    final height = 105 * scale;

    final ropePaint = Paint()
      ..color = Colors.grey.shade500
      ..strokeWidth = 3;

    canvas.drawLine(
      Offset(center.dx, center.dy - height),
      Offset(center.dx, center.dy - height * 0.75),
      ropePaint,
    );

    final bagPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          color,
          color.withOpacity(0.65),
          Colors.black,
        ],
      ).createShader(
        Rect.fromCenter(
          center: center,
          width: width,
          height: height,
        ),
      );

    final rect = Rect.fromCenter(
      center: center,
      width: width,
      height: height,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect,
        Radius.circular(width * 0.4),
      ),
      bagPaint,
    );

    final seam = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(center.dx - width * 0.3, center.dy - height * 0.2),
      Offset(center.dx + width * 0.3, center.dy - height * 0.2),
      seam,
    );
  }

  void drawOpponent(
    Canvas canvas,
    Offset center,
    double scale,
  ) {
    final bodyPaint = Paint()
      ..color = const Color(0xAA9B9FA8);

    final glovePaint = Paint()
      ..color = const Color(0xFF65141A);

    canvas.drawCircle(
      Offset(center.dx, center.dy - 95 * scale),
      24 * scale,
      bodyPaint,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - 25 * scale),
        width: 58 * scale,
        height: 90 * scale,
      ),
      bodyPaint,
    );

    canvas.drawLine(
      Offset(center.dx - 18 * scale, center.dy - 50 * scale),
      Offset(center.dx - 48 * scale, center.dy - 8 * scale),
      bodyPaint..strokeWidth = 16 * scale,
    );

    canvas.drawLine(
      Offset(center.dx + 18 * scale, center.dy - 50 * scale),
      Offset(center.dx + 48 * scale, center.dy - 8 * scale),
      bodyPaint..strokeWidth = 16 * scale,
    );

    canvas.drawCircle(
      Offset(center.dx - 48 * scale, center.dy - 8 * scale),
      15 * scale,
      glovePaint,
    );

    canvas.drawCircle(
      Offset(center.dx + 48 * scale, center.dy - 8 * scale),
      15 * scale,
      glovePaint,
    );

    canvas.drawLine(
      Offset(center.dx - 15 * scale, center.dy + 20 * scale),
      Offset(center.dx - 25 * scale, center.dy + 95 * scale),
      bodyPaint..strokeWidth = 19 * scale,
    );

    canvas.drawLine(
      Offset(center.dx + 15 * scale, center.dy + 20 * scale),
      Offset(center.dx + 25 * scale, center.dy + 95 * scale),
      bodyPaint..strokeWidth = 19 * scale,
    );
  }

  void drawRope(Canvas canvas, Size size) {
    final ropePaint = Paint()
      ..color = Colors.white70
      ..strokeWidth = 2;

    final center = Offset(
      size.width * 0.42,
      size.height * 0.78,
    );

    final rect = Rect.fromCenter(
      center: center,
      width: 115,
      height: 100,
    );

    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      ropePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
