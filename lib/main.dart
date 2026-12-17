import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:shared_preferences/shared_preferences.dart';

extension PoseLandmarkPosition on PoseLandmark {
  Offset get position => Offset(x, y);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoxeoLibreApp());
}

class BoxeoLibreApp extends StatelessWidget {
  const BoxeoLibreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Boxeo Libre 3.0.1',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF080D16),
        colorScheme: const ColorScheme.dark(
          primary: Colors.greenAccent,
          secondary: Colors.amber,
        ),
      ),
      home: const MenuPrincipal(),
    );
  }
}

class MenuPrincipal extends StatefulWidget {
  const MenuPrincipal({super.key});

  @override
  State<MenuPrincipal> createState() => _MenuPrincipalState();
}

class _MenuPrincipalState extends State<MenuPrincipal> {
  int capitulo = 1;
  int victorias = 0;

  final rivales = [
    'Sombra',
    'El Técnico',
    'El Veloz',
    'El Tanque',
    'El Campeón',
  ];

  final objetivos = [
    'Conseguí 5 golpes correctos',
    'Conseguí 7 golpes correctos',
    'Conseguí 9 golpes correctos',
    'Conseguí 11 golpes correctos',
    'Conseguí 15 golpes correctos',
  ];

  @override
  void initState() {
    super.initState();
    cargar();
  }

  Future<void> cargar() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      capitulo =
          (p.getInt('historia_capitulo') ?? 1).clamp(1, 5).toInt();
      victorias = p.getInt('historia_victorias') ?? 0;
    });
  }

  Future<void> abrir(bool historia, int nivel) async {
    final resultado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CombatePage(
          historia: historia,
          nivel: nivel,
          rival: rivales[nivel - 1],
          objetivo: objetivos[nivel - 1],
        ),
      ),
    );

    if (resultado == true && historia) {
      final p = await SharedPreferences.getInstance();

      final actual = p.getInt('historia_capitulo') ?? 1;
      final nuevasVictorias =
          (p.getInt('historia_victorias') ?? 0) + 1;

      final nuevoCapitulo =
          math.max(actual, math.min(5, nivel + 1)).toInt();

      await p.setInt('historia_capitulo', nuevoCapitulo);
      await p.setInt('historia_victorias', nuevasVictorias);

      if (!mounted) return;

      setState(() {
        capitulo = nuevoCapitulo;
        victorias = nuevasVictorias;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const SizedBox(height: 30),
            const Icon(
              Icons.sports_mma,
              size: 85,
              color: Colors.greenAccent,
            ),
            const Text(
              'BOXEO LIBRE',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
                color: Colors.greenAccent,
              ),
            ),
            const Text(
              'VERSIÓN 3.0.1 • TU CUERPO ES EL CONTROL',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 35),
            boton(
              'MODO HISTORIA',
              'Desafíos y niveles desbloqueables',
              Colors.amber,
              mostrarHistoria,
            ),
            const SizedBox(height: 15),
            boton(
              'BOXEO LIBRE',
              'Entrenamiento con rival virtual',
              Colors.greenAccent,
              () => abrir(false, 1),
            ),
            const SizedBox(height: 15),
            boton(
              'ENTRENAMIENTO TÉCNICO',
              'Practicá movimientos y combinaciones',
              Colors.cyanAccent,
              () => abrir(false, 1),
            ),
            const SizedBox(height: 30),
            Card(
              color: const Color(0xFF182432),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      'TU CARRERA',
                      style: TextStyle(color: Colors.amber),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Capítulo $capitulo de 5',
                      style: const TextStyle(fontSize: 23),
                    ),
                    Text('Victorias: $victorias'),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: capitulo / 5,
                      color: Colors.greenAccent,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget boton(
    String titulo,
    String subtitulo,
    Color color,
    VoidCallback accion,
  ) {
    return InkWell(
      onTap: accion,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          border: Border.all(color: color, width: 1.5),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(Icons.sports_mma, color: color, size: 35),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    subtitulo,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 15),
          ],
        ),
      ),
    );
  }

  void mostrarHistoria() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF101C28),
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'TU CAMINO AL CAMPEONATO',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.amber,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            for (int i = 0; i < 5; i++)
              Card(
                color: i + 1 <= capitulo
                    ? const Color(0xFF203A31)
                    : const Color(0xFF18212B),
                child: ListTile(
                  leading: Icon(
                    i + 1 < capitulo
                        ? Icons.check_circle
                        : Icons.sports_mma,
                    color: i + 1 <= capitulo
                        ? Colors.greenAccent
                        : Colors.white38,
                  ),
                  title: Text('CAPÍTULO ${i + 1}'),
                  subtitle: Text('${rivales[i]}\n${objetivos[i]}'),
                  isThreeLine: true,
                  trailing: i + 1 == capitulo
                      ? const Icon(
                          Icons.play_arrow,
                          color: Colors.amber,
                        )
                      : null,
                  onTap: i + 1 <= capitulo
                      ? () {
                          Navigator.pop(context);
                          abrir(true, i + 1);
                        }
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class CombatePage extends StatefulWidget {
  final bool historia;
  final int nivel;
  final String rival;
  final String objetivo;

  const CombatePage({
    super.key,
    required this.historia,
    required this.nivel,
    required this.rival,
    required this.objetivo,
  });

  @override
  State<CombatePage> createState() => _CombatePageState();
}

class _CombatePageState extends State<CombatePage>
    with WidgetsBindingObserver {
  CameraController? camara;
  late PoseDetector detector;

  final FlutterTts voz = FlutterTts();

  bool iniciando = true;
  bool entrenando = false;
  bool victoria = false;
  bool knockout = false;
  bool procesando = false;
  bool atacando = false;
  bool impactando = false;

  int puntos = 0;
  int aciertos = 0;
  int golpesRecibidos = 0;
  int defensas = 0;

  String mensaje = 'Preparando cámara...';
  String movimiento = 'GUARDIA';
  String dialogo = 'Te estaba esperando.';

  Pose? poseAnterior;
  Pose? ultimaPose;

  int ancho = 1;
  int alto = 1;

  Timer? ataqueTimer;
  Timer? efectoTimer;

  final movimientos = [
    'JAB',
    'CROSS',
    'GANCHO',
    'UPPERCUT',
    'GUARDIA',
    'ESQUIVA',
    'AGACHATE',
  ];

  int get objetivoAciertos {
    const objetivos = [5, 7, 9, 11, 15];
    return widget.historia
        ? objetivos[widget.nivel - 1]
        : 999999;
  }

  int get maxGolpes => 4 + widget.nivel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    detector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
      ),
    );

    configurarVoz();
    iniciarCamara();
  }

  Future<void> configurarVoz() async {
    try {
      await voz.setLanguage('es-ES');
      await voz.setSpeechRate(0.43);
      await voz.setPitch(0.92);
      await voz.awaitSpeakCompletion(true);
    } catch (_) {}
  }

  Future<void> hablar(String texto) async {
    try {
      await voz.stop();
      await voz.speak(texto);
    } catch (_) {}
  }

  Future<void> iniciarCamara() async {
    if (camara != null || !mounted) return;

    try {
      final lista = await availableCameras();

      if (lista.isEmpty) {
        throw Exception('No hay cámaras disponibles');
      }

      final elegida = lista.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => lista.first,
      );

      final controller = CameraController(
        elegida,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      camara = controller;
      await controller.startImageStream(analizar);

      if (!mounted) return;

      setState(() {
        iniciando = false;
        mensaje = 'Ubicate frente a la cámara';
      });

      hablar(
        'Boxeo Libre tres punto cero. '
        'Ubicate frente a la cámara y prepará tu guardia.',
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        iniciando = false;
        mensaje = 'Revisá el permiso de cámara';
      });
    }
  }

  Uint8List convertir(CameraImage image) {
    final w = image.width;
    final h = image.height;

    final out = Uint8List(w * h + (w * h ~/ 2));

    final y = image.planes[0];
    final u = image.planes[1];
    final v = image.planes[2];

    int destino = 0;

    for (int fila = 0; fila < h; fila++) {
      for (int x = 0; x < w; x++) {
        out[destino++] = y.bytes[
            fila * y.bytesPerRow + x * (y.bytesPerPixel ?? 1)];
      }
    }

    for (int fila = 0; fila < h ~/ 2; fila++) {
      for (int x = 0; x < w ~/ 2; x++) {
        final ui =
            fila * u.bytesPerRow + x * (u.bytesPerPixel ?? 1);
        final vi =
            fila * v.bytesPerRow + x * (v.bytesPerPixel ?? 1);

        out[destino++] = v.bytes[vi];
        out[destino++] = u.bytes[ui];
      }
    }

    return out;
  }

  Future<void> analizar(CameraImage image) async {
    if (procesando || camara == null || !mounted) return;

    procesando = true;

    try {
      final rotacion = InputImageRotationValue.fromRawValue(
            camara!.description.sensorOrientation,
          ) ??
          InputImageRotation.rotation0deg;

      final gira =
          rotacion == InputImageRotation.rotation90deg ||
          rotacion == InputImageRotation.rotation270deg;

      ancho = gira ? image.height : image.width;
      alto = gira ? image.width : image.height;

      final input = InputImage.fromBytes(
        bytes: convertir(image),
        metadata: InputImageMetadata(
          size: Size(
            image.width.toDouble(),
            image.height.toDouble(),
          ),
          rotation: rotacion,
          format: InputImageFormat.nv21,
          bytesPerRow: image.width,
        ),
      );

      final poses = await detector.processImage(input);

      if (!mounted) return;

      if (poses.isNotEmpty) {
        poseAnterior = ultimaPose;
        ultimaPose = poses.first;

        if (entrenando) {
          detectarMovimiento(poses.first);
        }
      }

      if (mounted) setState(() {});
    } catch (_) {
      // Se evita interrumpir el flujo de cámara.
    } finally {
      procesando = false;
    }
  }

  PoseLandmark? punto(Pose p, PoseLandmarkType tipo) {
    return p.landmarks[tipo];
  }

  double distancia(Offset a, Offset b) {
    return math.sqrt(
      math.pow(a.dx - b.dx, 2) +
          math.pow(a.dy - b.dy, 2),
    );
  }

  bool valido(Pose p) {
    final tipos = [
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.leftWrist,
      PoseLandmarkType.rightWrist,
      PoseLandmarkType.leftElbow,
      PoseLandmarkType.rightElbow,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.rightHip,
    ];

    return tipos.every((t) {
      final l = p.landmarks[t];
      return l != null && l.likelihood > 0.35;
    });
  }  void detectarMovimiento(Pose p) {
    final ant = poseAnterior;

    if (ant == null || !valido(p) || !valido(ant)) return;

    final izq = punto(p, PoseLandmarkType.leftWrist);
    final der = punto(p, PoseLandmarkType.rightWrist);
    final izqAnt = punto(ant, PoseLandmarkType.leftWrist);
    final derAnt = punto(ant, PoseLandmarkType.rightWrist);
    final nariz = punto(p, PoseLandmarkType.nose);
    final hIzq = punto(p, PoseLandmarkType.leftShoulder);
    final hDer = punto(p, PoseLandmarkType.rightShoulder);
    final cIzq = punto(p, PoseLandmarkType.leftHip);
    final cDer = punto(p, PoseLandmarkType.rightHip);
    final cIzqAnt = punto(ant, PoseLandmarkType.leftHip);
    final cDerAnt = punto(ant, PoseLandmarkType.rightHip);

    if (izq == null ||
        der == null ||
        izqAnt == null ||
        derAnt == null ||
        nariz == null ||
        hIzq == null ||
        hDer == null ||
        cIzq == null ||
        cDer == null ||
        cIzqAnt == null ||
        cDerAnt == null) {
      return;
    }

    final escala = distancia(hIzq.position, hDer.position);

    if (escala < 20) return;

    final mi = distancia(izq.position, izqAnt.position);
    final md = distancia(der.position, derAnt.position);

    final guardia =
        distancia(izq.position, nariz.position) < escala * 0.8 &&
        distancia(der.position, nariz.position) < escala * 0.8;

    final jab = mi > escala * 0.28 &&
        izq.x < hIzq.x - escala * 0.15;

    final cross = md > escala * 0.28 &&
        der.x > hDer.x + escala * 0.15;

    final gancho =
        mi > escala * 0.25 || md > escala * 0.25;

    final uppercut =
        (izq.y < izqAnt.y - escala * 0.15 &&
                mi > escala * 0.20) ||
            (der.y < derAnt.y - escala * 0.15 &&
                md > escala * 0.20);

    final agacharse =
        (cIzq.y + cDer.y) / 2 >
            (cIzqAnt.y + cDerAnt.y) / 2 + escala * 0.12;

    final esquiva = mi > escala * 0.15 &&
        md > escala * 0.15 &&
        (izq.y < izqAnt.y || der.y < derAnt.y);

    bool correcto = false;

    switch (movimiento) {
      case 'JAB':
        correcto = jab;
        break;
      case 'CROSS':
        correcto = cross;
        break;
      case 'GANCHO':
        correcto = gancho;
        break;
      case 'UPPERCUT':
        correcto = uppercut;
        break;
      case 'GUARDIA':
        correcto = guardia;
        break;
      case 'ESQUIVA':
        correcto = esquiva;
        break;
      case 'AGACHATE':
        correcto = agacharse;
        break;
    }

    if (correcto) registrarAcierto();
  }

  void comenzar() {
    if (entrenando) return;

    setState(() {
      entrenando = true;
      victoria = false;
      knockout = false;
      atacando = false;
      impactando = false;

      puntos = 0;
      aciertos = 0;
      golpesRecibidos = 0;
      defensas = 0;

      movimiento =
          movimientos[math.Random().nextInt(movimientos.length)];

      mensaje = '¡Comienza el combate!';
      dialogo = '¡Vamos! Demostrame lo que sabés.';
    });

    hablar('Comienza el combate. Prepará tu guardia.');
    programarAtaque();
  }

  void registrarAcierto() {
    if (!entrenando || victoria || knockout) return;

    setState(() {
      aciertos++;
      puntos += 10;
      impactando = true;
      mensaje = '¡Golpe correcto! +10';
      dialogo = '¡Buen golpe!';
    });

    efectoTimer?.cancel();

    efectoTimer = Timer(
      const Duration(milliseconds: 600),
      () {
        if (mounted) {
          setState(() => impactando = false);
        }
      },
    );

    hablar('Bien hecho. Buen golpe.');

    if (aciertos >= objetivoAciertos) {
      finalizarVictoria();
      return;
    }

    movimiento =
        movimientos[math.Random().nextInt(movimientos.length)];
  }

  void programarAtaque() {
    ataqueTimer?.cancel();

    if (!entrenando || victoria || knockout) return;

    final demora = math.max(2, 6 - widget.nivel).toInt();

    ataqueTimer = Timer(
      Duration(seconds: demora + math.Random().nextInt(2)),
      () {
        if (!mounted || !entrenando) return;

        setState(() {
          atacando = true;
          mensaje = '¡DEFENDETE!';
          dialogo = '¡Voy a atacar! ¡Prepará tu guardia!';
        });

        hablar('Voy a atacar. Prepará tu guardia.');

        efectoTimer?.cancel();

        efectoTimer = Timer(
          const Duration(milliseconds: 1400),
          resolverAtaque,
        );
      },
    );
  }

  void resolverAtaque() {
    if (!mounted || !entrenando) return;

    bool defendido = false;
    final p = ultimaPose;

    if (p != null && valido(p)) {
      final nariz = punto(p, PoseLandmarkType.nose);
      final izq = punto(p, PoseLandmarkType.leftWrist);
      final der = punto(p, PoseLandmarkType.rightWrist);
      final hIzq = punto(p, PoseLandmarkType.leftShoulder);
      final hDer = punto(p, PoseLandmarkType.rightShoulder);

      if (nariz != null &&
          izq != null &&
          der != null &&
          hIzq != null &&
          hDer != null) {
        final escala =
            distancia(hIzq.position, hDer.position);

        defendido =
            distancia(izq.position, nariz.position) <
                    escala * 0.8 &&
                distancia(der.position, nariz.position) <
                    escala * 0.8;
      }
    }

    setState(() {
      atacando = false;

      if (defendido) {
        defensas++;
        puntos += 5;
        mensaje = '¡Buena defensa! +5';
        dialogo = '¡Buena guardia!';
      } else {
        golpesRecibidos++;
        impactando = true;
        mensaje = '¡Te golpeó! Volvé a la guardia';
        dialogo = '¡Te alcancé!';
      }
    });

    if (!defendido) {
      efectoTimer?.cancel();

      efectoTimer = Timer(
        const Duration(milliseconds: 600),
        () {
          if (mounted) {
            setState(() => impactando = false);
          }
        },
      );
    }

    if (golpesRecibidos >= maxGolpes) {
      finalizarKnockout();
    } else {
      programarAtaque();
    }
  }

  Future<void> finalizarVictoria() async {
    if (!mounted || !entrenando) return;

    ataqueTimer?.cancel();
    efectoTimer?.cancel();

    setState(() {
      entrenando = false;
      victoria = true;
      knockout = false;
      atacando = false;
      impactando = false;
      mensaje = '¡VICTORIA!';
      dialogo = '¡Ganaste! Sos un gran boxeador.';
    });

    await hablar('Victoria. Ganaste el combate.');

    // El menú principal registra la victoria
    // cuando recibe el resultado del combate.
  }

  void finalizarKnockout() {
    if (!mounted) return;

    ataqueTimer?.cancel();
    efectoTimer?.cancel();

    setState(() {
      entrenando = false;
      knockout = true;
      victoria = false;
      atacando = false;
      mensaje = 'KNOCKOUT';
      dialogo = 'Esta vez gané. ¡Volvé a intentarlo!';
    });

    hablar('Knockout. Entrenamiento finalizado.');
  }

  void reiniciar() {
    ataqueTimer?.cancel();
    efectoTimer?.cancel();

    setState(() {
      entrenando = false;
      victoria = false;
      knockout = false;
      atacando = false;
      impactando = false;

      puntos = 0;
      aciertos = 0;
      defensas = 0;
      golpesRecibidos = 0;

      mensaje = 'Preparado para volver a entrenar';
      dialogo = 'Te estaba esperando.';
      movimiento = 'GUARDIA';
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      final controller = camara;
      camara = null;

      if (controller != null) {
        controller.dispose();
      }
    } else if (state == AppLifecycleState.resumed) {
      iniciarCamara();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    ataqueTimer?.cancel();
    efectoTimer?.cancel();

    camara?.dispose();
    detector.close();
    voz.stop();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (camara != null && camara!.value.isInitialized)
              CameraPreview(camara!)
            else
              const ColoredBox(
                color: Color(0xFF080D16),
                child: Center(
                  child: CircularProgressIndicator(
                    color: Colors.greenAccent,
                  ),
                ),
              ),

            CustomPaint(
              painter: RivalPainter(
                atacando: atacando,
                impactando: impactando,
                knockout: knockout,
              ),
            ),

            interfaz(),
          ],
        ),
      ),
    );
  }

  Widget interfaz() {
    return Column(
      children: [
        Container(
          color: Colors.black.withOpacity(0.8),
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  Navigator.pop(context, victoria);
                },
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: Text(
                  widget.historia
                      ? 'HISTORIA • NIVEL ${widget.nivel}'
                      : 'BOXEO LIBRE 3.0.1',
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '$puntos PTS',
                style: const TextStyle(
                  color: Colors.amber,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        if (widget.historia)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              '${widget.rival.toUpperCase()} • ${widget.objetivo}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.amber,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

        const Spacer(),

        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.82),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: atacando
                  ? Colors.redAccent
                  : Colors.greenAccent,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Text(
                widget.rival.toUpperCase(),
                style: const TextStyle(
                  color: Colors.amber,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                dialogo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                mensaje,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.greenAccent,
                ),
              ),
              if (entrenando)
                Text(
                  movimiento,
                  style: const TextStyle(
                    color: Colors.amber,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
            ],
          ),
        ),

        Container(
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.85),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Text('ACIERTOS: $aciertos / $objetivoAciertos'),
              Text('DEFENSAS: $defensas'),
              Text(
                'GOLPES RECIBIDOS: $golpesRecibidos / $maxGolpes',
              ),
              const SizedBox(height: 12),

              if (!entrenando && !knockout && !victoria)
                ElevatedButton(
                  onPressed: comenzar,
                  child: const Text('COMENZAR COMBATE'),
                ),

              if (knockout || victoria)
                ElevatedButton(
                  onPressed: () {
                    if (victoria) {
                      Navigator.pop(context, true);
                    } else {
                      reiniciar();
                    }
                  },
                  child: Text(
                    victoria
                        ? 'CONTINUAR'
                        : 'VOLVER A ENTRENAR',
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}class RivalPainter extends CustomPainter {
  final bool atacando;
  final bool impactando;
  final bool knockout;

  RivalPainter({
    required this.atacando,
    required this.impactando,
    required this.knockout,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.height / 760;
    final x = size.width * 0.50;
    final y = size.height * 0.83;

    final color = knockout
        ? Colors.grey
        : impactando
            ? Colors.amber
            : const Color(0xFFEA7444);

    final piel = Paint()..color = color;

    final sombra = Paint()
      ..color = Colors.black.withOpacity(0.3);

    final pantalon = Paint()
      ..color = const Color(0xFF101C28);

    final borde = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s;

    Offset p(double dx, double dy) {
      return Offset(x + dx * s, y - dy * s);
    }

    // Sombra del personaje.
    canvas.drawOval(
      Rect.fromCenter(
        center: p(0, -5),
        width: 220 * s,
        height: 35 * s,
      ),
      sombra,
    );

    // Cabeza.
    canvas.drawOval(
      Rect.fromCenter(
        center: p(0, 515),
        width: 90 * s,
        height: 105 * s,
      ),
      piel,
    );

    // Pelo.
    canvas.drawArc(
      Rect.fromCenter(
        center: p(0, 535),
        width: 90 * s,
        height: 105 * s,
      ),
      math.pi,
      math.pi,
      false,
      Paint()..color = const Color(0xFF171717),
    );

    // Ojos.
    final ojo = Paint()..color = Colors.black;

    canvas.drawCircle(p(-19, 520), 5 * s, ojo);
    canvas.drawCircle(p(19, 520), 5 * s, ojo);

    // Cuello.
    canvas.drawRect(
      Rect.fromCenter(
        center: p(0, 455),
        width: 40 * s,
        height: 55 * s,
      ),
      piel,
    );

    // Torso musculoso.
    final torso = Path()
      ..moveTo(x - 100 * s, y - 425 * s)
      ..quadraticBezierTo(
        x - 145 * s,
        y - 400 * s,
        x - 125 * s,
        y - 300 * s,
      )
      ..lineTo(x - 70 * s, y - 235 * s)
      ..lineTo(x + 70 * s, y - 235 * s)
      ..lineTo(x + 125 * s, y - 300 * s)
      ..quadraticBezierTo(
        x + 145 * s,
        y - 400 * s,
        x + 100 * s,
        y - 425 * s,
      )
      ..close();

    canvas.drawPath(torso, piel);
    canvas.drawPath(torso, borde);

    // Abdomen.
    canvas.drawLine(p(-35, 345), p(35, 345), borde);
    canvas.drawLine(p(-30, 300), p(30, 300), borde);
    canvas.drawLine(p(0, 380), p(0, 260), borde);

    // Shorts.
    final shorts = Path()
      ..moveTo(x - 75 * s, y - 245 * s)
      ..lineTo(x + 75 * s, y - 245 * s)
      ..lineTo(x + 100 * s, y - 150 * s)
      ..lineTo(x + 15 * s, y - 145 * s)
      ..lineTo(x, y - 190 * s)
      ..lineTo(x - 15 * s, y - 145 * s)
      ..lineTo(x - 100 * s, y - 150 * s)
      ..close();

    canvas.drawPath(shorts, pantalon);
    canvas.drawPath(shorts, borde);

    // Piernas.
    final pierna = Paint()
      ..color = piel.color
      ..strokeWidth = 35 * s
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(p(-45, 155), p(-60, 45), pierna);
    canvas.drawLine(p(45, 155), p(60, 45), pierna);

    // Botas.
    final botas = Paint()
      ..color = Colors.black
      ..strokeWidth = 40 * s
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(p(-60, 45), p(-80, 15), botas);
    canvas.drawLine(p(60, 45), p(80, 15), botas);

    // Brazos.
    final brazo = Paint()
      ..color = piel.color
      ..strokeCap = StrokeCap.round;

    brazo.strokeWidth = 45 * s;

    canvas.drawLine(
      p(-100, 420),
      p(-125, 340),
      brazo,
    );

    brazo.strokeWidth = 40 * s;

    canvas.drawLine(
      p(-125, 340),
      p(-55, 395),
      brazo,
    );

    brazo.strokeWidth = 45 * s;

    canvas.drawLine(
      p(100, 420),
      p(125, 340),
      brazo,
    );

    brazo.strokeWidth = 40 * s;

    canvas.drawLine(
      p(125, 340),
      p(55, 395),
      brazo,
    );

    // Guantes.
    final guante = Paint()
      ..color = Colors.redAccent;

    if (atacando) {
      canvas.drawCircle(p(-175, 390), 43 * s, guante);
      canvas.drawCircle(p(55, 395), 35 * s, guante);

      final brazoAtaque = Paint()
        ..color = piel.color
        ..strokeWidth = 35 * s
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        p(100, 420),
        p(-175, 390),
        brazoAtaque,
      );
    } else {
      canvas.drawCircle(p(-55, 395), 35 * s, guante);
      canvas.drawCircle(p(55, 395), 35 * s, guante);
    }

    // Efecto de impacto.
    if (impactando) {
      final efecto = Paint()
        ..color = Colors.amber
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 * s;

      canvas.drawCircle(p(0, 515), 75 * s, efecto);
      canvas.drawCircle(p(0, 350), 100 * s, efecto);
    }

    // Indicador de K.O.
    if (knockout) {
      final texto = TextPainter(
        text: const TextSpan(
          text: 'K.O.',
          style: TextStyle(
            color: Colors.redAccent,
            fontSize: 45,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      texto.layout();

      texto.paint(
        canvas,
        p(-texto.width / 2 / s, 600),
      );
    }
  }

  @override
  bool shouldRepaint(covariant RivalPainter oldDelegate) {
    return oldDelegate.atacando != atacando ||
        oldDelegate.impactando != impactando ||
        oldDelegate.knockout != knockout;
  }
}
