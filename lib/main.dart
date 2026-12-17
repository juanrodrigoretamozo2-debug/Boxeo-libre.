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
      title: 'Boxeo Libre 3.2',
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
              'VERSIÓN 3.2 • TU CUERPO ES EL CONTROL',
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
  bool mostrandoAviso = false;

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
  Timer? avisoTimer;

  final math.Random azar = math.Random();

  final List<String> movimientos = [
    'JAB',
    'CROSS',
    'GANCHO',
    'UPPERCUT',
    'GUARDIA',
    'ESQUIVA',
    'AGACHATE',
  ];

  final List<String> reacciones = [
    '¡Buen golpe!',
    '¡Eso estuvo cerca!',
    '¡No me vas a ganar tan fácil!',
    '¡Buena combinación!',
    '¡Seguimos!',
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
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    animacionKo = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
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
        'Boxeo Libre tres punto dos. '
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
      // Se conserva activo el flujo de cámara.
    } finally {
      procesando = false;
    }
  }

  PoseLandmark? punto(Pose p, PoseLandmarkType tipo) {
    return p.landmarks[tipo];
  }

  double distancia(Offset a, Offset b) {
    final dx = a.dx - b.dx;
    final dy = a.dy - b.dy;
    return math.sqrt(dx * dx + dy * dy);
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

    ataqueTimer?.cancel();
    efectoTimer?.cancel();
    bloqueoTimer?.cancel();
    avisoTimer?.cancel();

    golpeBloqueado = false;
    mostrandoAviso = false;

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

      movimiento = 'GUARDIA';
      mensaje = '¡COMBATE EN MARCHA!';
      dialogo = '¡Preparáte!';
    });

    animacionKo.reset();
    hablar('¡Preparáte!');

    ataqueTimer = Timer(
      const Duration(seconds: 2),
      () {
        if (!mounted || !entrenando) return;
        setState(() {
          dialogo = '¡A pelear!';
          mensaje = 'Encontrá tu distancia.';
        });
        elegirMovimiento();
        programarAtaque();
      },
    );
  }

  void elegirMovimiento() {
    final opciones = List<String>.from(movimientos);
    opciones.remove(movimiento);

    movimiento = opciones[azar.nextInt(opciones.length)];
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
        mensaje = '¡BUENA DEFENSA! +5';
        dialogo = '¡Bien hecho!';
      });
    }

    if (!entrenando || rivalCaido) return;

    elegirMovimiento();
  }

  void golpearRival() {
    if (!entrenando || vidaRival <= 0) return;

    setState(() {
      aciertos++;
      puntos += 10;
      vidaRival = math.max(0, vidaRival - 1);
      impactando = true;
      mensaje = '¡IMPACTO! +10';
      dialogo = reacciones[azar.nextInt(reacciones.length)];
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

    if (vidaRival <= 0) {
      finalizarVictoria();
    }
  }

  void programarAtaque() {
    ataqueTimer?.cancel();

    if (!entrenando || victoria || knockout || rivalCaido) return;

    final demora = 3 + azar.nextInt(4);

    ataqueTimer = Timer(
      Duration(seconds: demora),
      () {
        if (!mounted || !entrenando || rivalCaido) return;

        setState(() {
          atacando = true;
          mostrandoAviso = true;
          mensaje = '¡CUIDADO!';
          dialogo = '¡Defendete!';
        });

        avisoTimer?.cancel();
        avisoTimer = Timer(
          const Duration(milliseconds: 1100),
          () {
            if (!mounted) return;
            setState(() {
              mostrandoAviso = false;
            });
          },
        );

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
      mostrandoAviso = false;

      if (defendido) {
        defensas++;
        puntos += 5;
        mensaje = '¡DEFENSA EXITOSA! +5';
        dialogo = '¡Buena guardia!';
      } else {
        golpesRecibidos++;
        impactando = true;
        mensaje = '¡GOLPE RECIBIDO!';
        dialogo = '¡Seguimos!';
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
    avisoTimer?.cancel();

    setState(() {
      entrenando = false;
      rivalCaido = true;
      victoria = false;
      knockout = false;
      atacando = false;
      impactando = false;
      mostrandoAviso = false;
      mensaje = '¡KNOCKOUT AL RIVAL!';
      dialogo = '¡Lo mandaste a la lona!';
    });

    await hablar('¡Knockout! ¡Ganaste el combate!');

    if (!mounted) return;

    await animacionKo.forward(from: 0);

    if (!mounted) return;

    setState(() {
      victoria = true;
      mensaje = '¡VICTORIA!';
      dialogo = '¡Excelente combate!';
    });
  }

  void finalizarKnockout() {
    if (!mounted || !entrenando) return;

    ataqueTimer?.cancel();
    efectoTimer?.cancel();
    bloqueoTimer?.cancel();
    avisoTimer?.cancel();

    setState(() {
      entrenando = false;
      knockout = true;
      victoria = false;
      rivalCaido = false;
      atacando = false;
      mostrandoAviso = false;
      mensaje = 'KNOCKOUT';
      dialogo = 'Esta vez ganó el rival.';
    });

    hablar('Knockout. Entrenamiento finalizado.');
  }

  void reiniciar() {
    ataqueTimer?.cancel();
    efectoTimer?.cancel();
    bloqueoTimer?.cancel();
    avisoTimer?.cancel();

    golpeBloqueado = false;
    mostrandoAviso = false;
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
    avisoTimer?.cancel();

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
          margin: const EdgeInsets.all(7),
          padding: const EdgeInsets.symmetric(
            horizontal: 7,
            vertical: 3,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.68),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  Navigator.pop(context, victoria);
                },
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: Text(
                  widget.historia
                      ? 'HISTORIA • NIVEL ${widget.nivel}'
                      : 'BOXEO LIBRE 3.2',
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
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
          Align(
            alignment: Alignment.topCenter,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${widget.rival.toUpperCase()} • ${widget.objetivo}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.amber,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ),

        const Spacer(),

        if (entrenando || victoria || knockout)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.66),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: atacando
                    ? Colors.redAccent
                    : Colors.white24,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      widget.rival.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.amber,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: vidaRival / vidaMaximaRival,
                          minHeight: 8,
                          backgroundColor: Colors.white24,
                          color: vidaRival <=
                                  vidaMaximaRival * 0.30
                              ? Colors.redAccent
                              : Colors.greenAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '$vidaRival',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      mensaje,
                      style: TextStyle(
                        color: atacando
                            ? Colors.redAccent
                            : Colors.greenAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (entrenando)
                      Text(
                        movimiento,
                        style: const TextStyle(
                          color: Colors.amber,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

        Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.78),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text(
                    'GOLPES: $aciertos',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    'DEFENSAS: $defensas',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    'RECIBIDOS: $golpesRecibidos/$maxGolpes',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (iniciando)
                const CircularProgressIndicator(
                  color: Colors.greenAccent,
                ),

              if (!iniciando &&
                  !entrenando &&
                  !knockout &&
                  !victoria)
                ElevatedButton(
                  onPressed: comenzar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        victoria ? Colors.amber : Colors.green,
                    foregroundColor: Colors.black,
                  ),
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

  Offset transformar(
    PoseLandmark punto,
    Size size,
  ) {
    final escala = math.max(
      size.width / anchoImagen,
      size.height / altoImagen,
    );

    double x = punto.x;

    if (espejo) {
      x = anchoImagen - x;
    }

    final dx = (size.width - anchoImagen * escala) / 2;
    final dy = (size.height - altoImagen * escala) / 2;

    return Offset(
      x * escala + dx,
      punto.y * escala + dy,
    );
  }

  void linea(
    Canvas canvas,
    Offset a,
    Offset b,
    Color color,
    double grosor,
  ) {
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = color
        ..strokeWidth = grosor
        ..strokeCap = StrokeCap.round,
    );
  }

  void dibujarEsqueleto(Canvas canvas, Size size) {
    final actual = pose;

    if (actual == null ||
        anchoImagen <= 0 ||
        altoImagen <= 0) {
      return;
    }

    Offset? puntoSeguro(PoseLandmarkType tipo) {
      final l = actual.landmarks[tipo];

      if (l == null || l.likelihood < 0.30) {
        return null;
      }

      return transformar(l, size);
    }

    final tipos = <List<PoseLandmarkType>>[
      [
        PoseLandmarkType.leftShoulder,
        PoseLandmarkType.rightShoulder,
      ],
      [
        PoseLandmarkType.leftShoulder,
        PoseLandmarkType.leftElbow,
      ],
      [
        PoseLandmarkType.leftElbow,
        PoseLandmarkType.leftWrist,
      ],
      [
        PoseLandmarkType.rightShoulder,
        PoseLandmarkType.rightElbow,
      ],
      [
        PoseLandmarkType.rightElbow,
        PoseLandmarkType.rightWrist,
      ],
      [
        PoseLandmarkType.leftShoulder,
        PoseLandmarkType.leftHip,
      ],
      [
        PoseLandmarkType.rightShoulder,
        PoseLandmarkType.rightHip,
      ],
      [
        PoseLandmarkType.leftHip,
        PoseLandmarkType.rightHip,
      ],
      [
        PoseLandmarkType.leftHip,
        PoseLandmarkType.leftKnee,
      ],
      [
        PoseLandmarkType.leftKnee,
        PoseLandmarkType.leftAnkle,
      ],
      [
        PoseLandmarkType.rightHip,
        PoseLandmarkType.rightKnee,
      ],
      [
        PoseLandmarkType.rightKnee,
        PoseLandmarkType.rightAnkle,
      ],
    ];

    final puntos = <PoseLandmarkType, Offset>{};

    for (final par in tipos) {
      for (final tipo in par) {
        puntos[tipo] ??= puntoSeguro(tipo);
      }
    }

    final centro = puntoSeguro(PoseLandmarkType.nose);
    final cuello = Offset(
      ((puntos[PoseLandmarkType.leftShoulder]?.dx ?? 0) +
              (puntos[PoseLandmarkType.rightShoulder]?.dx ?? 0)) /
          2,
      ((puntos[PoseLandmarkType.leftShoulder]?.dy ?? 0) +
              (puntos[PoseLandmarkType.rightShoulder]?.dy ?? 0)) /
          2,
    );

    final brillo = Paint()
      ..color = Colors.greenAccent.withOpacity(0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    for (final par in tipos) {
      final a = puntos[par[0]];
      final b = puntos[par[1]];

      if (a != null && b != null) {
        canvas.drawLine(a, b, brillo);
      }
    }

    final articulaciones = puntos.values.toList();

    if (centro != null) {
      articulaciones.add(centro);
      canvas.drawLine(
        centro,
        cuello,
        brillo,
      );
    }

    final articulacion = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final borde = Paint()
      ..color = Colors.greenAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (final punto in articulaciones) {
      canvas.drawCircle(punto, 5, articulacion);
      canvas.drawCircle(punto, 7, borde);
    }

    if (centro != null) {
      canvas.drawCircle(
        centro,
        10,
        Paint()
          ..color = Colors.cyanAccent.withOpacity(0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  void dibujarGuante(
    Canvas canvas,
    Offset centro,
    double escala,
    Color color,
  ) {
    final radio = 19 * escala;

    final sombra = Paint()
      ..color = Colors.black.withOpacity(0.40);

    final cuero = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withOpacity(0.95),
          color,
          color.withOpacity(0.65),
        ],
      ).createShader(
        Rect.fromCircle(
          center: centro,
          radius: radio * 1.5,
        ),
      );

    final borde = Paint()
      ..color = Colors.white.withOpacity(0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * escala;

    final muñequera = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(
          centro.dx,
          centro.dy + radio * 0.72,
        ),
        width: radio * 1.35,
        height: radio * 0.78,
      ),
      Radius.circular(5 * escala),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          centro.dx + 2 * escala,
          centro.dy + 3 * escala,
        ),
        width: radio * 2.2,
        height: radio * 2.0,
      ),
      sombra,
    );

    canvas.drawRRect(muñequera, cuero);
    canvas.drawRRect(muñequera, borde);

    canvas.drawCircle(
      Offset(centro.dx, centro.dy - radio * 0.12),
      radio,
      cuero,
    );

    canvas.drawCircle(
      Offset(centro.dx, centro.dy - radio * 0.12),
      radio,
      borde,
    );

    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(
          centro.dx - radio * 0.15,
          centro.dy - radio * 0.40,
        ),
        width: radio * 1.25,
        height: radio * 0.75,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withOpacity(0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * escala,
    );

    canvas.drawLine(
      Offset(
        centro.dx - radio * 0.45,
        centro.dy + radio * 0.75,
      ),
      Offset(
        centro.dx + radio * 0.45,
        centro.dy + radio * 0.75,
      ),
      Paint()
        ..color = Colors.white.withOpacity(0.55)
        ..strokeWidth = 1.5 * escala,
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

    if (izquierda != null && izquierda.likelihood > 0.35) {
      dibujarGuante(
        canvas,
        transformar(izquierda, size),
        0.85,
        const Color(0xFFCF1727),
      );
    }

    if (derecha != null && derecha.likelihood > 0.35) {
      dibujarGuante(
        canvas,
        transformar(derecha, size),
        0.85,
        const Color(0xFFCF1727),
      );
    }
  }

  void dibujarRival(Canvas canvas, Size size) {
    final escala = math.min(
      size.width / 430,
      size.height / 760,
    );

    final x = size.width * 0.76;
    final y = size.height * 0.83;

    final balanceo = math.sin(animacion * math.pi * 2);
    final movimiento = balanceo * 8;

    final caida = rivalCaido
        ? Curves.easeInOutCubic.transform(
            progresoKo.clamp(0.0, 1.0),
          )
        : 0.0;

    canvas.save();
    canvas.translate(x, y);
    canvas.scale(escala, escala);
    canvas.rotate((atacando ? -0.12 : balanceo * 0.025) -
        caida * 1.30);
    canvas.translate(
      movimiento,
      caida * 100,
    );

    final piel = Paint()
      ..color = (impactando
              ? const Color(0xFFFFB34D)
              : const Color(0xFFDB9475))
          .withOpacity(0.66);

    final pielSombra = Paint()
      ..color = const Color(0xFF965744).withOpacity(0.62);

    final contorno = Paint()
      ..color = Colors.white.withOpacity(0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final pantalon = Paint()
      ..color = const Color(0xFF142337).withOpacity(0.88);

    final musculo = Paint()
      ..color = const Color(0xFFB66D59).withOpacity(0.52);

    Offset q(double dx, double dy) {
      return Offset(dx, -dy);
    }

    // Sombra en el suelo.
    canvas.drawOval(
      Rect.fromCenter(
        center: q(0, 3),
        width: 230,
        height: 32,
      ),
      Paint()..color = Colors.black.withOpacity(0.30),
    );

    // Piernas musculosas.
    final pierna = Paint()
      ..color = piel.color
      ..strokeWidth = 43
      ..strokeCap = StrokeCap.round;

    final piernaBorde = Paint()
      ..color = pielSombra.color
      ..strokeWidth = 48
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(q(-43, 155), q(-58, 48), piernaBorde);
    canvas.drawLine(q(-43, 155), q(-58, 48), pierna);
    canvas.drawLine(q(43, 155), q(58, 48), piernaBorde);
    canvas.drawLine(q(43, 155), q(58, 48), pierna);

    // Botas.
    final botas = Paint()
      ..color = const Color(0xFF101820)
      ..strokeWidth = 42
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(q(-58, 48), q(-83, 18), botas);
    canvas.drawLine(q(58, 48), q(83, 18), botas);

    // Shorts.
    final shorts = Path()
      ..moveTo(q(-76, 245).dx, q(-76, 245).dy)
      ..lineTo(q(76, 245).dx, q(76, 245).dy)
      ..lineTo(q(100, 150).dx, q(100, 150).dy)
      ..lineTo(q(15, 145).dx, q(15, 145).dy)
      ..lineTo(q(0, 190).dx, q(0, 190).dy)
      ..lineTo(q(-15, 145).dx, q(-15, 145).dy)
      ..lineTo(q(-100, 150).dx, q(-100, 150).dy)
      ..close();

    canvas.drawPath(shorts, pantalon);
    canvas.drawPath(shorts, contorno);

    // Torso ancho.
    final torso = Path()
      ..moveTo(q(-100, 425).dx, q(-100, 425).dy)
      ..quadraticBezierTo(
        q(-155, 405).dx,
        q(-155, 405).dy,
        q(-130, 300).dx,
        q(-130, 300).dy,
      )
      ..lineTo(q(-75, 235).dx, q(-75, 235).dy)
      ..lineTo(q(75, 235).dx, q(75, 235).dy)
      ..lineTo(q(130, 300).dx, q(130, 300).dy)
      ..quadraticBezierTo(
        q(155, 405).dx,
        q(155, 405).dy,
        q(100, 425).dx,
        q(100, 425).dy,
      )
      ..close();

    canvas.drawPath(torso, pielSombra);
    canvas.drawPath(torso, piel);
    canvas.drawPath(torso, contorno);

    // Pectorales.
    final pecho = Path()
      ..moveTo(q(-85, 395).dx, q(-85, 395).dy)
      ..quadraticBezierTo(
        q(-45, 435).dx,
        q(-45, 435).dy,
        q(0, 395).dx,
        q(0, 395).dy,
      )
      ..quadraticBezierTo(
        q(45, 435).dx,
        q(45, 435).dy,
        q(85, 395).dx,
        q(85, 395).dy,
      );

    canvas.drawPath(
      pecho,
      Paint()
        ..color = Colors.white.withOpacity(0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );

    // Abdomen marcado.
    for (int i = 0; i < 3; i++) {
      final yy = 355.0 - i * 38;

      canvas.drawLine(
        q(-35, yy),
        q(35, yy),
        Paint()
          ..color = pielSombra.color
          ..strokeWidth = 3,
      );

      canvas.drawLine(
        q(0, yy + 15),
        q(0, yy - 15),
        Paint()
          ..color = Colors.white.withOpacity(0.22)
          ..strokeWidth = 2,
      );
    }

    // Cuello.
    canvas.drawRect(
      Rect.fromCenter(
        center: q(0, 455),
        width: 43,
        height: 58,
      ),
      piel,
    );

    // Cabeza.
    canvas.drawOval(
      Rect.fromCenter(
        center: q(balanceo * 4, 515),
        width: 91,
        height: 106,
      ),
      piel,
    );

    canvas.drawArc(
      Rect.fromCenter(
        center: q(balanceo * 4, 535),
        width: 91,
        height: 106,
      ),
      math.pi,
      math.pi,
      false,
      Paint()..color = const Color(0xFF191919),
    );

    final ojos = Paint()..color = Colors.black.withOpacity(0.8);
    canvas.drawCircle(q(-19, 520), 5, ojos);
    canvas.drawCircle(q(19, 520), 5, ojos);

    // Brazos gruesos.
    final brazo = Paint()
      ..color = piel.color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 43;

    if (atacando) {
      canvas.drawLine(
        q(100, 420),
        q(-165, 390),
        brazo,
      );

      canvas.drawLine(
        q(-100, 420),
        q(-125, 340),
        brazo,
      );

      dibujarGuante(
        canvas,
        q(-175, 390),
        1.65,
        const Color(0xFFB30F20),
      );

      dibujarGuante(
        canvas,
        q(-55, 395),
        1.45,
        const Color(0xFFB30F20),
      );
    } else {
      canvas.drawLine(
        q(-100, 420),
        q(-125, 340 + movimiento),
        brazo,
      );

      canvas.drawLine(
        q(-125, 340 + movimiento),
        q(-55, 395),
        brazo,
      );

      canvas.drawLine(
        q(100, 420),
        q(125, 340 - movimiento),
        brazo,
      );

      canvas.drawLine(
        q(125, 340 - movimiento),
        q(55, 395),
        brazo,
      );

      dibujarGuante(
        canvas,
        q(-55, 395),
        1.5,
        const Color(0xFFB30F20),
      );

      dibujarGuante(
        canvas,
        q(55, 395),
        1.5,
        const Color(0xFFB30F20),
      );
    }

    // Brillo de impacto.
    if (impactando) {
      canvas.drawCircle(
        q(0, 515),
        75,
        Paint()
          ..color = Colors.amber.withOpacity(0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
    }

    canvas.restore();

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
          size.width * 0.76 - texto.width / 2,
          size.height * 0.34,
        ),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    dibujarEsqueleto(canvas, size);
    dibujarGuantesUsuario(canvas, size);
    dibujarRival(canvas, size);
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
