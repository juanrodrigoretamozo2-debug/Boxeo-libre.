import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoxeoLibreApp());
}

class BoxeoLibreApp extends StatelessWidget {
  const BoxeoLibreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Boxeo Libre 6.0',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080D0A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF39E879),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const BoxeoHome(),
    );
  }
}

enum GameMode { libre, tecnica, historia }

class BoxeoHome extends StatefulWidget {
  const BoxeoHome({super.key});

  @override
  State<BoxeoHome> createState() => _BoxeoHomeState();
}

class _BoxeoHomeState extends State<BoxeoHome>
    with WidgetsBindingObserver {
  CameraController? _camera;
  PoseDetector? _poseDetector;
  final FlutterTts _tts = FlutterTts();

  bool _cameraReady = false;
  bool _processing = false;
  bool _starting = false;
  bool _running = false;
  bool _paused = false;

  GameMode _mode = GameMode.libre;

  String _status = 'Elegí un modo y preparate';
  String _lastMove = '—';

  int _level = 1;
  int _score = 0;
  int _combo = 0;
  int _levelHits = 0;
  int _targetHits = 8;
  int _countdown = 0;

  DateTime _lastFrame =
      DateTime.fromMillisecondsSinceEpoch(0);

  DateTime _lastMoveTime =
      DateTime.fromMillisecondsSinceEpoch(0);

  double? _previousLeftWristX;
  double? _previousRightWristX;
  double? _previousLeftWristY;
  double? _previousRightWristY;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initTts();
    _initPoseDetector();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('es-AR');
    await _tts.setSpeechRate(0.48);
    await _tts.setPitch(1.0);
    await _tts.awaitSpeakCompletion(true);
  }

  void _initPoseDetector() {
    _poseDetector = PoseDetector(
      options: PoseDetectorOptions(
        model: PoseDetectionModel.base,
        mode: PoseDetectionMode.stream,
      ),
    );
  }

  Future<void> _openCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        _say('No encuentro una cámara disponible.');

        setState(() {
          _status = 'No hay cámara disponible';
        });

        return;
      }

      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      _camera = controller;

      setState(() {
        _cameraReady = true;
      });

      await controller.startImageStream(
        _processCameraImage,
      );

      setState(() {
        _status =
            'Mostrá el cuerpo completo a la cámara';
      });

      _say(
        'Mostrá tu cuerpo completo frente a la cámara. '
        'Cuando estés bien ubicado, comenzaremos.',
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = 'Error al iniciar cámara';
        });
      }

      _say(
        'No pude iniciar la cámara. Revisá los permisos.',
      );
    }
  }

  Future<void> _processCameraImage(
    CameraImage image,
  ) async {
    if (_processing ||
        _paused ||
        !_cameraReady ||
        _poseDetector == null) {
      return;
    }

    final now = DateTime.now();

    if (now.difference(_lastFrame).inMilliseconds < 140) {
      return;
    }

    _lastFrame = now;
    _processing = true;

    try {
      final camera = _camera;

      if (camera == null) return;

      final rotation =
          InputImageRotationValue.fromRawValue(
        camera.description.sensorOrientation,
      ) ??
          InputImageRotation.rotation0deg;

      final format =
          InputImageFormatValue.fromRawValue(
        image.format.raw,
      );

      if (format != InputImageFormat.nv21 &&
          format != InputImageFormat.yuv_420_888) {
        return;
      }

      final bytes = _yuv420ToNv21(image);

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(
            image.width.toDouble(),
            image.height.toDouble(),
          ),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.width,
        ),
      );

      final poses =
          await _poseDetector!.processImage(inputImage);

      if (poses.isNotEmpty) {
        _handlePose(poses.first);
      }
    } catch (_) {
      // Puede haber frames incompatibles ocasionales.
    } finally {
      _processing = false;
    }
  }

  Uint8List _yuv420ToNv21(CameraImage image) {
    final width = image.width;
    final height = image.height;

    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final out = Uint8List(
      width * height + width * height ~/ 2,
    );

    var outIndex = 0;

    for (var row = 0; row < height; row++) {
      final rowStart = row * yPlane.bytesPerRow;

      for (var col = 0; col < width; col++) {
        out[outIndex++] =
            yPlane.bytes[rowStart + col];
      }
    }

    final chromaHeight = height ~/ 2;
    final chromaWidth = width ~/ 2;

    for (var row = 0; row < chromaHeight; row++) {
      for (var col = 0; col < chromaWidth; col++) {
        final uIndex = row * uPlane.bytesPerRow +
            col * (uPlane.bytesPerPixel ?? 1);

        final vIndex = row * vPlane.bytesPerRow +
            col * (vPlane.bytesPerPixel ?? 1);

        out[outIndex++] = vPlane.bytes[vIndex];
        out[outIndex++] = uPlane.bytes[uIndex];
      }
    }

    return out;
  }

  void _handlePose(Pose pose) {
    final nose =
        pose.landmarks[PoseLandmarkType.nose];

    final leftShoulder =
        pose.landmarks[PoseLandmarkType.leftShoulder];

    final rightShoulder =
        pose.landmarks[PoseLandmarkType.rightShoulder];

    final leftHip =
        pose.landmarks[PoseLandmarkType.leftHip];

    final rightHip =
        pose.landmarks[PoseLandmarkType.rightHip];

    final leftWrist =
        pose.landmarks[PoseLandmarkType.leftWrist];

    final rightWrist =
        pose.landmarks[PoseLandmarkType.rightWrist];

    final leftElbow =
        pose.landmarks[PoseLandmarkType.leftElbow];

    final rightElbow =
        pose.landmarks[PoseLandmarkType.rightElbow];

    final leftKnee =
        pose.landmarks[PoseLandmarkType.leftKnee];

    final rightKnee =
        pose.landmarks[PoseLandmarkType.rightKnee];

    final leftAnkle =
        pose.landmarks[PoseLandmarkType.leftAnkle];

    final rightAnkle =
        pose.landmarks[PoseLandmarkType.rightAnkle];

    final fullBody = [
      nose,
      leftShoulder,
      rightShoulder,
      leftHip,
      rightHip,
      leftWrist,
      rightWrist,
      leftKnee,
      rightKnee,
      leftAnkle,
      rightAnkle,
    ].every(
      (p) => p != null && p.likelihood > 0.45,
    );

    if (fullBody && !_starting && !_running) {
      _starting = true;

      _status =
          '¡Posición correcta! Prepará la guardia';

      if (mounted) {
        setState(() {});
      }

      _beginCountdown();
    }

    if (!_running ||
        _paused ||
        leftWrist == null ||
        rightWrist == null ||
        leftShoulder == null ||
        rightShoulder == null ||
        leftElbow == null ||
        rightElbow == null) {
      return;
    }

    final now = DateTime.now();

    final leftDx = _previousLeftWristX == null
        ? 0
        : leftWrist.x - _previousLeftWristX!;

    final rightDx = _previousRightWristX == null
        ? 0
        : rightWrist.x - _previousRightWristX!;

    final leftDy = _previousLeftWristY == null
        ? 0
        : leftWrist.y - _previousLeftWristY!;

    final rightDy = _previousRightWristY == null
        ? 0
        : rightWrist.y - _previousRightWristY!;

    final shoulderWidth = math.max(
      40.0,
      (leftShoulder.x - rightShoulder.x).abs(),
    );

    final punchThreshold = shoulderWidth * 0.20;

    String? move;

    if (leftDx.abs() > punchThreshold &&
        leftDx.sign != 0) {
      move = 'JAB';
    } else if (rightDx.abs() > punchThreshold &&
        rightDx.sign != 0) {
      move = 'CROSS';
    } else if (leftDy < -punchThreshold ||
        rightDy < -punchThreshold) {
      move = 'UPPERCUT';
    } else if (nose != null &&
        leftWrist.y < nose.y &&
        rightWrist.y < nose.y &&
        (leftWrist.x - rightWrist.x).abs() <
            shoulderWidth * 0.65) {
      move = 'GUARDIA';
    } else if (leftHip != null &&
        rightHip != null &&
        leftKnee != null &&
        rightKnee != null &&
        leftAnkle != null &&
        rightAnkle != null &&
        ((leftKnee.y - leftHip.y) > 15 ||
            (rightKnee.y - rightHip.y) > 15)) {
      move = 'AGACHAMIENTO';
    }

    if (move != null &&
        now.difference(_lastMoveTime).inMilliseconds >
            650) {
      _lastMoveTime = now;
      _lastMove = move;

      if (move == 'JAB' ||
          move == 'CROSS' ||
          move == 'UPPERCUT') {
        _levelHits++;
        _score += 10;
        _combo++;

        if (_combo > 1) {
          _score += _combo * 2;
        }

        if (_levelHits >= _targetHits) {
          _completeLevel();
        }
      } else {
        _combo = 0;
      }

      if (mounted) {
        setState(() {});
      }
    }

    _previousLeftWristX = leftWrist.x;
    _previousRightWristX = rightWrist.x;
    _previousLeftWristY = leftWrist.y;
    _previousRightWristY = rightWrist.y;
  }

  Future<void> _beginCountdown() async {
    await _say(
      'Posición correcta. ¿Estás listo? '
      'Mantené la guardia.',
    );

    for (var i = 3; i >= 1; i--) {
      if (!mounted || _paused) return;

      setState(() {
        _countdown = i;
        _status = 'Comenzamos en $i';
      });

      await _say('$i');

      await Future.delayed(
        const Duration(milliseconds: 650),
      );
    }

    if (!mounted) return;

    setState(() {
      _countdown = 0;
      _running = true;
      _starting = false;
      _status =
          '¡A boxear! Completá $_targetHits golpes';
    });

    await _say(
      '¡Vamos! Nivel $_level. '
      'Completá $_targetHits golpes.',
    );
  }

  Future<void> _completeLevel() async {
    if (!_running) return;

    _running = false;
    _starting = false;

    _level++;
    _levelHits = 0;
    _targetHits = 8 + (_level - 1) * 3;
    _combo = 0;

    if (mounted) {
      setState(() {
        _status =
            '¡Nivel superado! Preparando el nivel $_level';
      });
    }

    await _say(
      '¡Excelente! Nivel superado. '
      'Nivel $_level. Preparado.',
    );

    await Future.delayed(
      const Duration(seconds: 2),
    );

    if (!mounted || _paused) return;

    _starting = true;
    await _beginCountdown();
  }

  Future<void> _say(String text) async {
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  void _selectMode(GameMode mode) {
    setState(() {
      _mode = mode;
      _level = 1;
      _score = 0;
      _combo = 0;
      _levelHits = 0;
      _targetHits = 8;
      _running = false;
      _starting = false;
      _paused = false;
      _status = 'Preparando cámara';
    });

    if (!_cameraReady) {
      _openCamera();
    } else {
      _say(
        'Modo seleccionado. Mostrá tu cuerpo completo '
        'y prepará la guardia.',
      );

      setState(() {
        _status =
            'Mostrá el cuerpo completo y prepará la guardia';
      });
    }
  }

  void _togglePause() {
    setState(() {
      _paused = !_paused;

      if (_paused) {
        _running = false;
        _starting = false;
        _status = 'Entrenamiento pausado';
      } else {
        _status =
            'Volvé a colocarte frente a la cámara';
      }
    });

    _say(
      _paused
          ? 'Pausa.'
          : 'Cuando estés listo, retomamos.',
    );
  }

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _camera?.stopImageStream().catchError((_) {});
      _camera?.dispose();
      _camera = null;
      _cameraReady = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    _poseDetector?.close();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _cameraReady
            ? _buildTraining()
            : _buildMenu(),
      ),
    );
  }

  Widget _buildMenu() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),

          const Icon(
            Icons.sports_mma,
            size: 82,
            color: Color(0xFF39E879),
          ),

          const SizedBox(height: 12),

          const Text(
            'BOXEO LIBRE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),

          const Text(
            '6.0 • ENTRENÁ. MEJORÁ. SUPERATE.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF9CA3AF),
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 32),

          _modeCard(
            'BOXEO LIBRE',
            'Entrenamiento dinámico y combos',
            Icons.bolt,
            GameMode.libre,
          ),

          _modeCard(
            'ENTRENAMIENTO TÉCNICO',
            'Practicá golpes y guardia',
            Icons.sports,
            GameMode.tecnica,
          ),

          _modeCard(
            'MODO HISTORIA',
            'Superá desafíos por niveles',
            Icons.emoji_events,
            GameMode.historia,
          ),

          const Spacer(),

          const Text(
            'Creado por Juan Rodrigo Retamozo',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),

          const Text(
            'Con asistencia técnica y creativa de ChatGPT',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white38,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _modeCard(
    String title,
    String subtitle,
    IconData icon,
    GameMode mode,
  ) {
    return Card(
      color: const Color(0xFF111A14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFF245B38),
        ),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: const Color(0xFF39E879),
          size: 32,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
        ),
        onTap: () => _selectMode(mode),
      ),
    );
  }

  Widget _buildTraining() {
    return Stack(
      children: [
        Positioned.fill(
          child: CameraPreview(_camera!),
        ),

        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.68),
                    Colors.transparent,
                    Colors.black.withOpacity(0.78),
                  ],
                  stops: const [0, 0.42, 1],
                ),
              ),
            ),
          ),
        ),

        Positioned(
          top: 14,
          left: 14,
          right: 14,
          child: Row(
            children: [
              _stat('NIVEL', '$_level'),

              const SizedBox(width: 8),

              _stat('PUNTOS', '$_score'),

              const SizedBox(width: 8),

              _stat('COMBO', '$_combo'),

              const Spacer(),

              IconButton.filled(
                onPressed: _togglePause,
                icon: Icon(
                  _paused
                      ? Icons.play_arrow
                      : Icons.pause,
                ),
                style: IconButton.styleFrom(
                  backgroundColor:
                      const Color(0xFF39E879),
                  foregroundColor: Colors.black,
                ),
              ),
            ],
          ),
        ),

        Positioned(
          left: 18,
          right: 18,
          bottom: 28,
          child: Column(
            children: [
              Text(
                _status,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      color: Colors.black,
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'MOVIMIENTO: $_lastMove',
                style: const TextStyle(
                  color: Color(0xFF39E879),
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 10),

              LinearProgressIndicator(
                value: (_levelHits / _targetHits)
                    .clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Colors.white24,
                color: const Color(0xFF39E879),
                borderRadius: BorderRadius.circular(20),
              ),

              const SizedBox(height: 6),

              Text(
                '$_levelHits / $_targetHits golpes',
                style: const TextStyle(
                  color: Colors.white70,
                ),
              ),

              TextButton.icon(
                onPressed: () async {
                  await _camera?.stopImageStream();
                  await _camera?.dispose();

                  _camera = null;

                  setState(() {
                    _cameraReady = false;
                    _running = false;
                    _starting = false;
                  });
                },
                icon: const Icon(Icons.home),
                label: const Text('Volver al menú'),
              ),
            ],
          ),
        ),

        if (_countdown > 0)
          Center(
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xDD07110A),
                border: Border.fromBorderSide(
                  BorderSide(
                    color: Color(0xFF39E879),
                    width: 3,
                  ),
                ),
              ),
              child: Text(
                '$_countdown',
                style: const TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF39E879),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _stat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF39E879)
              .withOpacity(0.65),
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.white70,
            ),
          ),

          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF39E879),
            ),
          ),
        ],
      ),
    );
  }
}
