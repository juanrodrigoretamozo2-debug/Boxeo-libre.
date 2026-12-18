import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoxeoLibreApp());
}

const Color oro = Color(0xFFFFC107);
const Color fondo = Color(0xFF090D15);
const Color rojo = Color(0xFFE53935);

class BoxeoLibreApp extends StatelessWidget {
  const BoxeoLibreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Boxeo Libre 4.2',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: fondo,
        colorScheme: const ColorScheme.dark(
          primary: oro,
          secondary: rojo,
        ),
      ),
      home: const MenuPrincipal(),
    );
  }
}

class Rival {
  final String nombre;
  final String apodo;
  final int vida;
  final int fuerza;
  final Color color;
  final String estilo;

  const Rival(
    this.nombre,
    this.apodo,
    this.vida,
    this.fuerza,
    this.color,
    this.estilo,
  );
}

const List<Rival> rivales = [
  Rival('Bruno', 'EL NOVATO', 100, 5, Colors.blue, 'Equilibrado'),
  Rival('Marcos', 'MANOS RÁPIDAS', 110, 6, Colors.green, 'Velocista'),
  Rival('Dante', 'EL TANQUE', 125, 7, Colors.red, 'Potente'),
  Rival('Leo', 'EL TÉCNICO', 130, 7, Colors.purple, 'Defensivo'),
  Rival('Nico', 'EL FANTASMA', 140, 8, Colors.teal, 'Velocista'),
  Rival('Iván', 'EL MARTILLO', 150, 8, Colors.orange, 'Potente'),
  Rival('Axel', 'EL CAMPEÓN', 160, 9, Colors.cyan, 'Equilibrado'),
  Rival('Rocco', 'EL GUARDIÁN', 170, 9, Colors.indigo, 'Defensivo'),
  Rival('Thiago', 'LA TORMENTA', 180, 10, Colors.pink, 'Velocista'),
  Rival('Fabián', 'EL DEPREDADOR', 190, 10, Colors.amber, 'Potente'),
  Rival('Máximo', 'EL INVENCIBLE', 200, 11, Colors.deepOrange, 'Equilibrado'),
  Rival('César', 'EL TITÁN', 210, 11, Colors.lime, 'Potente'),
  Rival('Adrián', 'EL ESTRATEGA', 220, 12, Colors.deepPurple, 'Defensivo'),
  Rival('Gael', 'EL REY DEL RING', 230, 12, Colors.lightBlue, 'Velocista'),
  Rival('VÍCTOR', 'CAMPEÓN MUNDIAL', 250, 13, oro, 'Equilibrado'),
];

class MenuPrincipal extends StatefulWidget {
  const MenuPrincipal({super.key});

  @override
  State<MenuPrincipal> createState() => _MenuPrincipalState();
}

class _MenuPrincipalState extends State<MenuPrincipal> {
  int nivel = 0;
  int victorias = 0;
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargar();
  }

  Future<void> cargar() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      nivel = p.getInt('nivel42') ?? 0;
      victorias = p.getInt('victorias42') ?? 0;
      if (nivel >= rivales.length) nivel = rivales.length - 1;
      cargando = false;
    });
  }

  Future<void> guardar() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('nivel42', nivel);
    await p.setInt('victorias42', victorias);
  }

  void iniciar() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HistoriaPage(
          nivelInicial: nivel,
          victoriasIniciales: victorias,
        ),
      ),
    ).then((_) => cargar());
  }

  @override
  Widget build(BuildContext context) {
    if (cargando) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF182337), fondo, Colors.black],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  const Icon(Icons.sports_mma, size: 100, color: oro),
                  const SizedBox(height: 12),
                  const Text(
                    'BOXEO LIBRE',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                      color: oro,
                    ),
                  ),
                  const Text(
                    'VERSIÓN 4.2',
                    style: TextStyle(
                      color: Colors.white70,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 35),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.06),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: oro.withOpacity(.4)),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'CAMINO AL CAMPEONATO',
                          style: TextStyle(
                            color: oro,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          'Rival ${nivel + 1} de ${rivales.length}',
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          rivales[nivel].apodo,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 15),
                        LinearProgressIndicator(
                          value: (nivel + 1) / rivales.length,
                          color: oro,
                          backgroundColor: Colors.white12,
                        ),
                        const SizedBox(height: 12),
                        Text('Victorias: $victorias'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 62,
                    child: ElevatedButton.icon(
                      onPressed: iniciar,
                      icon: const Icon(Icons.play_arrow, size: 30),
                      label: const Text(
                        'ENTRAR AL RING',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: oro,
                        foregroundColor: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    '15 rivales • Modo historia • Combate con cámara',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HistoriaPage extends StatefulWidget {
  final int nivelInicial;
  final int victoriasIniciales;

  const HistoriaPage({
    super.key,
    required this.nivelInicial,
    required this.victoriasIniciales,
  });

  @override
  State<HistoriaPage> createState() => _HistoriaPageState();
}

class _HistoriaPageState extends State<HistoriaPage> {
  late int nivel;
  late int victorias;

  @override
  void initState() {
    super.initState();
    nivel = widget.nivelInicial;
    victorias = widget.victoriasIniciales;
  }

  void victoria() async {
    victorias++;
    if (nivel < rivales.length - 1) {
      nivel++;
    }

    final p = await SharedPreferences.getInstance();
    await p.setInt('nivel42', nivel);
    await p.setInt('victorias42', victorias);

    if (!mounted) return;

    if (nivel == rivales.length - 1 && victorias >= rivales.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡CAMPEÓN DEL MUNDO!'),
          backgroundColor: oro,
        ),
      );
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final rival = rivales[nivel];

    return Scaffold(
      appBar: AppBar(
        title: const Text('MODO HISTORIA'),
        backgroundColor: Colors.black,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            color: const Color(0xFF172235),
            child: Column(
              children: [
                Text(
                  'NIVEL ${nivel + 1}',
                  style: const TextStyle(
                    color: oro,
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
                Text(
                  rival.apodo,
                  style: const TextStyle(fontSize: 20),
                ),
                Text('Victorias: $victorias'),
              ],
            ),
          ),
          Expanded(
            child: CombatePage(
              rival: rival,
              onVictoria: victoria,
            ),
          ),
        ],
      ),
    );
  }
}

class CombatePage extends StatefulWidget {
  final Rival rival;
  final VoidCallback onVictoria;

  const CombatePage({
    super.key,
    required this.rival,
    required this.onVictoria,
  });

  @override
  State<CombatePage> createState() => _CombatePageState();
}

class _CombatePageState extends State<CombatePage> {
  CameraController? camara;
  PoseDetector? detector;

  bool camaraLista = false;
  bool procesando = false;
  bool guardia = false;
  bool victoria = false;
  bool derrota = false;
  bool pausa = false;

  int vidaJugador = 100;
  late int vidaRival;
  int puntos = 0;
  int golpes = 0;
  int segundos = 0;

  String mensaje = '¡PREPARATE PARA COMBATIR!';
  Timer? reloj;
  Timer? ataques;
  FlutterTts voz = FlutterTts();

  List<Offset> puntosCuerpo = [];
  Size tamanoImagen = Size.zero;

  @override
  void initState() {
    super.initState();
    vidaRival = widget.rival.vida;
    iniciarCamara();
    iniciarReloj();
    configurarVoz();
  }

  Future<void> configurarVoz() async {
    await voz.setLanguage('es-AR');
    await voz.setSpeechRate(0.48);
  }

  Future<void> iniciarCamara() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) {
        setState(() => mensaje = 'No se encontró cámara');
        return;
      }

      CameraDescription seleccionada = cams.first;
      for (final c in cams) {
        if (c.lensDirection == CameraLensDirection.front) {
          seleccionada = c;
          break;
        }
      }

      camara = CameraController(
        seleccionada,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );

      await camara!.initialize();

      detector = PoseDetector(
        options: PoseDetectorOptions(
          mode: PoseDetectionMode.stream,
        ),
      );

      await camara!.startImageStream(procesarImagen);

      if (mounted) {
        setState(() => camaraLista = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          mensaje = 'Error de cámara. Revisá los permisos.';
        });
      }
    }
  }

  Future<void> procesarImagen(CameraImage imagen) async {
    if (procesando || detector == null || victoria || derrota || pausa) {
      return;
    }

    procesando = true;

    try {
      final bytes = BytesBuilder();
      for (final plane in imagen.planes) {
        bytes.add(plane.bytes);
      }

      final input = InputImage.fromBytes(
        bytes: bytes.toBytes(),
        metadata: InputImageMetadata(
          size: Size(
            imagen.width.toDouble(),
            imagen.height.toDouble(),
          ),
          rotation: InputImageRotation.rotation0deg,
          format: InputImageFormat.nv21,
          bytesPerRow: imagen.planes.first.bytesPerRow,
        ),
      );

      final poses = await detector!.processImage(input);

      if (poses.isNotEmpty && mounted) {
        final pose = poses.first;
        final lista = <Offset>[];

        for (final landmark in pose.landmarks.values) {
          lista.add(Offset(landmark.x, landmark.y));
        }

        setState(() {
          puntosCuerpo = lista;
          tamanoImagen = Size(
            imagen.width.toDouble(),
            imagen.height.toDouble(),
          );
        });
      }
    } catch (_) {
      // Si una imagen no puede procesarse, se espera la siguiente.
    } finally {
      procesando = false;
    }
  }

  void iniciarReloj() {
    reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!pausa && !victoria && !derrota && mounted) {
        setState(() => segundos++);
      }
    });

    ataques = Timer.periodic(const Duration(seconds: 3), (_) {
      if (pausa || victoria || derrota || !mounted) return;

      if (guardia) {
        setState(() {
          puntos += 2;
          mensaje = '¡BUENA DEFENSA!';
        });
      } else {
        setState(() {
          vidaJugador = math.max(0, vidaJugador - widget.rival.fuerza);
          mensaje = '¡EL RIVAL ATACA!';
        });
      }

      if (vidaJugador <= 0) {
        finalizarDerrota();
      }
    });
  }

  void golpear() {
    if (victoria || derrota || pausa) return;

    golpes++;

    final danio = 8 + math.Random().nextInt(7);
    setState(() {
      vidaRival = math.max(0, vidaRival - danio);
      puntos += danio;
      mensaje = golpes % 2 == 0 ? '¡COMBINACIÓN!' : '¡GOLPE CERTERO!';
    });

    if (vidaRival <= 0) {
      finalizarVictoria();
    }
  }

  void finalizarVictoria() {
    if (victoria) return;

    victoria = true;
    reloj?.cancel();
    ataques?.cancel();

    setState(() {
      mensaje = '¡GANASTE EL COMBATE!';
    });

    voz.speak('Victoria. Ganaste el combate.');
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) widget.onVictoria();
    });
  }

  void finalizarDerrota() {
    if (derrota) return;

    derrota = true;
    reloj?.cancel();
    ataques?.cancel();

    setState(() {
      mensaje = '¡KO! VOLVÉ A INTENTARLO';
    });

    voz.speak('Knockout. Intenta nuevamente.');
  }

  void reiniciar() {
    setState(() {
      vidaJugador = 100;
      vidaRival = widget.rival.vida;
      puntos = 0;
      golpes = 0;
      segundos = 0;
      victoria = false;
      derrota = false;
      pausa = false;
      guardia = false;
      mensaje = '¡COMBATE REINICIADO!';
    });
    iniciarReloj();
  }

  @override
  void dispose() {
    reloj?.cancel();
    ataques?.cancel();
    voz.stop();
    detector?.close();
    camara?.dispose();
    super.dispose();
  }

  Widget barraVida(String titulo, int vida, int maximo, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$titulo  $vida',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: (vida / maximo).clamp(0.0, 1.0),
            minHeight: 12,
            color: color,
            backgroundColor: Colors.white12,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: camaraLista
              ? CameraPreview(camara!)
              : Container(
                  color: Colors.black,
                  child: const Center(
                    child: CircularProgressIndicator(color: oro),
                  ),
                ),
        ),

        if (puntosCuerpo.isNotEmpty)
          Positioned.fill(
            child: CustomPaint(
              painter: EsqueletoPainter(
                puntos: puntosCuerpo,
                tamanoImagen: tamanoImagen,
              ),
            ),
          ),

        Positioned.fill(
          child: CustomPaint(
            painter: RivalPainter(
              color: widget.rival.color,
              vida: vidaRival / widget.rival.vida,
              ataque: golpes % 2 == 0,
            ),
          ),
        ),

        Positioned(
          top: 10,
          left: 10,
          right: 10,
          child: Column(
            children: [
              barraVida(
                'TU ENERGÍA',
                vidaJugador,
                100,
                Colors.greenAccent,
              ),
              const SizedBox(height: 10),
              barraVida(
                widget.rival.apodo,
                vidaRival,
                widget.rival.vida,
                rojo,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(.65),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text('⏱ $segundos s'),
                    Text('⭐ $puntos'),
                    Text('🥊 $golpes'),
                  ],
                ),
              ),
            ],
          ),
        ),

        Positioned(
          left: 10,
          right: 10,
          bottom: 150,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(.75),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: oro),
              ),
              child: Text(
                mensaje,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: oro,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),

        Positioned(
          left: 0,
          right: 0,
          bottom: 10,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  boton(
                    'GUARDIA',
                    Icons.shield,
                    Colors.blue,
                    () => setState(() {
                      guardia = !guardia;
                      mensaje = guardia
                          ? '¡GUARDIA ACTIVA!'
                          : '¡GUARDIA BAJA!';
                    }),
                  ),
                  boton(
                    'JAB',
                    Icons.flash_on,
                    oro,
                    golpear,
                  ),
                  boton(
                    'CROSS',
                    Icons.sports_mma,
                    rojo,
                    golpear,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  boton(
                    'PAUSA',
                    Icons.pause,
                    Colors.white70,
                    () => setState(() => pausa = !pausa),
                  ),
                  boton(
                    'REINICIAR',
                    Icons.refresh,
                    Colors.greenAccent,
                    reiniciar,
                  ),
                ],
              ),
            ],
          ),
        ),

        if (victoria || derrota)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(.8),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      victoria ? '¡VICTORIA!' : '¡DERROTA!',
                      style: const TextStyle(
                        color: oro,
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: reiniciar,
                      child: const Text('VOLVER A COMBATIR'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget boton(
    String texto,
    IconData icono,
    Color color,
    VoidCallback accion,
  ) {
    return ElevatedButton(
      onPressed: accion,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 12,
        ),
      ),
      child: Column(
        children: [
          Icon(icono, size: 25),
          Text(
            texto,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class EsqueletoPainter extends CustomPainter {
  final List<Offset> puntos;
  final Size tamanoImagen;

  EsqueletoPainter({
    required this.puntos,
    required this.tamanoImagen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (puntos.isEmpty || tamanoImagen.isEmpty) return;

    final escalaX = size.width / tamanoImagen.width;
    final escalaY = size.height / tamanoImagen.height;

    Offset transformar(Offset p) {
      return Offset(
        size.width - p.dx * escalaX,
        p.dy * escalaY,
      );
    }

    final paint = Paint()
      ..color = Colors.cyanAccent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    for (final p in puntos) {
      canvas.drawCircle(
        transformar(p),
        5,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant EsqueletoPainter oldDelegate) {
    return oldDelegate.puntos != puntos;
  }
}

class RivalPainter extends CustomPainter {
  final Color color;
  final double vida;
  final bool ataque;

  RivalPainter({
    required this.color,
    required this.vida,
    required this.ataque,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * .76;
    final y = size.height * .49;
    final escala = math.min(size.width, size.height) * .0025;

    final sombra = Paint()
      ..color = Colors.black.withOpacity(.65);

    final piel = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFFFD0A1),
          Color(0xFF9B583A),
          Color(0xFF542C20),
        ],
      ).createShader(
        Rect.fromCenter(
          center: Offset(x, y),
          width: 100 * escala,
          height: 200 * escala,
        ),
      );

    final short = Paint()..color = color;
    final guante = Paint()
      ..shader = LinearGradient(
        colors: [
          color.withOpacity(.5),
          color,
          Colors.black,
        ],
      ).createShader(
        Rect.fromCenter(
          center: Offset(x, y),
          width: 100 * escala,
          height: 100 * escala,
        ),
      );

    final borde = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * escala;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, y + 90 * escala),
        width: 130 * escala,
        height: 25 * escala,
      ),
      sombra,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x - 40 * escala,
          y + 30 * escala,
          80 * escala,
          75 * escala,
        ),
        Radius.circular(15 * escala),
      ),
      short,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x - 34 * escala,
          y - 10 * escala,
          68 * escala,
          62 * escala,
        ),
        Radius.circular(25 * escala),
      ),
      piel,
    );

    canvas.drawCircle(
      Offset(x, y - 30 * escala),
      27 * escala,
      piel,
    );

    final pelo = Paint()..color = const Color(0xFF171717);
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(x, y - 32 * escala),
        radius: 28 * escala,
      ),
      math.pi,
      math.pi,
      true,
      pelo,
    );

    final ojos = Paint()..color = Colors.black;
    canvas.drawCircle(
      Offset(x - 10 * escala, y - 30 * escala),
      3 * escala,
      ojos,
    );
    canvas.drawCircle(
      Offset(x + 10 * escala, y - 30 * escala),
      3 * escala,
      ojos,
    );

    final brazo = Paint()
      ..color = const Color(0xFFB87550)
      ..strokeWidth = 20 * escala
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(x - 25 * escala, y + 5 * escala),
      Offset(x - 60 * escala, y - 5 * escala),
      brazo,
    );

    canvas.drawLine(
      Offset(x + 25 * escala, y + 5 * escala),
      Offset(x + 55 * escala, y - 25 * escala),
      brazo,
    );

    final gx = ataque ? x - 65 * escala : x - 60 * escala;
    final gy = ataque ? y - 25 * escala : y - 5 * escala;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(gx, gy),
          width: 45 * escala,
          height: 40 * escala,
        ),
        Radius.circular(15 * escala),
      ),
      guante,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x + 55 * escala, y - 25 * escala),
          width: 45 * escala,
          height: 40 * escala,
        ),
        Radius.circular(15 * escala),
      ),
      guante,
    );

    canvas.drawLine(
      Offset(gx - 15 * escala, gy - 10 * escala),
      Offset(gx + 15 * escala, gy - 10 * escala),
      borde,
    );

    canvas.drawLine(
      Offset(x + 40 * escala, y - 35 * escala),
      Offset(x + 70 * escala, y - 35 * escala),
      borde,
    );

    final brillo = Paint()
      ..color = Colors.white.withOpacity(.3);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(gx - 7 * escala, gy - 8 * escala),
        width: 15 * escala,
        height: 8 * escala,
      ),
      brillo,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x + 48 * escala, y - 32 * escala),
        width: 15 * escala,
        height: 8 * escala,
      ),
      brillo,
    );

    final pierna = Paint()
      ..color = const Color(0xFFB87550)
      ..strokeWidth = 23 * escala
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(x - 20 * escala, y + 85 * escala),
      Offset(x - 25 * escala, y + 125 * escala),
      pierna,
    );

    canvas.drawLine(
      Offset(x + 20 * escala, y + 85 * escala),
      Offset(x + 35 * escala, y + 125 * escala),
      pierna,
    );

    canvas.drawLine(
      Offset(x - 25 * escala, y + 125 * escala),
      Offset(x - 10 * escala, y + 130 * escala),
      borde,
    );

    canvas.drawLine(
      Offset(x + 35 * escala, y + 125 * escala),
      Offset(x + 50 * escala, y + 130 * escala),
      borde,
    );
  }

  @override
  bool shouldRepaint(covariant RivalPainter oldDelegate) {
    return oldDelegate.vida != vida ||
        oldDelegate.ataque != ataque ||
        oldDelegate.color != color;
  }
}
