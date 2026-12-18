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

class BoxeoLibreApp extends StatelessWidget {
  const BoxeoLibreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Boxeo Libre 5.0 INFINIT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080B0A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF35E66B),
          brightness: Brightness.dark,
        ),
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
  CameraController? _camera;
  PoseDetector? _poseDetector;
  FlutterTts? _tts;

  Pose? _pose;
  Size? _processedImageSize;
  InputImageRotation _imageRotation = InputImageRotation.rotation0deg;

  bool _cameraReady = false;
  bool _processingFrame = false;
  bool _training = false;
  bool _mirrorSkeleton = true;
  bool _showSkeleton = true;
  bool _guideSpoken = false;

  int _score = 0;
  int _round = 1;
  int _combo = 0;
  String _status = 'Preparando cámara...';
  String _lastMove = 'Ponte frente a la cámara';
  String _coachText = 'Coloca el cuerpo completo dentro del encuadre';

  DateTime _lastMoveAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastFrameAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initPoseDetector();
    _initTts();
    _initCamera();
  }

  void _initPoseDetector() {
    final options = PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.base,
    );
    _poseDetector = PoseDetector(options: options);
  }

  Future<void> _initTts() async {
    _tts = FlutterTts();
    await _tts!.setLanguage('es-ES');
    await _tts!.setSpeechRate(0.48);
    await _tts!.setVolume(1.0);
    await _tts!.setPitch(1.0);
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) setState(() => _status = 'No se encontró una cámara');
        return;
      }

      CameraDescription selected = cameras.first;
      for (final camera in cameras) {
        if (camera.lensDirection == CameraLensDirection.front) {
          selected = camera;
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
      _camera = controller;
      _imageRotation =
          InputImageRotationValue.fromRawValue(selected.sensorOrientation) ??
              InputImageRotation.rotation0deg;

      await controller.startImageStream(_onCameraImage);

      if (!mounted) return;
      setState(() {
        _cameraReady = true;
        _status = 'Cámara activa';
        _coachText = 'Busca la posición verde para comenzar';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = 'Error de cámara';
        _coachText = 'Revisa los permisos de cámara del teléfono';
      });
    }
  }

  void _onCameraImage(CameraImage image) async {
    if (_processingFrame || _poseDetector == null) return;

    final now = DateTime.now();
    if (now.difference(_lastFrameAt).inMilliseconds < 75) return;
    _lastFrameAt = now;
    _processingFrame = true;

    try {
      final bytes = _convertYuv420ToNv21(image);
      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: _imageRotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.width,
        ),
      );

      final poses = await _poseDetector!.processImage(inputImage);
      if (!mounted) return;

      if (poses.isNotEmpty) {
        final pose = poses.first;
        setState(() {
          _pose = pose;
          _processedImageSize = Size(
            image.width.toDouble(),
            image.height.toDouble(),
          );
          _status = 'Cuerpo detectado';
          _coachText = _training
              ? '¡Bien! Muévete y sigue las indicaciones'
              : 'Cuerpo detectado. Pulsa COMENZAR';
        });
        if (!_guideSpoken) {
          _guideSpoken = true;
          _speak('Cuerpo detectado. Cuando estés listo, comienza.');
        }
        if (_training) _detectBoxingMove(pose);
      } else {
        setState(() {
          _pose = null;
          _status = 'Buscando tu cuerpo';
          _coachText = 'Aléjate un poco y muestra cabeza, manos y piernas';
        });
      }
    } catch (_) {
      // Se omite un frame inválido para que el seguimiento continúe.
    } finally {
      _processingFrame = false;
    }
  }

  Uint8List _convertYuv420ToNv21(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final output = Uint8List(width * height + (width * height ~/ 2));
    var outputIndex = 0;

    for (var row = 0; row < height; row++) {
      final rowStart = row * yPlane.bytesPerRow;
      for (var col = 0; col < width; col++) {
        output[outputIndex++] = yPlane.bytes[rowStart + col];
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

        output[outputIndex++] = vPlane.bytes[vIndex];
        output[outputIndex++] = uPlane.bytes[uIndex];
      }
    }
    return output;
  }

  void _detectBoxingMove(Pose pose) {
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final rightHip = pose.landmarks[PoseLandmarkType.rightHip];
    final nose = pose.landmarks[PoseLandmarkType.nose];

    if (leftWrist == null ||
        rightWrist == null ||
        leftShoulder == null ||
        rightShoulder == null ||
        leftHip == null ||
        rightHip == null ||
        nose == null) {
      return;
    }

    final now = DateTime.now();
    if (now.difference(_lastMoveAt).inMilliseconds < 650) return;

    final leftGuardDistance = _distance(
      Offset(leftWrist.x, leftWrist.y),
      Offset(leftShoulder.x, leftShoulder.y),
    );
    final rightGuardDistance = _distance(
      Offset(rightWrist.x, rightWrist.y),
      Offset(rightShoulder.x, rightShoulder.y),
    );

    final leftPunch = leftWrist.y < leftShoulder.y - 35;
    final rightPunch = rightWrist.y < rightShoulder.y - 35;
    final handsTogether = leftGuardDistance < 115 && rightGuardDistance < 115;

    if (leftPunch || rightPunch) {
      _registerMove(leftPunch ? 'JAB' : 'CROSS', '¡Golpe detectado!');
    } else if (handsTogether) {
      _registerMove('GUARDIA', '¡Buena guardia!');
    } else {
      final hipCenterY = (leftHip.y + rightHip.y) / 2;
      final shoulderCenterY = (leftShoulder.y + rightShoulder.y) / 2;
      if (hipCenterY > shoulderCenterY + 175) {
        _registerMove('ESQUIVA', '¡Buena esquiva!');
      }
    }
  }

  double _distance(Offset a, Offset b) {
    return math.sqrt(math.pow(a.dx - b.dx, 2) + math.pow(a.dy - b.dy, 2));
  }

  void _registerMove(String move, String message) {
    if (_lastMove == move) return;
    _lastMoveAt = DateTime.now();
    setState(() {
      _lastMove = move;
      _score += 10;
      _combo++;
      _coachText = message;
    });
    _speak(message);
  }

  Future<void> _speak(String text) async {
    try {
      await _tts?.stop();
      await _tts?.speak(text);
    } catch (_) {}
  }

  void _startTraining() {
    if (!_cameraReady || _pose == null) {
      _speak('Primero colócate frente a la cámara');
      setState(() => _coachText = 'Necesito detectar tu cuerpo antes de comenzar');
      return;
    }
    setState(() {
      _training = true;
      _score = 0;
      _combo = 0;
      _round = 1;
      _lastMove = '';
      _coachText = '¡Vamos! JAB, CROSS, GUARDIA y ESQUIVA';
    });
    _speak('Comienza el entrenamiento. Jab, cross, guardia y esquiva.');
  }

  void _stopTraining() {
    setState(() {
      _training = false;
      _coachText = 'Entrenamiento pausado';
    });
    _speak('Entrenamiento pausado');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _camera?.dispose();
      _camera = null;
      _cameraReady = false;
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    _poseDetector?.close();
    _tts?.stop();
    super.dispose();
  }  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: _buildCameraView()),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: PoseOverlayPainter(
                    pose: _pose,
                    imageSize: _processedImageSize,
                    rotation: _imageRotation,
                    mirrorX: _mirrorSkeleton,
                    showSkeleton: _showSkeleton,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: _buildTopPanel(),
            ),
            Positioned(
              bottom: 18,
              left: 14,
              right: 14,
              child: _buildBottomPanel(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraView() {
    if (!_cameraReady || _camera == null) {
      return Container(
        color: const Color(0xFF101512),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Color(0xFF35E66B)),
              const SizedBox(height: 16),
              Text(_status),
            ],
          ),
        ),
      );
    }

    final previewSize = _camera!.value.previewSize;
    if (previewSize == null) return CameraPreview(_camera!);

    return ClipRect(
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: previewSize.height,
            height: previewSize.width,
            child: CameraPreview(_camera!),
          ),
        ),
      ),
    );
  }

  Widget _buildTopPanel() {
    return Row(
      children: [
        Expanded(
          child: _glassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'BOXEO LIBRE 5.0 INFINIT',
                  style: TextStyle(
                    color: Color(0xFF35E66B),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 5),
                Text(_status, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _glassPanel(
          child: Column(
            children: [
              const Text('PUNTOS', style: TextStyle(fontSize: 10)),
              Text(
                '$_score',
                style: const TextStyle(
                  color: Color(0xFF35E66B),
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomPanel() {
    return _glassPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _coachText,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _training ? _stopTraining : _startTraining,
                  icon: Icon(_training ? Icons.pause : Icons.sports_mma),
                  label: Text(_training ? 'PAUSAR' : 'COMENZAR'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF35E66B),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Mostrar u ocultar esqueleto',
                onPressed: () => setState(() => _showSkeleton = !_showSkeleton),
                icon: Icon(
                  _showSkeleton ? Icons.visibility : Icons.visibility_off,
                  color: const Color(0xFF35E66B),
                ),
              ),
              IconButton(
                tooltip: 'Invertir alineación horizontal',
                onPressed: () => setState(() => _mirrorSkeleton = !_mirrorSkeleton),
                icon: const Icon(Icons.flip, color: Color(0xFF35E66B)),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Ronda $_round  •  Combo $_combo  •  Movimiento: ${_lastMove.isEmpty ? '—' : _lastMove}',
            style: const TextStyle(fontSize: 11, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _glassPanel({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.72),
        border: Border.all(
          color: const Color(0xFF35E66B).withOpacity(0.55),
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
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

  static const List<List<PoseLandmarkType>> _bones = [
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

    final imageW = imageSize!.width;
    final imageH = imageSize!.height;
    final rotated = rotation == InputImageRotation.rotation90deg ||
        rotation == InputImageRotation.rotation270deg;
    final sourceW = rotated ? imageH : imageW;
    final sourceH = rotated ? imageW : imageH;

    // BoxFit.cover: misma escala y recorte que la vista de cámara.
    final scale = math.max(size.width / sourceW, size.height / sourceH);
    final offsetX = (size.width - sourceW * scale) / 2;
    final offsetY = (size.height - sourceH * scale) / 2;

    Offset mapPoint(PoseLandmark landmark) {
      double x = landmark.x;
      double y = landmark.y;

      final px = x * scale + offsetX;
      final py = y * scale + offsetY;
      return Offset(mirrorX ? size.width - px : px, py);
    }

    final linePaint = Paint()
      ..color = const Color(0xFF35E66B)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final pointPaint = Paint()
      ..color = const Color(0xFFFFD54F)
      ..style = PaintingStyle.fill;

    for (final bone in _bones) {
      final first = pose!.landmarks[bone[0]];
      final second = pose!.landmarks[bone[1]];
      if (first == null || second == null) continue;
      if (first.likelihood < 0.35 || second.likelihood < 0.35) continue;
      canvas.drawLine(mapPoint(first), mapPoint(second), linePaint);
    }

    for (final landmark in pose!.landmarks.values) {
      if (landmark.likelihood < 0.35) continue;
      canvas.drawCircle(mapPoint(landmark), 5, pointPaint);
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
