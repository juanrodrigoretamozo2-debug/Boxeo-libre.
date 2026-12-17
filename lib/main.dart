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
      title: 'Boxeo Libre 4.0',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF060912),
        colorScheme: const ColorScheme.dark(
          primary: Colors.greenAccent,
          secondary: Colors.amberAccent,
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
  int rivalElegido = 0;

  final List<String> rivales = [
    'SOMBRA',
    'EL TECNICO',
    'EL VELOZ',
    'EL TANQUE',
    'EL CAMPEON',
  ];

  final List<Color> colores = [
    Colors.cyanAccent,
    Colors.amberAccent,
    Colors.redAccent,
    Colors.deepPurpleAccent,
    Colors.greenAccent,
  ];

  @override
  void initState() {
    super.initState();
    cargarProgreso();
  }

  Future<void> cargarProgreso() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      capitulo = (p.getInt('historia_capitulo') ?? 1)
          .clamp(1, 5)
          .toInt();
      victorias = p.getInt('historia_victorias') ?? 0;
    });
  }

  Future<void> iniciarCombate(bool historia, int nivel) async {
    final resultado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CombatePage(
          historia: historia,
          nivel: nivel,
          rival: rivales[nivel - 1],
          color: colores[nivel - 1],
        ),
      ),
    );

    if (resultado == true && historia) {
      final p = await SharedPreferences.getInstance();
      final actual = p.getInt('historia_capitulo') ?? 1;
      final nuevas = (p.getInt('historia_victorias') ?? 0) + 1;
      final siguiente = math.max(actual, math.min(5, nivel + 1));

      await p.setInt('historia_capitulo', siguiente);
      await p.setInt('historia_victorias', nuevas);

      if (!mounted) return;

      setState(() {
        capitulo = siguiente;
        victorias = nuevas;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF060912),
              Color(0xFF142B40),
              Color(0xFF060912),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const SizedBox(height: 15),
              Container(
                height: 190,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.greenAccent.withOpacity(0.6),
                  ),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF102D41),
                      Color(0xFF05070C),
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: 10,
                      bottom: 0,
                      child: Icon(
                        Icons.sports_mma,
                        size: 155,
                        color: Colors.greenAccent.withOpacity(0.15),
                      ),
                    ),
                    const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.sports_mma,
                            size: 62,
                            color: Colors.greenAccent,
                          ),
                          SizedBox(height: 6),
                          Text(
                            'BOXEO LIBRE',
                            style: TextStyle(
                              fontSize: 29,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'COMBATE VIRTUAL 4.0',
                            style: TextStyle(
                              color: Colors.greenAccent,
                              fontSize: 12,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'SELECCION DE COMBATE',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 115,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: rivales.length,
                  itemBuilder: (context, index) {
                    final activo = rivalElegido == index;

                    return GestureDetector(
                      onTap: () {
                        setState(() => rivalElegido = index);
                      },
                      child: Container(
                        width: 105,
                        margin: const EdgeInsets.only(right: 9),
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: activo
                              ? colores[index].withOpacity(0.18)
                              : Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: activo
                                ? colores[index]
                                : Colors.white24,
                            width: activo ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.sports_mma,
                              size: 38,
                              color: colores[index],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              rivales[index],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
              botonMenu(
                'COMBATE LIBRE',
                'Pelea contra un rival virtual',
                Colors.greenAccent,
                () => iniciarCombate(false, rivalElegido + 1),
              ),
              const SizedBox(height: 12),
              botonMenu(
                'MODO HISTORIA',
                'Desbloquea rivales y avanza al campeonato',
                Colors.amberAccent,
                mostrarHistoria,
              ),
              const SizedBox(height: 12),
              botonMenu(
                'ENTRENAMIENTO TECNICO',
                'Practica golpes, guardia y movimientos',
                Colors.cyanAccent,
                () => iniciarCombate(false, 1),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    const Text(
                      'TU CARRERA',
                      style: TextStyle(
                        color: Colors.amberAccent,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'CAPITULO $capitulo / 5',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text('VICTORIAS: $victorias'),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: capitulo / 5,
                      minHeight: 7,
                      color: Colors.greenAccent,
                      backgroundColor: Colors.white12,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'CAMARA • MOVIMIENTO REAL • COMBATE VIRTUAL',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 10,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget botonMenu(
    String titulo,
    String subtitulo,
    Color color,
    VoidCallback accion,
  ) {
    return InkWell(
      onTap: accion,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.65)),
        ),
        child: Row(
          children: [
            Icon(Icons.sports_mma, color: color, size: 35),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitulo,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14),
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
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'CAMINO AL CAMPEONATO',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.amberAccent,
                fontWeight: FontWeight.bold,
                fontSize: 22,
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
                  title: Text('CAPITULO ${i + 1}'),
                  subtitle: Text(rivales[i]),
                  trailing: i + 1 == capitulo
                      ? const Icon(Icons.play_arrow, color: Colors.amber)
                      : null,
                  onTap: i + 1 <= capitulo
                      ? () {
                          Navigator.pop(context);
                          iniciarCombate(true, i + 1);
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
  final Color color;

  const CombatePage({
    super.key,
    required this.historia,
    required this.nivel,
    required this.rival,
    required this.color,
  });

  @override
  State<CombatePage> createState() => _CombatePageState();
}

class _CombatePageState extends State<CombatePage>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  CameraController? camara;
  late PoseDetector detector;
  final FlutterTts voz = FlutterTts();

  late AnimationController animacion;
  late AnimationController animacionKo;

  Pose? poseActual;
  Pose? poseAnterior;

  bool iniciando = true;
  bool entrenando = false;
  bool victoria = false;
  bool knockout = false;
  bool rivalCaido = false;
  bool procesando = false;
  bool atacando = false;
  bool impactando = false;
  bool alertaAtaque = false;
  bool guardiaActiva = false;
  bool camaraError = false;

  int puntos = 0;
  int golpes = 0;
  int defensas = 0;
  int golpesRecibidos = 0;
  int vidaRival = 100;
  int vidaJugador = 100;
  int energia = 100;
  int tiempo = 90;

  String mensaje = 'PREPARANDO CAMARA';
  String dialogo = 'Te estaba esperando.';
  String movimiento = 'GUARDIA';

  int anchoImagen = 1;
  int altoImagen = 1;

  Timer? timerAtaque;
  Timer? timerEfecto;
  Timer? timerBloqueo;
  Timer? timerAviso;
  Timer? timerCombate;
  Timer? timerEnergia;

  final math.Random azar = math.Random();

  int get danoRival => 5 + widget.nivel * 2;

  int get limiteGolpes => 5 + widget.nivel * 2;

  final List<String> comentarios = [
    'Buen golpe.',
    'Eso estuvo cerca.',
    'Seguimos peleando.',
    'Buena combinacion.',
    'No me vas a ganar tan facil.',
    'Te estoy leyendo.',
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    detector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
      ),
    );

    animacion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    animacionKo = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    configurarVoz();
    iniciarCamara();
  }

  Future<void> configurarVoz() async {
    try {
      await voz.setLanguage('es-ES');
      await voz.setSpeechRate(0.45);
      await voz.setPitch(0.90);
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
    if (!mounted || camara != null) return;

    try {
      final lista = await availableCameras();

      if (lista.isEmpty) {
        throw Exception('No hay camara');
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

      await controller.startImageStream(analizarImagen);

      if (!mounted) return;

      setState(() {
        iniciando = false;
        camaraError = false;
        mensaje = 'UBICATE FRENTE A LA CAMARA';
      });

      hablar('Boxeo Libre. Ubicate frente a la camara y prepara tu guardia.');
    } catch (_) {
      if (!mounted) return;

      setState(() {
        iniciando = false;
        camaraError = true;
        mensaje = 'NO SE PUDO INICIAR LA CAMARA';
      });
    }
  }

  Uint8List convertirNV21(CameraImage image) {
    final w = image.width;
    final h = image.height;
    final salida = Uint8List(w * h + (w * h ~/ 2));

    final y = image.planes[0];
    final u = image.planes[1];
    final v = image.planes[2];

    int destino = 0;

    for (int fila = 0; fila < h; fila++) {
      final inicio = fila * y.bytesPerRow;

      for (int x = 0; x < w; x++) {
        salida[destino++] = y.bytes[inicio + x];
      }
    }

    for (int fila = 0; fila < h ~/ 2; fila++) {
      for (int x = 0; x < w ~/ 2; x++) {
        final ui = fila * u.bytesPerRow +
            x * (u.bytesPerPixel ?? 1);
        final vi = fila * v.bytesPerRow +
            x * (v.bytesPerPixel ?? 1);

        salida[destino++] = v.bytes[vi];
        salida[destino++] = u.bytes[ui];
      }
    }

    return salida;
  }

  Future<void> analizarImagen(CameraImage image) async {
    if (procesando || camara == null || !mounted) return;

    procesando = true;

    try {
      final rotacion = InputImageRotationValue.fromRawValue(
            camara!.description.sensorOrientation,
          ) ??
          InputImageRotation.rotation0deg;

      final gira = rotacion == InputImageRotation.rotation90deg ||
          rotacion == InputImageRotation.rotation270deg;

      anchoImagen = gira ? image.height : image.width;
      altoImagen = gira ? image.width : image.height;

      final bytes = convertirNV21(image);

      final input = InputImage.fromBytes(
        bytes: bytes,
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
        poseAnterior = poseActual;
        poseActual = poses.first;

        if (entrenando) {
          detectarGolpes(poses.first);
          detectarGuardia(poses.first);
        }
      }

      if (mounted) setState(() {});
    } catch (_) {
      // Evita interrumpir la camara por un frame defectuoso.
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

  bool poseValida(Pose p) {
    const tipos = [
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.leftWrist,
      PoseLandmarkType.rightWrist,
      PoseLandmarkType.leftElbow,
      PoseLandmarkType.rightElbow,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.rightHip,
    ];

    for (final tipo in tipos) {
      final l = p.landmarks[tipo];

      if (l == null || l.likelihood < 0.35) {
        return false;
      }
    }

    return true;
  }

  void detectarGuardia(Pose p) {
    final nariz = punto(p, PoseLandmarkType.nose);
    final izq = punto(p, PoseLandmarkType.leftWrist);
    final der = punto(p, PoseLandmarkType.rightWrist);
    final hIzq = punto(p, PoseLandmarkType.leftShoulder);
    final hDer = punto(p, PoseLandmarkType.rightShoulder);

    if (nariz == null ||
        izq == null ||
        der == null ||
        hIzq == null ||
        hDer == null) {
      return;
    }

    final escala = distancia(hIzq.position, hDer.position);

    if (escala < 20) return;

    final izquierdaCerca =
        distancia(izq.position, nariz.position) < escala * 1.10;
    final derechaCerca =
        distancia(der.position, nariz.position) < escala * 1.10;

    guardiaActiva = izquierdaCerca && derechaCerca;
  }

  void detectarGolpes(Pose p) {
    final ant = poseAnterior;

    if (ant == null || !poseValida(p) || !poseValida(ant)) return;

    final izq = punto(p, PoseLandmarkType.leftWrist);
    final der = punto(p, PoseLandmarkType.rightWrist);
    final izqAnt = punto(ant, PoseLandmarkType.leftWrist);
    final derAnt = punto(ant, PoseLandmarkType.rightWrist);
    final hIzq = punto(p, PoseLandmarkType.leftShoulder);
    final hDer = punto(p, PoseLandmarkType.rightShoulder);
    final eIzq = punto(p, PoseLandmarkType.leftElbow);
    final eDer = punto(p, PoseLandmarkType.rightElbow);

    if (izq == null ||
        der == null ||
        izqAnt == null ||
        derAnt == null ||
        hIzq == null ||
        hDer == null ||
        eIzq == null ||
        eDer == null) {
      return;
    }

    final escala = distancia(hIzq.position, hDer.position);
    if (escala < 20) return;

    final movIzq = distancia(izq.position, izqAnt.position);
    final movDer = distancia(der.position, derAnt.position);

    final extensionIzq =
        distancia(izq.position, hIzq.position) >
            distancia(eIzq.position, hIzq.position) + escala * 0.18;

    final extensionDer =
        distancia(der.position, hDer.position) >
            distancia(eDer.position, hDer.position) + escala * 0.18;

    final jab = movIzq > escala * 0.30 && extensionIzq;
    final cross = movDer > escala * 0.30 && extensionDer;

    final gancho = (movIzq > escala * 0.28 &&
            (izq.y - izqAnt.y).abs() < escala * 0.30) ||
        (movDer > escala * 0.28 &&
            (der.y - derAnt.y).abs() < escala * 0.30);

    final uppercut = (movIzq > escala * 0.28 &&
            izq.y < izqAnt.y - escala * 0.12) ||
        (movDer > escala * 0.28 &&
            der.y < derAnt.y - escala * 0.12);

    if (jab) {
      registrarGolpe('JAB');
    } else if (cross) {
      registrarGolpe('CROSS');
    } else if (uppercut) {
      registrarGolpe('UPPERCUT');
    } else if (gancho) {
      registrarGolpe('GANCHO');
    }
  }

  void registrarGolpe(String tipo) {
    if (!entrenando ||
        victoria ||
        knockout ||
        rivalCaido ||
        timerBloqueo?.isActive == true) {
      return;
    }

    timerBloqueo?.cancel();

    timerBloqueo = Timer(
      const Duration(milliseconds: 500),
      () {},
    );

    final costo = tipo == 'JAB' ? 4 : 7;

    if (energia < costo) {
      setState(() {
        mensaje = 'RECUPERA ENERGIA';
      });
      return;
    }

    setState(() {
      energia = math.max(0, energia - costo);
      golpes++;
      puntos += tipo == 'JAB' ? 10 : 15;
      vidaRival = math.max(0, vidaRival - (tipo == 'JAB' ? 7 : 11));
      impactando = true;
      mensaje = '¡$tipo! IMPACTO';
      dialogo = comentarios[azar.nextInt(comentarios.length)];
    });

    timerEfecto?.cancel();

    timerEfecto = Timer(
      const Duration(milliseconds: 350),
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

  void comenzar() {
    if (entrenando || iniciando) return;

    cancelarTimers();

    setState(() {
      entrenando = true;
      victoria = false;
      knockout = false;
      rivalCaido = false;
      atacando = false;
      impactando = false;
      alertaAtaque = false;

      puntos = 0;
      golpes = 0;
      defensas = 0;
      golpesRecibidos = 0;
      vidaRival = 100;
      vidaJugador = 100;
      energia = 100;
      tiempo = 90;

      movimiento = 'GUARDIA';
      mensaje = '¡COMBATE EN MARCHA!';
      dialogo = '¡Preparado!';
    });

    animacionKo.reset();

    hablar('¡Preparado! ¡Comienza el combate!');

    timerCombate = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted || !entrenando) {
          timer.cancel();
          return;
        }

        setState(() {
          tiempo--;

          if (energia < 100) {
            energia = math.min(100, energia + 1);
          }
        });

        if (tiempo <= 0) {
          finalizarTiempo();
        }
      },
    );

    programarAtaque();
  }

  void programarAtaque() {
    timerAtaque?.cancel();

    if (!entrenando || victoria || knockout || rivalCaido) return;

    final espera = 3 + azar.nextInt(4);

    timerAtaque = Timer(
      Duration(seconds: espera),
      () {
        if (!mounted || !entrenando) return;

        setState(() {
          atacando = true;
          alertaAtaque = true;
          mensaje = '¡CUIDADO!';
          dialogo = '¡Defendete!';
        });

        timerAviso?.cancel();

        timerAviso = Timer(
          const Duration(milliseconds: 900),
          () {
            if (mounted) {
              setState(() => alertaAtaque = false);
            }
          },
        );

        timerEfecto?.cancel();

        timerEfecto = Timer(
          const Duration(milliseconds: 1300),
          resolverAtaque,
        );
      },
    );
  }

  void resolverAtaque() {
    if (!mounted || !entrenando) return;

    final defendido = guardiaActiva;

    setState(() {
      atacando = false;
      alertaAtaque = false;

      if (defendido) {
        defensas++;
        puntos += 5;
        energia = math.max(0, energia - 3);
        mensaje = '¡DEFENSA!';
        dialogo = 'Buena guardia.';
      } else {
        golpesRecibidos++;
        vidaJugador = math.max(0, vidaJugador - danoRival);
        energia = math.max(0, energia - 10);
        impactando = true;
        mensaje = '¡GOLPE RECIBIDO!';
        dialogo = '¡Cuidado con la guardia!';
      }
    });

    if (!defendido) {
      timerEfecto?.cancel();

      timerEfecto = Timer(
        const Duration(milliseconds: 450),
        () {
          if (mounted) {
            setState(() => impactando = false);
          }
        },
      );
    }

    if (vidaJugador <= 0 || golpesRecibidos >= limiteGolpes) {
      finalizarKnockout();
    } else {
      programarAtaque();
    }
  }

  void finalizarTiempo() {
    if (!entrenando) return;

    if (vidaRival < vidaJugador) {
      finalizarVictoria();
    } else {
      finalizarKnockout();
    }
  }

  Future<void> finalizarVictoria() async {
    if (!mounted || !entrenando || rivalCaido) return;

    cancelarTimers();

    setState(() {
      entrenando = false;
      rivalCaido = true;
      atacando = false;
      impactando = false;
      alertaAtaque = false;
      mensaje = '¡KNOCKOUT!';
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

    cancelarTimers();

    setState(() {
      entrenando = false;
      knockout = true;
      victoria = false;
      rivalCaido = false;
      atacando = false;
      alertaAtaque = false;
      mensaje = 'KNOCKOUT';
      dialogo = 'Esta vez gano el rival.';
    });

    hablar('Knockout. Combate terminado.');
  }

  void cancelarTimers() {
    timerAtaque?.cancel();
    timerEfecto?.cancel();
    timerBloqueo?.cancel();
    timerAviso?.cancel();
    timerCombate?.cancel();
    timerEnergia?.cancel();
  }

  void reiniciar() {
    cancelarTimers();
    animacionKo.reset();

    setState(() {
      entrenando = false;
      victoria = false;
      knockout = false;
      rivalCaido = false;
      atacando = false;
      impactando = false;
      alertaAtaque = false;

      puntos = 0;
      golpes = 0;
      defensas = 0;
      golpesRecibidos = 0;
      vidaRival = 100;
      vidaJugador = 100;
      energia = 100;
      tiempo = 90;

      mensaje = 'PREPARADO PARA PELEAR';
      dialogo = 'Te estaba esperando.';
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

      cancelarTimers();
    } else if (state == AppLifecycleState.resumed) {
      iniciarCamara();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    cancelarTimers();

    animacion.dispose();
    animacionKo.dispose();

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
              Container(
                color: const Color(0xFF050812),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.camera_alt,
                        size: 65,
                        color: Colors.greenAccent,
                      ),
                      const SizedBox(height: 15),
                      Text(
                        mensaje,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      if (camaraError)
                        ElevatedButton(
                          onPressed: iniciarCamara,
                          child: const Text('REINTENTAR CAMARA'),
                        ),
                    ],
                  ),
                ),
              ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  animacion,
                  animacionKo,
                ]),
                builder: (context, child) {
                  return CustomPaint(
                    painter: CombatePainter(
                      pose: poseActual,
                      anchoImagen: anchoImagen.toDouble(),
                      altoImagen: altoImagen.toDouble(),
                      espejo: camara?.description.lensDirection ==
                          CameraLensDirection.front,
                      animacion: animacion.value,
                      atacando: atacando,
                      impactando: impactando,
                      rivalCaido: rivalCaido,
                      progresoKo: animacionKo.value,
                      colorRival: widget.color,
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

  Widget barraVida(
    String nombre,
    int vida,
    Color color,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            nombre,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: vida / 100,
              minHeight: 9,
              color: vida < 30 ? Colors.redAccent : color,
              backgroundColor: Colors.white24,
            ),
          ),
        ],
      ),
    );
  }

  Widget interfaz() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(7),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.78),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: Colors.greenAccent.withOpacity(0.4)),
          ),
          child: Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  cancelarTimers();
                  Navigator.pop(context, victoria);
                },
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: Text(
                  widget.historia
                      ? 'HISTORIA • NIVEL ${widget.nivel}'
                      : 'BOXEO LIBRE 4.0',
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '$tiempo SEG',
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.70),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              barraVida('TU VIDA', vidaJugador, Colors.cyanAccent),
              const SizedBox(width: 12),
              barraVida(widget.rival, vidaRival, widget.color),
            ],
          ),
        ),
        const Spacer(),
        if (alertaAtaque)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.85),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(color: Colors.redAccent, blurRadius: 18),
              ],
            ),
            child: const Text(
              '¡CUIDADO! ¡DEFENDE!',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 22,
              ),
            ),
          ),
        const Spacer(),
        Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.82),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: atacando ? Colors.redAccent : Colors.white24,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                mensaje,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: atacando ? Colors.redAccent : Colors.greenAccent,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                dialogo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text('GOLPES $golpes'),
                  Text('DEFENSAS $defensas'),
                  Text('PUNTOS $puntos'),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: energia / 100,
                  minHeight: 6,
                  color: Colors.amberAccent,
                  backgroundColor: Colors.white12,
                ),
              ),
              const SizedBox(height: 8),
              if (iniciando)
                const CircularProgressIndicator(
                  color: Colors.greenAccent,
                ),
              if (!iniciando && !entrenando && !victoria && !knockout)
                ElevatedButton(
                  onPressed: comenzar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.greenAccent,
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('COMENZAR COMBATE'),
                ),
              if (victoria || knockout)
                ElevatedButton(
                  onPressed: () {
                    if (victoria) {
                      Navigator.pop(context, true);
                    } else {
                      reiniciar();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: victoria
                        ? Colors.amberAccent
                        : Colors.greenAccent,
                    foregroundColor: Colors.black,
                  ),
                  child: Text(
                    victoria ? 'CONTINUAR' : 'VOLVER A PELEAR',
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class CombatePainter extends CustomPainter {
  final Pose? pose;
  final double anchoImagen;
  final double altoImagen;
  final bool espejo;
  final double animacion;
  final bool atacando;
  final bool impactando;
  final bool rivalCaido;
  final double progresoKo;
  final Color colorRival;

  CombatePainter({
    required this.pose,
    required this.anchoImagen,
    required this.altoImagen,
    required this.espejo,
    required this.animacion,
    required this.atacando,
    required this.impactando,
    required this.rivalCaido,
    required this.progresoKo,
    required this.colorRival,
  });

  Offset transformar(PoseLandmark l, Size size) {
    final escala = math.max(
      size.width / anchoImagen,
      size.height / altoImagen,
    );

    double x = l.x;

    if (espejo) {
      x = anchoImagen - x;
    }

    final dx = (size.width - anchoImagen * escala) / 2;
    final dy = (size.height - altoImagen * escala) / 2;

    return Offset(
      x * escala + dx,
      l.y * escala + dy,
    );
  }

  void dibujarEsqueleto(Canvas canvas, Size size) {
    final actual = pose;

    if (actual == null || anchoImagen <= 0 || altoImagen <= 0) {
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

    final puntos = <PoseLandmarkType, Offset>{};

    for (final par in tipos) {
      for (final tipo in par) {
        final encontrado = puntoSeguro(tipo);

        if (encontrado != null) {
          puntos.putIfAbsent(tipo, () => encontrado);
        }
      }
    }

    final brillo = Paint()
      ..color = Colors.greenAccent.withOpacity(0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    for (final par in tipos) {
      final a = puntos[par[0]];
      final b = puntos[par[1]];

      if (a != null && b != null) {
        canvas.drawLine(a, b, brillo);
      }
    }

    final centro = puntoSeguro(PoseLandmarkType.nose);

    if (centro != null) {
      canvas.drawCircle(
        centro,
        9,
        Paint()
          ..color = Colors.cyanAccent.withOpacity(0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      canvas.drawCircle(
        centro,
        4,
        Paint()..color = Colors.white,
      );
    }

    for (final p in puntos.values) {
      canvas.drawCircle(p, 4, Paint()..color = Colors.white);
      canvas.drawCircle(
        p,
        6,
        Paint()
          ..color = Colors.greenAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  void dibujarGuante(
    Canvas canvas,
    Offset centro,
    double escala,
    Color color,
  ) {
    final r = 18 * escala;

    final cuero = Paint()
      ..shader = LinearGradient(
        colors: [
          color.withOpacity(0.98),
          color,
          color.withOpacity(0.60),
        ],
      ).createShader(
        Rect.fromCircle(center: centro, radius: r * 1.4),
      );

    final borde = Paint()
      ..color = Colors.white.withOpacity(0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * escala;

    final muniequera = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(centro.dx, centro.dy + r * 0.72),
        width: r * 1.25,
        height: r * 0.75,
      ),
      Radius.circular(5 * escala),
    );

    canvas.drawRRect(muniequera, cuero);
    canvas.drawRRect(muniequera, borde);

    canvas.drawCircle(
      Offset(centro.dx, centro.dy - r * 0.10),
      r,
      cuero,
    );

    canvas.drawCircle(
      Offset(centro.dx, centro.dy - r * 0.10),
      r,
      borde,
    );

    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(centro.dx - r * 0.15, centro.dy - r * 0.40),
        width: r * 1.25,
        height: r * 0.75,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withOpacity(0.40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * escala,
    );
  }

  void dibujarGuantesUsuario(Canvas canvas, Size size) {
    final actual = pose;

    if (actual == null || anchoImagen <= 0 || altoImagen <= 0) {
      return;
    }

    final izq = actual.landmarks[PoseLandmarkType.leftWrist];
    final der = actual.landmarks[PoseLandmarkType.rightWrist];

    if (izq != null && izq.likelihood > 0.35) {
      dibujarGuante(
        canvas,
        transformar(izq, size),
        0.85,
        const Color(0xFFCF1727),
      );
    }

    if (der != null && der.likelihood > 0.35) {
      dibujarGuante(
        canvas,
        transformar(der, size),
        0.85,
        const Color(0xFFCF1727),
      );
    }
  }

  void dibujarRival(Canvas canvas, Size size) {
    final escala = math.min(size.width / 430, size.height / 760);

    final x = size.width * 0.76;
    final y = size.height * 0.83;

    final balanceo = math.sin(animacion * math.pi * 2);
    final movimiento = balanceo * 7;

    final caida = rivalCaido
        ? Curves.easeInOutCubic.transform(progresoKo.clamp(0.0, 1.0))
        : 0.0;

    canvas.save();
    canvas.translate(x, y);
    canvas.scale(escala, escala);
    canvas.rotate((atacando ? -0.12 : balanceo * 0.025) - caida * 1.2);
    canvas.translate(movimiento, caida * 100);

    final piel = Paint()
      ..color = (impactando
              ? const Color(0xFFFFB34D)
              : const Color(0xFFDB9475))
          .withOpacity(0.65);

    final sombra = Paint()
      ..color = const Color(0xFF965744).withOpacity(0.55);

    final borde = Paint()
      ..color = colorRival.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final shorts = Paint()
      ..color = const Color(0xFF142337).withOpacity(0.88);

    Offset q(double dx, double dy) => Offset(dx, -dy);

    canvas.drawOval(
      Rect.fromCenter(
        center: q(0, 3),
        width: 230,
        height: 32,
      ),
      Paint()..color = Colors.black.withOpacity(0.30),
    );

    final pierna = Paint()
      ..color = piel.color
      ..strokeWidth = 43
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(q(-43, 155), q(-58, 48), sombra);
    canvas.drawLine(q(-43, 155), q(-58, 48), pierna);
    canvas.drawLine(q(43, 155), q(58, 48), sombra);
    canvas.drawLine(q(43, 155), q(58, 48), pierna);

    final botas = Paint()
      ..color = const Color(0xFF101820)
      ..strokeWidth = 42
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(q(-58, 48), q(-83, 18), botas);
    canvas.drawLine(q(58, 48), q(83, 18), botas);

    final pathShorts = Path()
      ..moveTo(q(-76, 245).dx, q(-76, 245).dy)
      ..lineTo(q(76, 245).dx, q(76, 245).dy)
      ..lineTo(q(100, 150).dx, q(100, 150).dy)
      ..lineTo(q(15, 145).dx, q(15, 145).dy)
      ..lineTo(q(0, 190).dx, q(0, 190).dy)
      ..lineTo(q(-15, 145).dx, q(-15, 145).dy)
      ..lineTo(q(-100, 150).dx, q(-100, 150).dy)
      ..close();

    canvas.drawPath(pathShorts, shorts);
    canvas.drawPath(pathShorts, borde);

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

    canvas.drawPath(torso, sombra);
    canvas.drawPath(torso, piel);
    canvas.drawPath(torso, borde);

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

    for (int i = 0; i < 3; i++) {
      final yy = 355.0 - i * 38;

      canvas.drawLine(
        q(-35, yy),
        q(35, yy),
        Paint()
          ..color = sombra.color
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

    canvas.drawRect(
      Rect.fromCenter(
        center: q(0, 455),
        width: 43,
        height: 58,
      ),
      piel,
    );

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

    final brazo = Paint()
      ..color = piel.color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 43;

    if (atacando) {
      canvas.drawLine(q(100, 420), q(-165, 390), brazo);
      canvas.drawLine(q(-100, 420), q(-125, 340), brazo);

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
      canvas.drawLine(q(-100, 420), q(-125, 340 + movimiento), brazo);
      canvas.drawLine(q(-125, 340 + movimiento), q(-55, 395), brazo);
      canvas.drawLine(q(100, 420), q(125, 340 - movimiento), brazo);
      canvas.drawLine(q(125, 340 - movimiento), q(55, 395), brazo);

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
  bool shouldRepaint(covariant CombatePainter oldDelegate) {
    return oldDelegate.pose != pose ||
        oldDelegate.animacion != animacion ||
        oldDelegate.atacando != atacando ||
        oldDelegate.impactando != impactando ||
        oldDelegate.rivalCaido != rivalCaido ||
        oldDelegate.progresoKo != progresoKo ||
        oldDelegate.anchoImagen != anchoImagen ||
        oldDelegate.altoImagen != altoImagen ||
        oldDelegate.espejo != espejo ||
        oldDelegate.colorRival != colorRival;
  }
}
