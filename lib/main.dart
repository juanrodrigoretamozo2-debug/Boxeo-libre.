import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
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
      title: 'Boxeo Libre 6.0 Deluxe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF10141C),
        colorScheme: const ColorScheme.dark(
          primary: Colors.orange,
          secondary: Colors.redAccent,
        ),
      ),
      home: const BoxeoHome(),
    );
  }
}

enum Estado {
  espera,
  calibrando,
  guardia,
  entrenando,
  pausa,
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

  Estado estado = Estado.espera;

  Pose? poseAnterior;
  bool procesando = false;
  bool camaraLista = false;
  bool cuerpoVisible = false;
  bool guardiaDetectada = false;

  int puntos = 0;
  int golpes = 0;
  int combos = 0;
  int saltos = 0;
  int nivel = 1;
  int segundos = 0;

  String ultimoMovimiento = 'Esperando posición de guardia';
  String modo = 'Libre';

  double calibracionX = 0;
  double calibracionY = 0;
  double escalaCuerpo = 1;

  double ultimoJab = 0;
  double ultimoCross = 0;
  double ultimoUpper = 0;
  double ultimoSalto = 0;

  Timer? reloj;
  Timer? guardiaTimer;

  @override
  void initState() {
    super.initState();
    iniciar();
  }

  Future<void> iniciar() async {
    try {
      detector = PoseDetector(
        options: PoseDetectorOptions(
          mode: PoseDetectionMode.stream,
        ),
      );

      await tts.setLanguage('es-AR');
      await tts.setSpeechRate(0.48);

      final cameras = await availableCameras();

      final frontal = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      camera = CameraController(
        frontal,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await camera!.initialize();

      if (!mounted) return;

      setState(() {
        camaraLista = true;
      });

      await camera!.startImageStream(procesarImagen);

    } catch (e) {
      debugPrint('Error cámara: $e');

      if (mounted) {
        setState(() {
          ultimoMovimiento = 'No se pudo iniciar la cámara';
        });
      }
    }
  }

  Future<void> procesarImagen(CameraImage image) async {
    if (procesando || detector == null || camera == null) return;

    procesando = true;

    try {
      final bytes = convertirNV21(image);

      final rotation = InputImageRotationValue.fromRawValue(
        camera!.description.sensorOrientation,
      );

      if (rotation == null) return;

      final input = InputImage.fromBytes(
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

      final poses = await detector!.processImage(input);

      if (poses.isNotEmpty) {
        analizarPose(poses.first);
      } else {
        cuerpoVisible = false;
        guardiaDetectada = false;
      }
    } catch (e) {
      debugPrint('Error pose: $e');
    } finally {
      procesando = false;
    }
  }

  Uint8List convertirNV21(CameraImage image) {
    final width = image.width;
    final height = image.height;

    final ySize = width * height;
    final out = Uint8List(ySize + width * height ~/ 2);

    final yPlane = image.planes[0];
    int index = 0;

    for (int row = 0; row < height; row++) {
      final start = row * yPlane.bytesPerRow;

      for (int col = 0; col < width; col++) {
        out[index++] = yPlane.bytes[start + col];
      }
    }

    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final uvWidth = width ~/ 2;
    final uvHeight = height ~/ 2;

    for (int row = 0; row < uvHeight; row++) {
      for (int col = 0; col < uvWidth; col++) {
        final uIndex =
            row * uPlane.bytesPerRow + col * uPlane.bytesPerPixel!;
        final vIndex =
            row * vPlane.bytesPerRow + col * vPlane.bytesPerPixel!;

        out[index++] = vPlane.bytes[vIndex];
        out[index++] = uPlane.bytes[uIndex];
      }
    }

    return out;
  }

  PoseLandmark? punto(Pose pose, PoseLandmarkType tipo) {
    return pose.landmarks[tipo];
  }

  double distancia(PoseLandmark a, PoseLandmark b) {
    return math.sqrt(
      math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2),
    );
  }

  bool valido(PoseLandmark? p) {
    return p != null && p.likelihood > 0.45;
  }

  void analizarPose(Pose pose) {
    final hombroI = punto(pose, PoseLandmarkType.leftShoulder);
    final hombroD = punto(pose, PoseLandmarkType.rightShoulder);
    final munecaI = punto(pose, PoseLandmarkType.leftWrist);
    final munecaD = punto(pose, PoseLandmarkType.rightWrist);
    final codoI = punto(pose, PoseLandmarkType.leftElbow);
    final codoD = punto(pose, PoseLandmarkType.rightElbow);
    final nariz = punto(pose, PoseLandmarkType.nose);
    final caderaI = punto(pose, PoseLandmarkType.leftHip);
    final caderaD = punto(pose, PoseLandmarkType.rightHip);
    final rodillaI = punto(pose, PoseLandmarkType.leftKnee);
    final rodillaD = punto(pose, PoseLandmarkType.rightKnee);
    final tobilloI = punto(pose, PoseLandmarkType.leftAnkle);
    final tobilloD = punto(pose, PoseLandmarkType.rightAnkle);

    cuerpoVisible =
        valido(hombroI) &&
        valido(hombroD) &&
        valido(munecaI) &&
        valido(munecaD) &&
        valido(caderaI) &&
        valido(caderaD);

    if (!cuerpoVisible) {
      guardiaDetectada = false;
      if (mounted) setState(() {});
      return;
    }

    final hombroCentroX = (hombroI!.x + hombroD!.x) / 2;
    final hombroCentroY = (hombroI.y + hombroD.y) / 2;

    calibracionX = hombroCentroX;
    calibracionY = hombroCentroY;

    escalaCuerpo = distancia(hombroI, hombroD);

    final guardiaI =
        munecaI!.y < hombroI.y + escalaCuerpo * 0.65 &&
        munecaI.y > nariz!.y - escalaCuerpo * 1.1;

    final guardiaD =
        munecaD!.y < hombroD.y + escalaCuerpo * 0.65 &&
        munecaD.y > nariz.y - escalaCuerpo * 1.1;

    guardiaDetectada = guardiaI && guardiaD;

    if (guardiaDetectada && estado == Estado.espera) {
      iniciarAutomaticamente();
    }

    if (poseAnterior != null && estado == Estado.entrenando) {
      detectarGolpes(
        poseAnterior!,
        pose,
        munecaI,
        munecaD,
        hombroI,
        hombroD,
        codoI,
        codoD,
        rodillaI,
        rodillaD,
        tobilloI,
        tobilloD,
      );
    }

    poseAnterior = pose;

    if (mounted) setState(() {});
  }

  void iniciarAutomaticamente() {
    if (estado != Estado.espera) return;

    estado = Estado.calibrando;
    ultimoMovimiento = 'Guardia detectada. Calibrando...';

    tts.speak('Guardia detectada. Preparado');

    guardiaTimer?.cancel();

    guardiaTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;

      estado = Estado.entrenando;
      segundos = 0;
      iniciarReloj();

      ultimoMovimiento = '¡Entrenamiento iniciado!';
      tts.speak('Comienza el entrenamiento');

      setState(() {});
    });

    setState(() {});
  }

  void detectarGolpes(
    Pose anterior,
    Pose actual,
    PoseLandmark munecaI,
    PoseLandmark munecaD,
    PoseLandmark hombroI,
    PoseLandmark hombroD,
    PoseLandmark? codoI,
    PoseLandmark? codoD,
    PoseLandmark? rodillaI,
    PoseLandmark? rodillaD,
    PoseLandmark? tobilloI,
    PoseLandmark? tobilloD,
  ) {
    final oldI = anterior.landmarks[PoseLandmarkType.leftWrist];
    final oldD = anterior.landmarks[PoseLandmarkType.rightWrist];

    if (oldI == null || oldD == null) return;

    final movI = distancia(oldI, munecaI);
    final movD = distancia(oldD, munecaD);

    final ahora = DateTime.now().millisecondsSinceEpoch / 1000;

    if (movI > escalaCuerpo * 0.40 && ahora - ultimoJab > 0.45) {
      ultimoJab = ahora;
      registrarGolpe('JAB');
    }

    if (movD > escalaCuerpo * 0.40 && ahora - ultimoCross > 0.45) {
      ultimoCross = ahora;
      registrarGolpe('CROSS');
    }

    if (munecaI.y < hombroI.y - escalaCuerpo * 0.35 &&
        movI > escalaCuerpo * 0.25 &&
        ahora - ultimoUpper > 0.60) {
      ultimoUpper = ahora;
      registrarGolpe('UPPERCUT');
    }

    if (rodillaI != null &&
        rodillaD != null &&
        tobilloI != null &&
        tobilloD != null) {
      final viejaRodillaI =
          anterior.landmarks[PoseLandmarkType.leftKnee];
      final viejaRodillaD =
          anterior.landmarks[PoseLandmarkType.rightKnee];

      if (viejaRodillaI != null &&
          viejaRodillaD != null &&
          (viejaRodillaI.y - rodillaI.y).abs() > escalaCuerpo * 0.15 &&
          (viejaRodillaD.y - rodillaD.y).abs() > escalaCuerpo * 0.15 &&
          ahora - ultimoSalto > 0.7) {
        ultimoSalto = ahora;
        saltos++;
        puntos += 5;
        ultimoMovimiento = '¡SALTO! Soga virtual';
        tts.speak('Salto');

        if (mounted) setState(() {});
      }
    }
  }

  void registrarGolpe(String tipo) {
    golpes++;
    combos++;
    puntos += tipo == 'UPPERCUT' ? 20 : 10;

    if (combos > 0 && combos % 5 == 0) {
      puntos += 25;
      tts.speak('Combo');
    }

    nivel = 1 + puntos ~/ 100;

    ultimoMovimiento = tipo;

    tts.speak(tipo);

    if (mounted) setState(() {});
  }

  void iniciarReloj() {
    reloj?.cancel();

    reloj = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (estado != Estado.entrenando) return;

      segundos++;

      if (mounted) setState(() {});
    });
  }

  String tiempo() {
    final min = segundos ~/ 60;
    final seg = segundos % 60;

    return '${min.toString().padLeft(2, '0')}:${seg.toString().padLeft(2, '0')}';
  }

  void pausar() {
    setState(() {
      estado = Estado.pausa;
      ultimoMovimiento = 'Entrenamiento pausado';
    });

    tts.speak('Pausa');
  }

  void reanudar() {
    setState(() {
      estado = Estado.entrenando;
      ultimoMovimiento = '¡Vamos!';
    });
  }

  void reiniciar() {
    reloj?.cancel();
    guardiaTimer?.cancel();

    setState(() {
      estado = Estado.espera;
      puntos = 0;
      golpes = 0;
      combos = 0;
      saltos = 0;
      nivel = 1;
      segundos = 0;
      ultimoMovimiento = 'Adoptá la posición de guardia';
    });
  }

  @override
  void dispose() {
    reloj?.cancel();
    guardiaTimer?.cancel();
    camera?.dispose();
    detector?.close();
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
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF171D27),
                      Color(0xFF080A0F),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            const Positioned.fill(
              child: GimnasioPainterWidget(),
            ),

            if (camaraLista && camera != null)
              Positioned.fill(
                child: Opacity(
                  opacity: 0.70,
                  child: CameraPreview(camera!),
                ),
              ),

            Positioned.fill(
              child: CustomPaint(
                painter: CuerpoPainter(
                  centroX: calibracionX,
                  centroY: calibracionY,
                  escala: escalaCuerpo,
                  visible: cuerpoVisible,
                  guardia: guardiaDetectada,
                ),
              ),
            ),

            Column(
              children: [
                cabecera(),
                const SizedBox(height: 10),
                estadisticas(),
                const Spacer(),
                estadoPanel(),
                controles(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget cabecera() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Icon(
            Icons.sports_mma,
            color: Colors.orange,
            size: 32,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'BOXEO LIBRE 6.0 DELUXE',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'NIVEL $nivel',
              style: const TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget estadisticas() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          dato('PUNTOS', '$puntos', Icons.star),
          dato('GOLPES', '$golpes', Icons.sports_mma),
          dato('COMBOS', '$combos', Icons.flash_on),
          dato('TIEMPO', tiempo(), Icons.timer),
        ],
      ),
    );
  }

  Widget dato(String titulo, String valor, IconData icono) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(3),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.65),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.orange.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icono, color: Colors.orange, size: 19),
            const SizedBox(height: 5),
            Text(
              valor,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 9,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget estadoPanel() {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.80),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: guardiaDetectada ? Colors.green : Colors.orange,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Text(
            ultimoMovimiento,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.orange,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            cuerpoVisible
                ? guardiaDetectada
                    ? 'GUARDIA DETECTADA'
                    : 'CUERPO DETECTADO'
                : 'UBICATE FRENTE A LA CÁMARA',
            style: TextStyle(
              color: guardiaDetectada ? Colors.green : Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget controles() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.black.withOpacity(0.75),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: reiniciar,
              icon: const Icon(Icons.refresh),
              label: const Text('REINICIAR'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: estado == Estado.entrenando
                  ? pausar
                  : estado == Estado.pausa
                      ? reanudar
                      : iniciarAutomaticamente,
              icon: Icon(
                estado == Estado.entrenando
                    ? Icons.pause
                    : Icons.play_arrow,
              ),
              label: Text(
                estado == Estado.entrenando
                    ? 'PAUSAR'
                    : estado == Estado.pausa
                        ? 'SEGUIR'
                        : 'INICIAR',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GimnasioPainterWidget extends StatelessWidget {
  const GimnasioPainterWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: GimnasioPainter(),
    );
  }
}

class GimnasioPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fondo = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF303743),
          Color(0xFF10141B),
          Color(0xFF07090D),
        ],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      fondo,
    );

    final linea = Paint()
      ..color = Colors.white.withOpacity(0.07)
      ..strokeWidth = 1;

    for (int i = 0; i < 12; i++) {
      canvas.drawLine(
        Offset(0, size.height * i / 12),
        Offset(size.width, size.height * i / 12),
        linea,
      );
    }

    final bolsa = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFB52C25),
          Color(0xFF50100F),
          Color(0xFF1A0808),
        ],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    final cuerda = Paint()
      ..color = Colors.grey.shade400
      ..strokeWidth = 4;

    final posiciones = [
      size.width * 0.18,
      size.width * 0.50,
      size.width * 0.82,
    ];

    for (final x in posiciones) {
      canvas.drawLine(
        Offset(x, size.height * 0.03),
        Offset(x, size.height * 0.15),
        cuerda,
      );

      final rect = Rect.fromCenter(
        center: Offset(x, size.height * 0.23),
        width: size.width * 0.15,
        height: size.height * 0.22,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(22)),
        bolsa,
      );

      final brillo = Paint()
        ..color = Colors.white.withOpacity(0.10)
        ..strokeWidth = 3;

      canvas.drawLine(
        Offset(rect.left + 10, rect.top + 10),
        Offset(rect.left + 10, rect.bottom - 10),
        brillo,
      );
    }

    final piso = Paint()
      ..color = const Color(0xFF181D24);

    canvas.drawRect(
      Rect.fromLTWH(
        0,
        size.height * 0.55,
        size.width,
        size.height * 0.45,
      ),
      piso,
    );

    final perspectiva = Paint()
      ..color = Colors.orange.withOpacity(0.12)
      ..strokeWidth = 2;

    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.55),
      Offset(0, size.height),
      perspectiva,
    );

    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.55),
      Offset(size.width, size.height),
      perspectiva,
    );

    // Soga visual del gimnasio.
    final soga = Paint()
      ..color = Colors.white.withOpacity(0.7)
      ..strokeWidth = 2;

    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.82),
        width: size.width * 0.55,
        height: size.height * 0.28,
      ),
      math.pi,
      math.pi,
      false,
      soga,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CuerpoPainter extends CustomPainter {
  final double centroX;
  final double centroY;
  final double escala;
  final bool visible;
  final bool guardia;

  CuerpoPainter({
    required this.centroX,
    required this.centroY,
    required this.escala,
    required this.visible,
    required this.guardia,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;

    final paint = Paint()
      ..color = guardia ? Colors.greenAccent : Colors.orangeAccent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final centro = Offset(
      size.width * 0.5,
      size.height * 0.48,
    );

    final cabeza = centro.translate(0, -escala * 1.5);

    canvas.drawCircle(
      cabeza,
      escala * 0.32,
      paint..style = PaintingStyle.stroke,
    );

    paint.style = PaintingStyle.stroke;

    canvas.drawLine(
      cabeza.translate(0, escala * 0.32),
      centro,
      paint,
    );

    canvas.drawLine(
      centro.translate(-escala * 0.7, 0),
      centro.translate(escala * 0.7, 0),
      paint,
    );

    canvas.drawLine(
      centro,
      centro.translate(-escala * 0.45, escala * 1.4),
      paint,
    );

    canvas.drawLine(
      centro,
      centro.translate(escala * 0.45, escala * 1.4),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CuerpoPainter oldDelegate) {
    return visible != oldDelegate.visible ||
        guardia != oldDelegate.guardia ||
        centroX != oldDelegate.centroX ||
        centroY != oldDelegate.centroY ||
        escala != oldDelegate.escala;
  }
}
