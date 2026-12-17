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
      title: 'Boxeo Libre 3.1',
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

  final List<String> rivales = [
    'Sombra',
    'El Técnico',
    'El Veloz',
    'El Tanque',
    'El Campeón',
  ];

  final List<String> objetivos = [
    'Derrotá a Sombra',
    'Derrotá al Técnico',
    'Derrotá al Veloz',
    'Derrotá al Tanque',
    'Derrotá al Campeón',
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
      capitulo = (p.getInt('historia_capitulo') ?? 1)
          .clamp(1, 5)
          .toInt();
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
            const SizedBox(height: 8),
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
              'VERSIÓN 3.1 • TU CUERPO ES EL CONTROL',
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
                  subtitle: Text(
                    '${rivales[i]}\n${objetivos[i]}',
                  ),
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
    with WidgetsBindingObserver, TickerProviderStateMixin {
  CameraController? camara;
  late PoseDetector detector;

  final FlutterTts voz = FlutterTts();

  late AnimationController animacionRival;
  late AnimationController animacionKo;

  bool iniciando = true;
  bool entrenando = false;
  bool victoria = false;
  bool knockout = false;
  bool rivalCaido = false;
  bool procesando = false;
  bool atacando = false;
  bool impactando = false;
  bool golpeBloqueado = false;

  int puntos = 0;
  int aciertos = 0;
  int golpesRecibidos = 0;
  int defensas = 0;
  int vidaRival = 10;
  int vidaMaximaRival = 10;

  String mensaje = 'Preparando cámara...';
  String movimiento = 'GUARDIA';
  String dialogo = 'Te estaba esperando.';

  Pose? poseAnterior;
  Pose? ultimaPose;

  int ancho = 1;
  int alto = 1;

  Timer? ataqueTimer;
  Timer? efectoTimer;
  Timer? bloqueoTimer;

  final List<String> movimientos = [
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
        : 12;
  }

  int get maxGolpes => 4 + widget.nivel;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    vidaMaximaRival = objetivoAciertos;
    vidaRival = vidaMaximaRival;

    animacionRival = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    animacionKo = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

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
        'Boxeo Libre tres punto uno. '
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
            fila * y.bytesPerRow +
                x * (y.bytesPerPixel ?? 1)];
      }
    }

    for (int fila = 0; fila < h ~/ 2; fila++) {
      for (int x = 0; x < w ~/ 2; x++) {
        final ui = fila * u.bytesPerRow +
            x * (u.bytesPerPixel ?? 1);
        final vi = fila * v.bytesPerRow +
            x * (v.bytesPerPixel ?? 1);

        out[destino++] = v.bytes[vi];
        out[destino++] = u.bytes[ui];
      }
    }

    return out;
  }  Future<void> analizar(CameraImage image) async {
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
  }

  void detectarMovimiento(Pose p) {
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

    bloqueoTimer?.cancel();
    golpeBloqueado = false;

    setState(() {
      entrenando = true;
      victoria = false;
      knockout = false;
      rivalCaido = false;
      atacando = false;
      impactando = false;

      puntos = 0;
      aciertos = 0;
      golpesRecibidos = 0;
      defensas = 0;

      vidaRival = vidaMaximaRival;

      movimiento =
          movimientos[math.Random().nextInt(movimientos.length)];

      mensaje = '¡Comienza el combate!';
      dialogo = '¡Vamos! Demostrame lo que sabés.';
    });

    animacionKo.reset();

    hablar('Comienza el combate. Prepará tu guardia.');
    programarAtaque();
  }

  void registrarAcierto() {
    if (!entrenando ||
        victoria ||
        knockout ||
        rivalCaido ||
        golpeBloqueado) {
      return;
    }

    golpeBloqueado = true;

    bloqueoTimer?.cancel();
    bloqueoTimer = Timer(
      const Duration(milliseconds: 650),
      () {
        golpeBloqueado = false;
      },
    );

    final esGolpe = movimiento == 'JAB' ||
        movimiento == 'CROSS' ||
        movimiento == 'GANCHO' ||
        movimiento == 'UPPERCUT';

    if (esGolpe) {
      golpearRival();
    } else {
      setState(() {
        aciertos++;
        puntos += 5;
        defensas++;
        mensaje = '¡Buena técnica defensiva! +5';
        dialogo = '¡Muy bien! Seguí moviéndote.';
      });

      hablar('Buena defensa.');
    }

    if (!entrenando || rivalCaido) return;

    movimiento =
        movimientos[math.Random().nextInt(movimientos.length)];
  }

  void golpearRival() {
    if (!entrenando || vidaRival <= 0) return;

    final nombreGolpe = movimiento;

    setState(() {
      aciertos++;
      puntos += 10;
      vidaRival = math.max(0, vidaRival - 1);
      impactando = true;
      mensaje = '¡IMPACTO! +10';
      dialogo = '¡Buen golpe! ¡Me hiciste sentir eso!';
    });

    efectoTimer?.cancel();
    efectoTimer = Timer(
      const Duration(milliseconds: 420),
      () {
        if (mounted) {
          setState(() => impactando = false);
        }
      },
    );

    hablar(nombreGolpe.toLowerCase() + '. ¡Buen golpe!');

    if (vidaRival <= 0) {
      finalizarVictoria();
    }
  }

  void programarAtaque() {
    ataqueTimer?.cancel();

    if (!entrenando || victoria || knockout || rivalCaido) return;

    final demora = math.max(2, 6 - widget.nivel).toInt();

    ataqueTimer = Timer(
      Duration(seconds: demora + math.Random().nextInt(2)),
      () {
        if (!mounted || !entrenando || rivalCaido) return;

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
    if (!mounted || !entrenando || rivalCaido) return;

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
        final escala = distancia(
          hIzq.position,
          hDer.position,
        );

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
    if (!mounted || !entrenando || rivalCaido) return;

    ataqueTimer?.cancel();
    efectoTimer?.cancel();
    bloqueoTimer?.cancel();

    setState(() {
      entrenando = false;
      rivalCaido = true;
      victoria = false;
      knockout = false;
      atacando = false;
      impactando = false;
      mensaje = '¡KNOCKOUT AL RIVAL!';
      dialogo = '¡Increíble! ¡Lo mandaste a la lona!';
    });

    hablar('¡Knockout! ¡Ganaste el combate!');

    try {
      await animacionKo.forward(from: 0);
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      victoria = true;
      mensaje = '¡VICTORIA!';
      dialogo = '¡Ganaste! Sos un gran boxeador.';
    });
  }

  void finalizarKnockout() {
    if (!mounted || !entrenando) return;

    ataqueTimer?.cancel();
    efectoTimer?.cancel();
    bloqueoTimer?.cancel();

    setState(() {
      entrenando = false;
      knockout = true;
      victoria = false;
      rivalCaido = false;
      atacando = false;
      mensaje = 'KNOCKOUT';
      dialogo = 'Esta vez gané. ¡Volvé a intentarlo!';
    });

    hablar('Knockout. Entrenamiento finalizado.');
  }

  void reiniciar() {
    ataqueTimer?.cancel();
    efectoTimer?.cancel();
    bloqueoTimer?.cancel();
    golpeBloqueado = false;

    animacionKo.reset();

    setState(() {
      entrenando = false;
      victoria = false;
      knockout = false;
      rivalCaido = false;
      atacando = false;
      impactando = false;

      puntos = 0;
      aciertos = 0;
      defensas = 0;
      golpesRecibidos = 0;
      vidaRival = vidaMaximaRival;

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
    bloqueoTimer?.cancel();

    animacionRival.dispose();
    animacionKo.dispose();

    camara?.dispose();
    detector.close();
    voz.stop();

    super.dispose();
  }  @override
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

            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  animacionRival,
                  animacionKo,
                ]),
                builder: (context, child) {
                  return CustomPaint(
                    painter: RivalPainter(
                      atacando: atacando,
                      impactando: impactando,
                      rivalCaido: rivalCaido,
                      animacion: animacionRival.value,
                      progresoKo: animacionKo.value,
                      pose: ultimaPose,
                      anchoImagen: ancho.toDouble(),
                      altoImagen: alto.toDouble(),
                      espejo: camara?.description.lensDirection ==
                          CameraLensDirection.front,
                    ),
                  );
                },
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
          color: Colors.black.withOpacity(0.82),
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 5,
          ),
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
                      : 'BOXEO LIBRE 3.1',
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
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.78),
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
              const SizedBox(height: 7),
              Row(
                children: [
                  const Icon(
                    Icons.favorite,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: vidaRival / vidaMaximaRival,
                        minHeight: 11,
                        backgroundColor: Colors.white12,
                        color: vidaRival <=
                                vidaMaximaRival * 0.30
                            ? Colors.redAccent
                            : Colors.greenAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$vidaRival/$vidaMaximaRival',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                dialogo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                mensaje,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.greenAccent,
                ),
              ),
              if (entrenando)
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Text(
                    movimiento,
                    style: const TextStyle(
                      color: Colors.amber,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
        ),

        Container(
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.88),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white24,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text('GOLPES: $aciertos'),
                  Text('DEFENSAS: $defensas'),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                'GOLPES RECIBIDOS: $golpesRecibidos / $maxGolpes',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),

              if (iniciando)
                const CircularProgressIndicator(
                  color: Colors.greenAccent,
                ),

              if (!iniciando &&
                  !entrenando &&
                  !knockout &&
                  !victoria &&
                  !rivalCaido)
                ElevatedButton.icon(
                  onPressed: comenzar,
                  icon: const Icon(Icons.sports_mma),
                  label: const Text('COMENZAR COMBATE'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 13,
                    ),
                  ),
                ),

              if (knockout || victoria)
                ElevatedButton.icon(
                  onPressed: () {
                    if (victoria) {
                      Navigator.pop(context, true);
                    } else {
                      reiniciar();
                    }
                  },
                  icon: Icon(
                    victoria
                        ? Icons.emoji_events
                        : Icons.refresh,
                  ),
                  label: Text(
                    victoria
                        ? 'CONTINUAR'
                        : 'VOLVER A ENTRENAR',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: victoria
                        ? Colors.amber
                        : Colors.green,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 13,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class RivalPainter extends CustomPainter {
  final bool atacando;
  final bool impactando;
  final bool rivalCaido;
  final double animacion;
  final double progresoKo;
  final Pose? pose;
  final double anchoImagen;
  final double altoImagen;
  final bool espejo;

  RivalPainter({
    required this.atacando,
    required this.impactando,
    required this.rivalCaido,
    required this.animacion,
    required this.progresoKo,
    required this.pose,
    required this.anchoImagen,
    required this.altoImagen,
    required this.espejo,
  });

  Offset p(double x, double y) {
    return Offset(x, -y);
  }

  void dibujarGuante(
    Canvas canvas,
    Offset centro,
    double radio,
    Color color,
  ) {
    final pintura = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final borde = Paint()
      ..color = Colors.white.withOpacity(0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(centro, radio, pintura);
    canvas.drawCircle(centro, radio, borde);

    final muneca = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(
          centro.dx,
          centro.dy + radio * 0.75,
        ),
        width: radio * 1.15,
        height: radio * 0.65,
      ),
      Radius.circular(radio * 0.2),
    );

    canvas.drawRRect(muneca, pintura);
    canvas.drawRRect(muneca, borde);

    canvas.drawArc(
      Rect.fromCenter(
        center: centro,
        width: radio * 1.1,
        height: radio * 0.8,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void dibujarGuantesUsuario(Canvas canvas, Size size) {
    final actual = pose;
    if (actual == null ||
        anchoImagen <= 0 ||
        altoImagen <= 0) {
      return;
    }

    final izquierda =
        actual.landmarks[PoseLandmarkType.leftWrist];
    final derecha =
        actual.landmarks[PoseLandmarkType.rightWrist];

    if (izquierda == null || derecha == null) return;

    final escala = math.max(
      size.width / anchoImagen,
      size.height / altoImagen,
    );

    final desplazamientoX =
        (size.width - anchoImagen * escala) / 2;

    final desplazamientoY =
        (size.height - altoImagen * escala) / 2;

    Offset convertirPunto(PoseLandmark punto) {
      double x = punto.x;

      if (espejo) {
        x = anchoImagen - x;
      }

      return Offset(
        x * escala + desplazamientoX,
        punto.y * escala + desplazamientoY,
      );
    }

    final manoIzquierda = convertirPunto(izquierda);
    final manoDerecha = convertirPunto(derecha);

    if (izquierda.likelihood > 0.35) {
      dibujarGuante(
        canvas,
        manoIzquierda,
        18,
        const Color(0xFFDB2929),
      );
    }

    if (derecha.likelihood > 0.35) {
      dibujarGuante(
        canvas,
        manoDerecha,
        18,
        const Color(0xFFDB2929),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    dibujarGuantesUsuario(canvas, size);

    final escala = math.min(
      size.width / 420,
      size.height / 760,
    );

    final x = size.width * 0.72;
    final y = size.height * 0.84;

    final balanceo = math.sin(
      animacion * math.pi * 2,
    );

    final inclinacion = atacando ? -0.10 : balanceo * 0.025;

    final caida = rivalCaido
        ? Curves.easeInOutCubic.transform(
            progresoKo.clamp(0.0, 1.0),
          )
        : 0.0;

    canvas.save();

    canvas.translate(x, y);
    canvas.scale(escala, escala);

    canvas.rotate(inclinacion - caida * 1.25);

    canvas.translate(
      balanceo * 5,
      caida * 90,
    );

    final transparencia = rivalCaido
        ? 0.62
        : 0.52;

    final piel = Paint()
      ..color = (impactando
              ? Colors.amber
              : const Color(0xFFEA8A65))
          .withOpacity(transparencia);

    final borde = Paint()
      ..color = Colors.white.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final sombra = Paint()
      ..color = Colors.black.withOpacity(0.30);

    final pantalon = Paint()
      ..color = const Color(0xFF142337).withOpacity(0.85);

    final guante = Paint()
      ..color = const Color(0xFFDC202E).withOpacity(0.95);

    final pierna = Paint()
      ..color = piel.color
      ..strokeWidth = 37
      ..strokeCap = StrokeCap.round;

    final bota = Paint()
      ..color = const Color(0xFF111820)
      ..strokeWidth = 39
      ..strokeCap = StrokeCap.round;

    Offset punto(double dx, double dy) {
      return p(dx, dy);
    }

    canvas.drawOval(
      Rect.fromCenter(
        center: punto(0, 4),
        width: 220,
        height: 35,
      ),
      sombra,
    );

    // Piernas.
    canvas.drawLine(
      punto(-43, 155),
      punto(-58, 48),
      pierna,
    );

    canvas.drawLine(
      punto(43, 155),
      punto(58, 48),
      pierna,
    );

    // Botas.
    canvas.drawLine(
      punto(-58, 48),
      punto(-82, 18),
      bota,
    );

    canvas.drawLine(
      punto(58, 48),
      punto(82, 18),
      bota,
    );

    // Pantalón.
    final shorts = Path()
      ..moveTo(punto(-76, 245).dx, punto(-76, 245).dy)
      ..lineTo(punto(76, 245).dx, punto(76, 245).dy)
      ..lineTo(punto(100, 150).dx, punto(100, 150).dy)
      ..lineTo(punto(15, 145).dx, punto(15, 145).dy)
      ..lineTo(punto(0, 190).dx, punto(0, 190).dy)
      ..lineTo(punto(-15, 145).dx, punto(-15, 145).dy)
      ..lineTo(punto(-100, 150).dx, punto(-100, 150).dy)
      ..close();

    canvas.drawPath(shorts, pantalon);
    canvas.drawPath(shorts, borde);

    // Torso.
    final torso = Path()
      ..moveTo(punto(-100, 425).dx, punto(-100, 425).dy)
      ..quadraticBezierTo(
        punto(-145, 400).dx,
        punto(-145, 400).dy,
        punto(-125, 300).dx,
        punto(-125, 300).dy,
      )
      ..lineTo(punto(-70, 235).dx, punto(-70, 235).dy)
      ..lineTo(punto(70, 235).dx, punto(70, 235).dy)
      ..lineTo(punto(125, 300).dx, punto(125, 300).dy)
      ..quadraticBezierTo(
        punto(145, 400).dx,
        punto(145, 400).dy,
        punto(100, 425).dx,
        punto(100, 425).dy,
      )
      ..close();

    canvas.drawPath(torso, piel);
    canvas.drawPath(torso, borde);

    // Abdomen.
    canvas.drawLine(punto(-35, 345), punto(35, 345), borde);
    canvas.drawLine(punto(-30, 300), punto(30, 300), borde);
    canvas.drawLine(punto(0, 380), punto(0, 260), borde);

    // Cuello.
    canvas.drawRect(
      Rect.fromCenter(
        center: punto(0, 455),
        width: 40,
        height: 55,
      ),
      piel,
    );

    // Cabeza.
    canvas.drawOval(
      Rect.fromCenter(
        center: punto(
          balanceo * 5,
          515 + (atacando ? -12 : 0),
        ),
        width: 90,
        height: 105,
      ),
      piel,
    );

    // Pelo.
    canvas.drawArc(
      Rect.fromCenter(
        center: punto(balanceo * 5, 535),
        width: 90,
        height: 105,
      ),
      math.pi,
      math.pi,
      false,
      Paint()..color = const Color(0xFF171717),
    );

    // Ojos.
    final ojos = Paint()..color = Colors.black.withOpacity(0.8);

    canvas.drawCircle(punto(-19, 520), 5, ojos);
    canvas.drawCircle(punto(19, 520), 5, ojos);

    // Brazos y guardia.
    final brazo = Paint()
      ..color = piel.color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 42;

    final movimientoBrazo = balanceo * 9;

    if (atacando) {
      canvas.drawLine(
        punto(100, 420),
        punto(-165, 390),
        brazo,
      );

      canvas.drawLine(
        punto(-100, 420),
        punto(-125, 340),
        brazo,
      );

      canvas.drawCircle(
        punto(-175, 390),
        40,
        guante,
      );

      canvas.drawCircle(
        punto(-175, 390),
        40,
        borde,
      );

      canvas.drawCircle(
        punto(-55, 395),
        35,
        guante,
      );

      canvas.drawCircle(
        punto(-55, 395),
        35,
        borde,
      );
    } else {
      canvas.drawLine(
        punto(-100, 420),
        punto(-125, 340 + movimientoBrazo),
        brazo,
      );

      canvas.drawLine(
        punto(-125, 340 + movimientoBrazo),
        punto(-55, 395),
        brazo,
      );

      canvas.drawLine(
        punto(100, 420),
        punto(125, 340 - movimientoBrazo),
        brazo,
      );

      canvas.drawLine(
        punto(125, 340 - movimientoBrazo),
        punto(55, 395),
        brazo,
      );

      canvas.drawCircle(
        punto(-55, 395),
        36,
        guante,
      );

      canvas.drawCircle(
        punto(-55, 395),
        36,
        borde,
      );

      canvas.drawCircle(
        punto(55, 395),
        36,
        guante,
      );

      canvas.drawCircle(
        punto(55, 395),
        36,
        borde,
      );
    }

    // Destello cuando recibe un golpe.
    if (impactando) {
      final efecto = Paint()
        ..color = Colors.amber.withOpacity(0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6;

      canvas.drawCircle(punto(0, 515), 75, efecto);
      canvas.drawCircle(punto(0, 350), 100, efecto);
    }

    canvas.restore();

    // Texto de K.O. fuera del cuerpo.
    if (rivalCaido) {
      final texto = TextPainter(
        text: const TextSpan(
          text: 'K.O.',
          style: TextStyle(
            color: Colors.redAccent,
            fontSize: 42,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Colors.black,
                blurRadius: 8,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      texto.layout();

      texto.paint(
        canvas,
        Offset(
          size.width * 0.72 - texto.width / 2,
          size.height * 0.35,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant RivalPainter oldDelegate) {
    return oldDelegate.atacando != atacando ||
        oldDelegate.impactando != impactando ||
        oldDelegate.rivalCaido != rivalCaido ||
        oldDelegate.animacion != animacion ||
        oldDelegate.progresoKo != progresoKo ||
        oldDelegate.pose != pose ||
        oldDelegate.anchoImagen != anchoImagen ||
        oldDelegate.altoImagen != altoImagen ||
        oldDelegate.espejo != espejo;
  }
}
