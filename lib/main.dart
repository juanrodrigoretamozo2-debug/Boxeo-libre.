
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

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
          primary: Colors.redAccent,
          secondary: Colors.orangeAccent,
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
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const SizedBox(height: 30),
            const Icon(Icons.sports_mma,
                size: 100, color: Colors.redAccent),
            const Text(
              'BOXEO LIBRE',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'ENTRENÁ. SUPERATE. DEFENDETE.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.orangeAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),
            menu(context, 'ENTRENAMIENTO INTELIGENTE',
                Icons.psychology, 'Camara'),
            menu(context, 'VELOCIDAD Y REFLEJOS',
                Icons.flash_on, 'Velocidad'),
            menu(context, 'CARDIO Y RESISTENCIA',
                Icons.favorite, 'Cardio'),
            menu(context, 'TÉCNICA Y COMBINACIONES',
                Icons.sports_mma, 'Tecnica'),
            menu(context, 'DEFENSA Y ESQUIVES',
                Icons.shield, 'Defensa'),
            const SizedBox(height: 20),
            const Text(
              'TODOS LOS NIVELES GRATIS',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.greenAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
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
            backgroundColor: Colors.red.shade900,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: Icon(icono, size: 28),
          label: Text(texto,
              style: const TextStyle(fontWeight: FontWeight.bold)),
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

  Timer? reloj;
  Timer? entrenador;
  Timer? inicioGuardia;

  bool procesando = false;
  bool activo = false;
  bool guardiaLista = false;
  bool inicioContado = false;
  bool impacto = false;

  int segundos = 180;
  int puntos = 0;
  int nivel = 1;
  int aciertos = 0;
  int combo = 0;
  int fallos = 0;

  String objetivo = 'COLOCATE EN GUARDIA';
  String instruccion = 'Mostrá tu cuerpo completo';
  String correccion = 'Ubicate dentro del marco';
  String estadoIA = 'Buscando tu posición';

  Pose? poseActual;
  Size tamanoImagen = const Size(480, 640);

  double extensionAnteriorIzq = 0;
  double extensionAnteriorDer = 0;

  DateTime ultimoGolpe = DateTime.now();
  DateTime ultimoAviso = DateTime.now();

  String brazoObjetivo = 'izquierdo';

  final List<String> objetivos = [
    'JAB IZQUIERDO',
    'CROSS DERECHO',
    'JAB IZQUIERDO',
    'CROSS DERECHO',
    'GUARDIA',
    'JAB IZQUIERDO',
    'CROSS DERECHO',
  ];

  int indiceObjetivo = 0;

  @override
  void initState() {
    super.initState();
    configurarVoz();

    if (widget.modo == 'Camara') {
      iniciarCamara();
    }
  }

  Future<void> configurarVoz() async {
    await voz.setLanguage('es-AR');
    await voz.setSpeechRate(0.48);
    await voz.setPitch(1.0);
    await voz.setVolume(1.0);
  }

  Future<void> hablar(String texto) async {
    try {
      await voz.stop();
      await voz.speak(texto);
    } catch (_) {}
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
        setState(() {
          estadoIA = 'No se encontró una cámara';
        });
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
        estadoIA = 'Cámara lista';
        instruccion = 'Mostrá tu cuerpo completo';
      });

      await camara!.startImageStream((image) async {
        if (procesando) return;

        procesando = true;

        try {
          tamanoImagen = Size(
            image.width.toDouble(),
            image.height.toDouble(),
          );

          final input = convertirImagen(image);

          if (input == null) return;

          final poses = await detector!.processImage(input);

          if (poses.isNotEmpty && mounted) {
            setState(() {
              poseActual = poses.first;
            });

            evaluarPose(poses.first);
          }
        } catch (_) {
          // Evita que un fotograma defectuoso interrumpa la sesión.
        } finally {
          procesando = false;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          estadoIA = 'No se pudo iniciar el detector';
          instruccion = 'Revisá el permiso de cámara';
        });
      }
    }
  }

  InputImage? convertirImagen(CameraImage image) {
    final controller = camara;
    if (controller == null) return null;

    final rotation = InputImageRotationValue.fromRawValue(
      controller.description.sensorOrientation,
    );

    final format = InputImageFormatValue.fromRawValue(
      image.format.raw,
    );

    if (rotation == null || format == null) return null;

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

  PoseLandmark? punto(Pose pose, PoseLandmarkType tipo) {
    final p = pose.landmarks[tipo];
    if (p == null || p.likelihood < 0.35) return null;
    return p;
  }

  double distancia(PoseLandmark a, PoseLandmark b) {
    return math.sqrt(
      math.pow(a.x - b.x, 2) +
      math.pow(a.y - b.y, 2),
    );
  }

  double extension(
      PoseLandmark hombro,
      PoseLandmark codo,
      PoseLandmark muneca) {
    final brazo = distancia(hombro, codo);
    final antebrazo = distancia(codo, muneca);
    final total = distancia(hombro, muneca);

    if (brazo == 0 || antebrazo == 0) return 0;

    return total / (brazo + antebrazo);
  }

  void evaluarPose(Pose pose) {
    final hombroIzq = punto(pose, PoseLandmarkType.leftShoulder);
    final hombroDer = punto(pose, PoseLandmarkType.rightShoulder);
    final codoIzq = punto(pose, PoseLandmarkType.leftElbow);
    final codoDer = punto(pose, PoseLandmarkType.rightElbow);
    final munecaIzq = punto(pose, PoseLandmarkType.leftWrist);
    final munecaDer = punto(pose, PoseLandmarkType.rightWrist);

    final caderaIzq = punto(pose, PoseLandmarkType.leftHip);
    final caderaDer = punto(pose, PoseLandmarkType.rightHip);
    final rodillaIzq = punto(pose, PoseLandmarkType.leftKnee);
    final rodillaDer = punto(pose, PoseLandmarkType.rightKnee);

    if (hombroIzq == null ||
        hombroDer == null ||
        codoIzq == null ||
        codoDer == null ||
        munecaIzq == null ||
        munecaDer == null ||
        caderaIzq == null ||
        caderaDer == null) {
      if (mounted) {
        setState(() {
          correccion = 'Mostrá los hombros, brazos y cadera';
          estadoIA = 'Cuerpo incompleto';
        });
      }
      return;
    }

    final ancho = distancia(hombroIzq, hombroDer);

    final manosArriba =
        munecaIzq.y < hombroIzq.y + ancho * 0.45 &&
        munecaDer.y < hombroDer.y + ancho * 0.45;

    final hombrosVisibles = ancho > 35;

    final piernasVisibles =
        rodillaIzq != null && rodillaDer != null;

    final guardiaCorrecta =
        manosArriba && hombrosVisibles && piernasVisibles;

    if (!activo) {
      setState(() {
        correccion = guardiaCorrecta
            ? '¡Guardia correcta! Mantenela'
            : 'Subí las manos y ubicá todo tu cuerpo';
        estadoIA = guardiaCorrecta
            ? 'Posición detectada'
            : 'Buscando posición inicial';
      });

      if (guardiaCorrecta && !inicioContado) {
        inicioGuardia?.cancel();

        inicioGuardia = Timer(
          const Duration(seconds: 2),
          () {
            if (!mounted || activo) return;

            inicioContado = true;
            comenzar();
          },
        );
      } else if (!guardiaCorrecta) {
        inicioGuardia?.cancel();
      }

      return;
    }

    final extIzq = extension(
      hombroIzq, codoIzq, munecaIzq,
    );

    final extDer = extension(
      hombroDer, codoDer, munecaDer,
    );

    final movimientoIzq = extIzq - extensionAnteriorIzq;
    final movimientoDer = extDer - extensionAnteriorDer;

    extensionAnteriorIzq = extIzq;
    extensionAnteriorDer = extDer;

    final ahora = DateTime.now();

    if (ahora.difference(ultimoGolpe).inMilliseconds < 1200) {
      return;
    }

    if (objetivo.contains('JAB') &&
        movimientoIzq > 0.12 &&
        extIzq > 0.75) {
      registrarGolpe('JAB IZQUIERDO');
    } else if (objetivo.contains('CROSS') &&
        movimientoDer > 0.12 &&
        extDer > 0.75) {
      registrarGolpe('CROSS DERECHO');
    } else if (objetivo == 'GUARDIA' && guardiaCorrecta) {
      registrarGolpe('GUARDIA');
    }
  }

  void comenzar() {
    if (activo) return;

    setState(() {
      activo = true;
      segundos = 180;
      puntos = 0;
      aciertos = 0;
      combo = 0;
      nivel = 1;
      objetivo = 'JAB IZQUIERDO';
      instruccion = '¡Entrenamiento iniciado!';
      correccion = 'Seguí las órdenes del entrenador';
      estadoIA = 'Detector corporal activo';
    });

    hablar('Entrenamiento iniciado. Jab izquierdo');

    reloj?.cancel();

    reloj = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (segundos <= 0) {
          finalizar();
        } else {
          setState(() {
            segundos--;
          });
        }
      },
    );

    entrenador?.cancel();

    entrenador = Timer.periodic(
      const Duration(seconds: 5),
      (timer) {
        if (activo) siguienteObjetivo();
      },
    );
  }

  void siguienteObjetivo() {
    indiceObjetivo = (indiceObjetivo + 1) % objetivos.length;

    setState(() {
      objetivo = objetivos[indiceObjetivo];
      instruccion = '¡$objetivo!';
      correccion = 'Extendé el brazo y volvé a guardia';
    });

    hablar(objetivo);
  }

  void registrarGolpe(String nombre) {
    ultimoGolpe = DateTime.now();

    setState(() {
      puntos += 100;
      aciertos++;
      combo++;
      impacto = true;
      instruccion = '¡$nombre CORRECTO!';
      correccion = '¡Bien! Volvé a guardia';
      estadoIA = 'Movimiento detectado';
      nivel = 1 + puntos ~/ 500;
    });

    hablar('Bien hecho. Cien puntos');

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          impacto = false;
        });
      }
    });

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted && activo) {
        siguienteObjetivo();
      }
    });
  }

  void finalizar() {
    reloj?.cancel();
    entrenador?.cancel();

    setState(() {
      activo = false;
      instruccion = '¡Round terminado!';
      estadoIA = 'Entrenamiento completado';
    });

    hablar('Round terminado. Excelente trabajo');
  }

  void pausar() {
    reloj?.cancel();
    entrenador?.cancel();

    setState(() {
      activo = false;
      instruccion = 'Entrenamiento pausado';
      estadoIA = 'Pausa';
    });

    hablar('Entrenamiento pausado');
  }

  void reiniciar() {
    reloj?.cancel();
    entrenador?.cancel();
    inicioGuardia?.cancel();

    setState(() {
      activo = false;
      inicioContado = false;
      segundos = 180;
      puntos = 0;
      aciertos = 0;
      combo = 0;
      nivel = 1;
      objetivo = 'COLOCATE EN GUARDIA';
      instruccion = 'Mostrá tu cuerpo completo';
      correccion = 'Ubicate dentro del marco';
      estadoIA = 'Esperando posición';
    });

    hablar('Entrenamiento reiniciado');
  }

  String tiempo() {
    final m = segundos ~/ 60;
    final s = segundos % 60;

    return '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    reloj?.cancel();
    entrenador?.cancel();
    inicioGuardia?.cancel();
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
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            height: 360,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.redAccent, width: 3),
              borderRadius: BorderRadius.circular(15),
            ),
            clipBehavior: Clip.hardEdge,
            child: camara != null && camara!.value.isInitialized
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(camara!),
                      CustomPaint(
                        painter: MarcoPainter(),
                      ),
                      if (poseActual != null)
                        CustomPaint(
                          painter: EsqueletoPainter(
                            poseActual!,
                            tamanoImagen,
                          ),
                        ),
                    ],
                  )
                : const Center(
                    child: CircularProgressIndicator(),
                  ),
          ),

          const SizedBox(height: 12),

          Container(
            height: 250,
            decoration: BoxDecoration(
              color: const Color(0xFF141820),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.redAccent),
            ),
            child: CustomPaint(
              painter: OponentePainter(impacto, objetivo),
              child: const SizedBox.expand(),
            ),
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.red.shade900,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                const Text(
                  'OBJETIVO ACTUAL',
                  style: TextStyle(color: Colors.orangeAccent),
                ),
                const SizedBox(height: 8),
                Text(
                  objetivo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  tiempo(),
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              tarjeta('PUNTOS', '$puntos'),
              tarjeta('NIVEL', '$nivel'),
              tarjeta('ACIERTOS', '$aciertos'),
            ],
          ),

          const SizedBox(height: 15),

          Text(
            instruccion,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              color: Colors.orangeAccent,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            correccion,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),

          const SizedBox(height: 10),

          Text(
            estadoIA,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.greenAccent),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: activo ? pausar : comenzar,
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
            'PRÁCTICA MANUAL',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              for (final m in [
                'JAB', 'CROSS', 'GANCHO',
                'UPPER', 'ESQUIVE', 'GUARDIA'
              ])
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      puntos += 10;
                      aciertos++;
                      instruccion = '$m registrado';
                    });
                  },
                  child: Text(m),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget tarjeta(String titulo, String valor) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF242832),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(titulo, style: const TextStyle(fontSize: 11)),
            Text(
              valor,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.orangeAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MarcoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.greenAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final rect = Rect.fromLTWH(
      size.width * 0.15,
      size.height * 0.06,
      size.width * 0.70,
      size.height * 0.88,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(20)),
      p,
    );

    final t = TextPainter(
      text: const TextSpan(
        text: 'UBICATE AQUI',
        style: TextStyle(
          color: Colors.greenAccent,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    t.layout();
    t.paint(canvas, Offset((size.width - t.width) / 2, 8));
  }

  @override
  bool shouldRepaint(covariant MarcoPainter oldDelegate) => false;
}

class EsqueletoPainter extends CustomPainter {
  final Pose pose;
  final Size imagen;

  EsqueletoPainter(this.pose, this.imagen);

  @override
  void paint(Canvas canvas, Size size) {
    final linea = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final puntoPaint = Paint()
      ..color = Colors.yellowAccent;

    Offset? pos(PoseLandmarkType tipo) {
      final p = pose.landmarks[tipo];

      if (p == null || p.likelihood < 0.4) {
        return null;
      }

      final x = p.x / imagen.width * size.width;
      final y = p.y / imagen.height * size.height;

      return Offset(x, y);
    }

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
          Offset(
            p.x / imagen.width * size.width,
            p.y / imagen.height * size.height,
          ),
          5,
          puntoPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant EsqueletoPainter oldDelegate) {
    return oldDelegate.pose != pose;
  }
}

class OponentePainter extends CustomPainter {
  final bool impacto;
  final String objetivo;

  OponentePainter(this.impacto, this.objetivo);

  @override
  void paint(Canvas canvas, Size size) {
    final fondo = Paint()..color = const Color(0xFF141820);
    canvas.drawRect(Offset.zero & size, fondo);

    final cuerpo = Paint()
      ..color = impacto ? Colors.redAccent : Colors.white24;

    final centro = size.width / 2;
    final cabeza = Offset(centro, size.height * 0.20);

    canvas.drawCircle(cabeza, 25, cuerpo);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centro, size.height * 0.52),
          width: 75,
          height: 100,
        ),
        const Radius.circular(25),
      ),
      cuerpo,
    );

    canvas.drawLine(
      Offset(centro - 25, size.height * 0.48),
      Offset(centro - 65, size.height * 0.72),
      cuerpo..strokeWidth = 20,
    );

    canvas.drawLine(
      Offset(centro + 25, size.height * 0.48),
      Offset(centro + 65, size.height * 0.72),
      cuerpo..strokeWidth = 20,
    );

    canvas.drawLine(
      Offset(centro - 20, size.height * 0.65),
      Offset(centro - 30, size.height * 0.92),
      cuerpo..strokeWidth = 22,
    );

    canvas.drawLine(
      Offset(centro + 20, size.height * 0.65),
      Offset(centro + 30, size.height * 0.92),
      cuerpo..strokeWidth = 22,
    );

    final objetivoPaint = Paint()
      ..color = impacto ? Colors.yellowAccent : Colors.redAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;

    final zona = objetivo.contains('JAB') || objetivo.contains('CROSS')
        ? Offset(centro, size.height * 0.42)
        : cabeza;

    canvas.drawCircle(zona, 30, objetivoPaint);

    final texto = TextPainter(
      text: TextSpan(
        text: impacto ? '¡IMPACTO!' : 'OPONENTE VIRTUAL',
        style: TextStyle(
          color: impacto ? Colors.yellowAccent : Colors.orangeAccent,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    texto.layout();
    texto.paint(
      canvas,
      Offset((size.width - texto.width) / 2, size.height - 25),
    );
  }

  @override
  bool shouldRepaint(covariant OponentePainter oldDelegate) {
    return oldDelegate.impacto != impacto ||
        oldDelegate.objetivo != objetivo;
  }
}
