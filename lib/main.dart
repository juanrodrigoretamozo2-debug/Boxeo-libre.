
import 'dart:async';
import 'dart:math' as math;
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
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Boxeo Libre',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF090B10),
        colorScheme: const ColorScheme.dark(
          primary: Colors.red,
          secondary: Colors.orange,
        ),
      ),
      home: const Inicio(),
    );
  }
}

class Inicio extends StatelessWidget {
  const Inicio({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF260909), Color(0xFF090B10)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              const SizedBox(height: 20),
              const Icon(Icons.sports_mma,
                  color: Colors.red, size: 95),
              const Text(
                'BOXEO LIBRE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'ENTRENÁ. SUPERATE. DEFENDETE.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 30),
              menu(context, 'ENTRENAMIENTO INTELIGENTE',
                  Icons.psychology, 'Boxeo'),
              menu(context, 'VELOCIDAD Y REFLEJOS',
                  Icons.flash_on, 'Velocidad'),
              menu(context, 'CARDIO Y RESISTENCIA',
                  Icons.favorite, 'Cardio'),
              menu(context, 'TÉCNICA Y COMBINACIONES',
                  Icons.sports, 'Tecnica'),
              menu(context, 'DEFENSA Y ESQUIVES',
                  Icons.shield, 'Defensa'),
              menu(context, 'CÁMARA Y ESQUELETO IA',
                  Icons.camera_alt, 'Camara'),
              const SizedBox(height: 25),
              const Text(
                'TODOS LOS NIVELES GRATIS',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Tu esfuerzo desbloquea tu progreso.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget menu(BuildContext context, String texto,
      IconData icono, String modo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        height: 65,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFB71C1C),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: Icon(icono, size: 28),
          label: Text(texto,
              style: const TextStyle(
                  fontWeight: FontWeight.bold)),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Entrenamiento(modo: modo),
              ),
            );
          },
        ),
      ),
    );
  }
}

class Entrenamiento extends StatefulWidget {
  final String modo;

  const Entrenamiento({super.key, required this.modo});

  @override
  State<Entrenamiento> createState() => _EntrenamientoState();
}

class _EntrenamientoState extends State<Entrenamiento> {
  CameraController? camara;
  PoseDetector? detector;
  final FlutterTts voz = FlutterTts();

  bool procesando = false;
  bool activo = false;
  bool detectando = false;

  int segundos = 180;
  int puntos = 0;
  int nivel = 1;
  int aciertos = 0;

  Timer? reloj;
  Timer? entrenador;

  String instruccion = 'Preparado para entrenar';
  String objetivo = 'GUARDIA';
  String estadoIA = 'Cámara y entrenador listos';

  Pose? poseActual;
  DateTime ultimoMovimiento = DateTime.now();
  bool brazoDetectado = false;

  final List<String> movimientos = [
    'JAB IZQUIERDO',
    'CROSS DERECHO',
    'JAB DERECHO',
    'CROSS IZQUIERDO',
    'GUARDIA',
    'ESQUIVE',
    'UPPER IZQUIERDO',
    'UPPER DERECHO',
    'GANCHO IZQUIERDO',
    'GANCHO DERECHO',
  ];

  @override
  void initState() {
    super.initState();

    voz.setLanguage('es-AR');
    voz.setSpeechRate(0.48);
    voz.setVolume(1.0);

    if (widget.modo == 'Camara') {
      iniciarCamara();
    }
  }

  Future<void> iniciarCamara() async {
    try {
      detector = PoseDetector(
        options: PoseDetectorOptions(
          mode: PoseDetectionMode.stream,
        ),
      );

      final lista = await availableCameras();

      if (lista.isEmpty) {
        setState(() => instruccion = 'No hay cámara');
        return;
      }

      final frontal = lista.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => lista.first,
      );

      camara = CameraController(
        frontal,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );

      await camara!.initialize();

      if (!mounted) return;

      setState(() {
        instruccion = 'Poné tu cuerpo completo frente a cámara';
        estadoIA = 'Esperando posición corporal';
      });

      await camara!.startImageStream((image) async {
        if (procesando || !activo) return;
        procesando = true;

        try {
          final input = convertirImagen(image);
          if (input == null) return;

          final poses = await detector!.processImage(input);

          if (poses.isNotEmpty && mounted) {
            setState(() {
              poseActual = poses.first;
              detectando = true;
            });

            evaluarPose(poses.first);
          }
        } catch (_) {
          // Continúa la sesión aunque un fotograma falle.
        } finally {
          procesando = false;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          instruccion = 'Error al iniciar cámara';
          estadoIA = 'Revisá el permiso de cámara';
        });
      }
    }
  }

  InputImage? convertirImagen(CameraImage image) {
    final camera = camara;
    if (camera == null) return null;

    final rotation = InputImageRotationValue.fromRawValue(
      camera.description.sensorOrientation,
    );

    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(
      image.format.raw,
    );

    if (format == null) return null;

    final bytes = image.planes.first.bytes;

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(
          image.width.toDouble(),
          image.height.toDouble(),
        ),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  void evaluarPose(Pose pose) {
    final hombro = pose.landmarks[PoseLandmarkType.leftShoulder];
    final codo = pose.landmarks[PoseLandmarkType.leftElbow];
    final muneca = pose.landmarks[PoseLandmarkType.leftWrist];

    if (hombro == null || codo == null || muneca == null) {
      return;
    }

    final extension = math.sqrt(
      math.pow(muneca.x - hombro.x, 2) +
      math.pow(muneca.y - hombro.y, 2),
    );

    if (extension > 100) {
      brazoDetectado = true;
      ultimoMovimiento = DateTime.now();
      if (mounted) {
        setState(() {
          estadoIA = 'Brazo extendido detectado';
        });
      }
    } else {
      brazoDetectado = false;
    }
  }

  void comenzar() {
    if (activo) return;

    setState(() {
      activo = true;
      instruccion = '¡Guardia arriba!';
      estadoIA = 'Entrenamiento activo';
    });

    voz.speak('Entrenamiento iniciado. Guardia arriba.');

    reloj?.cancel();
    reloj = Timer.periodic(const Duration(seconds: 1), (t) {
      if (segundos <= 0) {
        detener();
        setState(() => instruccion = '¡Round terminado!');
      } else {
        setState(() => segundos--);
      }
    });

    entrenador?.cancel();
    entrenador = Timer.periodic(
      const Duration(seconds: 5),
      (t) => siguienteMovimiento(),
    );

    siguienteMovimiento();
  }

  void siguienteMovimiento() {
    if (!activo) return;

    final random = math.Random();
    final nuevo = movimientos[random.nextInt(movimientos.length)];

    setState(() {
      objetivo = nuevo;
      instruccion = '¡$nuevo!';
      brazoDetectado = false;
      estadoIA = 'Preparado para ejecutar';
    });

    voz.speak(nuevo);
  }

  void registrarMovimiento(String nombre) {
    setState(() {
      puntos += 100;
      aciertos++;
      instruccion = '$nombre ¡BIEN!';
      estadoIA = 'Movimiento registrado';
      nivel = 1 + puntos ~/ 500;
    });

    voz.speak('Bien hecho. Cien puntos.');
  }

  void detener() {
    reloj?.cancel();
    entrenador?.cancel();

    setState(() {
      activo = false;
      estadoIA = 'Entrenamiento pausado';
    });

    voz.speak('Entrenamiento pausado');
  }

  void reiniciar() {
    detener();

    setState(() {
      segundos = 180;
      puntos = 0;
      aciertos = 0;
      nivel = 1;
      objetivo = 'GUARDIA';
      instruccion = 'Preparado para entrenar';
    });
  }

  String formatoTiempo() {
    return '${(segundos ~/ 60).toString().padLeft(2, '0')}:'
        '${(segundos % 60).toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    reloj?.cancel();
    entrenador?.cancel();
    camara?.dispose();
    detector?.close();
    voz.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.modo.toUpperCase()),
        backgroundColor: Colors.red.shade900,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.modo == 'Camara')
            Container(
              height: 320,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red, width: 3),
                borderRadius: BorderRadius.circular(15),
              ),
              clipBehavior: Clip.hardEdge,
              child: camara != null && camara!.value.isInitialized
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        CameraPreview(camara!),
                        if (poseActual != null)
                          CustomPaint(
                            painter: EsqueletoPainter(poseActual!),
                          ),
                      ],
                    )
                  : const Center(
                      child: CircularProgressIndicator(),
                    ),
            ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.red.shade900,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const Text('OBJETIVO ACTUAL',
                    style: TextStyle(color: Colors.orange)),
                const SizedBox(height: 10),
                Text(
                  objetivo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(formatoTiempo(),
                    style: const TextStyle(fontSize: 40)),
                Text('PUNTOS: $puntos'),
                Text('NIVEL: $nivel'),
                Text('ACIERTOS: $aciertos'),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Text(
            instruccion,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              color: Colors.orange,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            estadoIA,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.greenAccent),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: activo ? detener : comenzar,
                  child: Text(activo ? 'PAUSAR' : 'COMENZAR'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: reiniciar,
                  child: const Text('REINICIAR'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Text(
            'PRÁCTICA DE MOVIMIENTOS',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: movimientos.map((m) {
              return ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade800,
                ),
                onPressed: () => registrarMovimiento(m),
                child: Text(m),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),

          const Text(
            'Entrená con espacio libre. No golpees objetos ni arriesgues tus articulaciones.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }
}

class EsqueletoPainter extends CustomPainter {
  final Pose pose;

  EsqueletoPainter(this.pose);

  @override
  void paint(Canvas canvas, Size size) {
    final punto = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final linea = Paint()
      ..color = Colors.redAccent
      ..strokeWidth = 3;

    final pares = [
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

    Offset? pos(PoseLandmarkType tipo) {
      final p = pose.landmarks[tipo];
      if (p == null || p.likelihood < 0.4) return null;
      return Offset(p.x / 480 * size.width,
          p.y / 640 * size.height);
    }

    for (final par in pares) {
      final a = pos(par[0]);
      final b = pos(par[1]);

      if (a != null && b != null) {
        canvas.drawLine(a, b, linea);
      }
    }

    for (final p in pose.landmarks.values) {
      if (p.likelihood > 0.4) {
        canvas.drawCircle(
          Offset(p.x / 480 * size.width,
              p.y / 640 * size.height),
          5,
          punto,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant EsqueletoPainter oldDelegate) {
    return oldDelegate.pose != pose;
  }
}
