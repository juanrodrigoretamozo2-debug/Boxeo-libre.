import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:shared_preferences/shared_preferences.dart';

extension PoseLandmarkPosition on PoseLandmark {
  Offset get position => Offset(this.x, this.y);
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
      title: 'Boxeo Libre',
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
  int _capitulo = 1;
  int _victorias = 0;

  final List<Map<String, String>> _historia = const [
    {
      'nombre': 'EL PRINCIPIANTE',
      'rival': 'Sombra',
      'objetivo': 'Aprendé jab, cross y guardia',
      'frase': 'Todo campeón empieza desde cero.',
    },
    {
      'nombre': 'LA PRUEBA',
      'rival': 'El Técnico',
      'objetivo': 'Completá golpes y defensas',
      'frase': 'La técnica vence a la fuerza.',
    },
    {
      'nombre': 'EL DESAFÍO',
      'rival': 'El Veloz',
      'objetivo': 'Superá un rival que ataca más rápido',
      'frase': 'No alcanza con golpear. Hay que pensar.',
    },
    {
      'nombre': 'EL CONTENDIENTE',
      'rival': 'El Tanque',
      'objetivo': 'Resistí y acertá tus combinaciones',
      'frase': 'La resistencia también es una victoria.',
    },
    {
      'nombre': 'LA GRAN FINAL',
      'rival': 'El Campeón',
      'objetivo': 'Demostrá todo lo que aprendiste',
      'frase': 'Llegó el momento de demostrarlo.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _cargarProgreso();
  }

  Future<void> _cargarProgreso() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      _capitulo = p.getInt('historia_capitulo') ?? 1;
      _victorias = p.getInt('historia_victorias') ?? 0;
      _capitulo = _capitulo.clamp(1, 5);
    });
  }

  void _abrirEntrenamiento({
    required bool historia,
    required int capitulo,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EntrenamientoPage(
          historia: historia,
          capitulo: capitulo,
          rival: historia ? _historia[capitulo - 1]['rival']! : 'Rival',
          objetivo: historia
              ? _historia[capitulo - 1]['objetivo']!
              : 'Entrenamiento libre',
        ),
      ),
    ).then((resultado) {
      if (resultado == true && historia) {
        _guardarVictoria();
      }
    });
  }

  Future<void> _guardarVictoria() async {
    final p = await SharedPreferences.getInstance();

    setState(() {
      _victorias++;
      if (_capitulo < 5) _capitulo++;
    });

    await p.setInt('historia_capitulo', _capitulo);
    await p.setInt('historia_victorias', _victorias);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF080D16),
              Color(0xFF13232E),
              Color(0xFF080D16),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 25),
              const Icon(
                Icons.sports_mma,
                size: 82,
                color: Colors.greenAccent,
              ),
              const SizedBox(height: 12),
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
                'TU CUERPO ES EL CONTROL',
                textAlign: TextAlign.center,
                style: TextStyle(
                  letterSpacing: 2,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 35),
              _boton(
                'MODO HISTORIA',
                'Tu camino desde principiante hasta campeón',
                Icons.auto_stories,
                Colors.amber,
                () => _mostrarHistoria(),
              ),
              const SizedBox(height: 15),
              _boton(
                'BOXEO LIBRE',
                'Entrená con el rival virtual a tu ritmo',
                Icons.sports_mma,
                Colors.greenAccent,
                () => _abrirEntrenamiento(
                  historia: false,
                  capitulo: 1,
                ),
              ),
              const SizedBox(height: 15),
              _boton(
                'ENTRENAMIENTO TÉCNICO',
                'Practicá golpes y movimientos',
                Icons.fitness_center,
                Colors.cyanAccent,
                () => _abrirEntrenamiento(
                  historia: false,
                  capitulo: 1,
                ),
              ),
              const SizedBox(height: 25),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white24),
                ),
                child: Column(
                  children: [
                    const Text(
                      'TU CARRERA',
                      style: TextStyle(
                        color: Colors.amber,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Capítulo $_capitulo de 5',
                      style: const TextStyle(fontSize: 20),
                    ),
                    Text('Victorias: $_victorias'),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: _capitulo / 5,
                      color: Colors.amber,
                      backgroundColor: Colors.white12,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'BOXEO LIBRE • ENTRENÁ • EVOLUCIONÁ • SUPERATE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _boton(
    String titulo,
    String subtitulo,
    IconData icono,
    Color color,
    VoidCallback accion,
  ) {
    return InkWell(
      onTap: accion,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.7), width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icono, color: color, size: 38),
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
                  const SizedBox(height: 5),
                  Text(
                    subtitulo,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }

  void _mostrarHistoria() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF101C28),
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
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
              const SizedBox(height: 20),
              for (int i = 0; i < _historia.length; i++)
                Card(
                  color: i + 1 <= _capitulo
                      ? const Color(0xFF203A31)
                      : const Color(0xFF18212B),
                  child: ListTile(
                    leading: Icon(
                      i + 1 < _capitulo
                          ? Icons.check_circle
                          : Icons.sports_mma,
                      color: i + 1 <= _capitulo
                          ? Colors.greenAccent
                          : Colors.white54,
                    ),
                    title: Text(_historia[i]['nombre']!),
                    subtitle: Text(
                      '${_historia[i]['rival']}\n'
                      '${_historia[i]['objetivo']}',
                    ),
                    isThreeLine: true,
                    trailing: i + 1 == _capitulo
                        ? const Icon(Icons.play_arrow, color: Colors.amber)
                        : null,
                    onTap: i + 1 <= _capitulo
                        ? () {
                            Navigator.pop(context);
                            _abrirEntrenamiento(
                              historia: true,
                              capitulo: i + 1,
                            );
                          }
                        : null,
                  ),
                ),
              const SizedBox(height: 12),
              const Text(
                'Los capítulos se desbloquean al completar los desafíos.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
            ],
          ),
        );
      },
    );
  }
}enum EstadoPosicion { rojo, amarillo, verde }

class EntrenamientoPage extends StatefulWidget {
  final bool historia;
  final int capitulo;
  final String rival;
  final String objetivo;

  const EntrenamientoPage({
    super.key,
    required this.historia,
    required this.capitulo,
    required this.rival,
    required this.objetivo,
  });

  @override
  State<EntrenamientoPage> createState() =>
      _EntrenamientoPageState();
}

class _EntrenamientoPageState extends State<EntrenamientoPage>
    with WidgetsBindingObserver {
  CameraController? _camera;
  late PoseDetector _detector;

  final FlutterTts _tts = FlutterTts();
  final math.Random _azar = math.Random();

  bool _iniciando = true;
  bool _procesando = false;
  bool _entrenando = false;
  bool _rivalAtacando = false;
  bool _rivalImpactando = false;
  bool _knockout = false;
  bool _vozLista = false;
  bool _victoria = false;

  String _mensaje = 'Preparando cámara...';
  String _movimientoActual = 'Ubicate frente a la cámara';
  String _dialogoRival = 'Te estaba esperando.';

  int _puntos = 0;
  int _aciertos = 0;
  int _intentos = 0;
  int _golpesRecibidos = 0;
  int _defensas = 0;
  int _indiceMovimiento = 0;

  int get _maximoGolpes => widget.historia
      ? 4 + widget.capitulo
      : 3;

  EstadoPosicion _estado = EstadoPosicion.rojo;

  DateTime? _inicioVerde;
  DateTime? _ultimoMovimiento;

  Pose? _ultimaPose;
  Pose? _poseAnterior;

  int _anchoImagen = 1;
  int _altoImagen = 1;
  int _framesSinPose = 0;

  Timer? _temporizadorReintento;
  Timer? _temporizadorAtaque;
  Timer? _temporizadorImpacto;

  final List<Map<String, String>> _movimientos = const [
    {'nombre': 'JAB', 'voz': 'Jab'},
    {'nombre': 'CROSS', 'voz': 'Cross'},
    {'nombre': 'GANCHO', 'voz': 'Gancho'},
    {'nombre': 'UPPERCUT', 'voz': 'Uppercut'},
    {'nombre': 'GUARDIA', 'voz': 'Guardia'},
    {'nombre': 'ESQUIVA', 'voz': 'Esquiva'},
    {'nombre': 'AGACHATE', 'voz': 'Agachate'},
    {'nombre': 'DESPLAZAMIENTO', 'voz': 'Desplazate lateralmente'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _detector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
      ),
    );

    _configurarVoz();
    _iniciarCamara();
  }

  Future<void> _configurarVoz() async {
    try {
      await _tts.setLanguage('es-ES');
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(0.92);
      await _tts.awaitSpeakCompletion(true);
      _vozLista = true;
    } catch (_) {
      _vozLista = false;
    }
  }

  Future<void> _hablar(String texto) async {
    if (!_vozLista) return;

    try {
      await _tts.stop();
      await _tts.speak(texto);
    } catch (_) {}
  }

  Future<void> _iniciarCamara() async {
    if (_camera != null || !mounted) return;

    try {
      final camaras = await availableCameras();

      if (camaras.isEmpty) {
        throw Exception('No hay cámaras disponibles');
      }

      final elegida = camaras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => camaras.first,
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

      _camera = controller;
      await controller.startImageStream(_analizarImagen);

      setState(() {
        _iniciando = false;
        _mensaje = 'Ubicate dentro del marco';
      });

      _hablar(
        widget.historia
            ? 'Bienvenido al capítulo ${widget.capitulo}. '
                'Tu rival es ${widget.rival}.'
            : 'Ubicate frente a la cámara',
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _iniciando = false;
        _mensaje = 'Revisá el permiso de la cámara';
      });
    }
  }

  Uint8List _convertirANv21(CameraImage image) {
    final width = image.width;
    final height = image.height;

    final salida = Uint8List(width * height + (width * height ~/ 2));

    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    var destino = 0;

    for (var y = 0; y < height; y++) {
      final fila = y * yPlane.bytesPerRow;

      for (var x = 0; x < width; x++) {
        final pixel = fila + x * (yPlane.bytesPerPixel ?? 1);
        salida[destino++] = yPlane.bytes[pixel];
      }
    }

    for (var y = 0; y < height ~/ 2; y++) {
      for (var x = 0; x < width ~/ 2; x++) {
        final uIndex = y * uPlane.bytesPerRow +
            x * (uPlane.bytesPerPixel ?? 1);

        final vIndex = y * vPlane.bytesPerRow +
            x * (vPlane.bytesPerPixel ?? 1);

        salida[destino++] = vPlane.bytes[vIndex];
        salida[destino++] = uPlane.bytes[uIndex];
      }
    }

    return salida;
  }

  Future<void> _analizarImagen(CameraImage image) async {
    if (_procesando || !mounted || _camera == null) return;

    _procesando = true;

    try {
      final rotacion = InputImageRotationValue.fromRawValue(
            _camera!.description.sensorOrientation,
          ) ??
          InputImageRotation.rotation0deg;

      final gira = rotacion == InputImageRotation.rotation90deg ||
          rotacion == InputImageRotation.rotation270deg;

      _anchoImagen = gira ? image.height : image.width;
      _altoImagen = gira ? image.width : image.height;

      final input = InputImage.fromBytes(
        bytes: _convertirANv21(image),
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

      final poses = await _detector.processImage(input);

      if (!mounted) return;

      if (poses.isNotEmpty) {
        final pose = poses.first;

        _poseAnterior = _ultimaPose;
        _ultimaPose = pose;
        _framesSinPose = 0;

        _actualizarPosicion(pose);

        if (_entrenando && !_knockout) {
          _detectarMovimiento(pose);
        }
      } else {
        _framesSinPose++;

        if (_framesSinPose >= 4) {
          _ultimaPose = null;
          _actualizarEstado(EstadoPosicion.rojo);
        }
      }

      if (mounted) setState(() {});
    } catch (_) {
    } finally {
      _procesando = false;
    }
  }

  PoseLandmark? _punto(Pose pose, PoseLandmarkType tipo) {
    return pose.landmarks[tipo];
  }

  double _distancia(Offset a, Offset b) {
    return math.sqrt(
      math.pow(a.dx - b.dx, 2) + math.pow(a.dy - b.dy, 2),
    );
  }

  bool _landmarksValidos(Pose pose) {
    final requeridos = [
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.rightHip,
      PoseLandmarkType.leftWrist,
      PoseLandmarkType.rightWrist,
      PoseLandmarkType.leftElbow,
      PoseLandmarkType.rightElbow,
    ];

    for (final tipo in requeridos) {
      final punto = pose.landmarks[tipo];
      if (punto == null || punto.likelihood < 0.35) return false;
    }

    return true;
  }

  void _actualizarPosicion(Pose pose) {
    if (!_landmarksValidos(pose)) {
      _actualizarEstado(EstadoPosicion.amarillo);
      return;
    }

    final nariz = _punto(pose, PoseLandmarkType.nose);
    final hombroIzq = _punto(pose, PoseLandmarkType.leftShoulder);
    final hombroDer = _punto(pose, PoseLandmarkType.rightShoulder);
    final caderaIzq = _punto(pose, PoseLandmarkType.leftHip);
    final caderaDer = _punto(pose, PoseLandmarkType.rightHip);

    if (hombroIzq == null ||
        hombroDer == null ||
        caderaIzq == null ||
        caderaDer == null) {
      _actualizarEstado(EstadoPosicion.amarillo);
      return;
    }

    final centroHombros = Offset(
      (hombroIzq.x + hombroDer.x) / 2,
      (hombroIzq.y + hombroDer.y) / 2,
    );

    final centroCadera = Offset(
      (caderaIzq.x + caderaDer.x) / 2,
      (caderaIzq.y + caderaDer.y) / 2,
    );

    final anchoHombros = _distancia(
      hombroIzq.position,
      hombroDer.position,
    );

    final altoTorso = _distancia(centroHombros, centroCadera);

    if (anchoHombros < 35 || altoTorso < 45) {
      _actualizarEstado(EstadoPosicion.amarillo);
      return;
    }

    final centroX = centroHombros.dx;
    final margenX = _anchoImagen * 0.20;

    final dentroHorizontal = centroX > margenX &&
        centroX < _anchoImagen - margenX;

    final cabezaVisible = nariz == null ||
        (nariz.y > 0 && nariz.y < _altoImagen * 0.40);

    final cuerpoVisible = centroCadera.dy < _altoImagen * 0.92;

    _actualizarEstado(
      dentroHorizontal && cabezaVisible && cuerpoVisible
          ? EstadoPosicion.verde
          : EstadoPosicion.amarillo,
    );
  }

  void _actualizarEstado(EstadoPosicion nuevo) {
    if (_estado == nuevo) return;

    _estado = nuevo;

    if (nuevo != EstadoPosicion.verde) {
      _inicioVerde = null;

      if (!_entrenando) {
        _mensaje = nuevo == EstadoPosicion.rojo
            ? 'No te detecto. Mostrate a la cámara'
            : 'Acomodate dentro del marco';
      }
    } else if (!_entrenando) {
      _inicioVerde = DateTime.now();
      _mensaje = 'Perfecto. Mantené la posición';

      _temporizadorReintento?.cancel();

      _temporizadorReintento = Timer(
        const Duration(seconds: 3),
        _comprobarInicio,
      );
    }
  }

  void _comprobarInicio() {
    if (!mounted ||
        _entrenando ||
        _estado != EstadoPosicion.verde ||
        _inicioVerde == null) {
      return;
    }

    if (DateTime.now().difference(_inicioVerde!).inSeconds >= 3) {
      _comenzarEntrenamiento();
    }
  }

  Future<void> _comenzarEntrenamiento() async {
    if (_entrenando || !mounted) return;

    setState(() {
      _entrenando = true;
      _knockout = false;
      _victoria = false;
      _puntos = 0;
      _aciertos = 0;
      _intentos = 0;
      _golpesRecibidos = 0;
      _defensas = 0;

      _indiceMovimiento = _azar.nextInt(_movimientos.length);
      _movimientoActual = _movimientos[_indiceMovimiento]['nombre']!;
      _mensaje = widget.historia
          ? 'Desafío: ${widget.objetivo}'
          : 'Comienza el entrenamiento';
      _dialogoRival = '¡Vamos! Demostrame qué sabés hacer.';
    });

    await _hablar(
      widget.historia
          ? '${widget.rival} dice: ${widget.objetivo}. '
              'Voy a empezar con un jab.'
          : 'Comienza el entrenamiento. Prepará tu guardia.',
    );

    _programarAtaqueRival();
  }

  void _siguienteMovimiento() {
    if (!mounted || !_entrenando || _knockout) return;

    var nuevo = _azar.nextInt(_movimientos.length);

    if (_movimientos.length > 1 && nuevo == _indiceMovimiento) {
      nuevo = (nuevo + 1) % _movimientos.length;
    }

    _indiceMovimiento = nuevo;
    _movimientoActual = _movimientos[nuevo]['nombre']!;
    _mensaje = 'Bien. Prepará el próximo movimiento';

    _hablar(_movimientos[nuevo]['voz']!);
  }

  void _detectarMovimiento(Pose pose) {
    if (!_landmarksValidos(pose)) return;

    final anterior = _poseAnterior;
    if (anterior == null) return;

    final ahora = DateTime.now();

    if (_ultimoMovimiento != null &&
        ahora.difference(_ultimoMovimiento!).inMilliseconds < 550) {
      return;
    }

    final munecaIzq = _punto(pose, PoseLandmarkType.leftWrist);
    final munecaDer = _punto(pose, PoseLandmarkType.rightWrist);
    final munecaIzqAntes = _punto(anterior, PoseLandmarkType.leftWrist);
    final munecaDerAntes = _punto(anterior, PoseLandmarkType.rightWrist);
    final hombroIzq = _punto(pose, PoseLandmarkType.leftShoulder);
    final hombroDer = _punto(pose, PoseLandmarkType.rightShoulder);
    final nariz = _punto(pose, PoseLandmarkType.nose);
    final caderaIzq = _punto(pose, PoseLandmarkType.leftHip);
    final caderaDer = _punto(pose, PoseLandmarkType.rightHip);

    if (munecaIzq == null ||
        munecaDer == null ||
        munecaIzqAntes == null ||
        munecaDerAntes == null ||
        hombroIzq == null ||
        hombroDer == null ||
        nariz == null ||
        caderaIzq == null ||
        caderaDer == null) {
      return;
    }

    final escala = _distancia(
      hombroIzq.position,
      hombroDer.position,
    );

    if (escala < 20) return;

    final movIzq = _distancia(
      munecaIzq.position,
      munecaIzqAntes.position,
    );

    final movDer = _distancia(
      munecaDer.position,
      munecaDerAntes.position,
    );

    final guardia =
        _distancia(munecaIzq.position, nariz.position) < escala * 0.75 &&
        _distancia(munecaDer.position, nariz.position) < escala * 0.75;

    final jab = movIzq > escala * 0.30 &&
        munecaIzq.x < hombroIzq.x - escala * 0.20;

    final cross = movDer > escala * 0.30 &&
        munecaDer.x > hombroDer.x + escala * 0.20;

    final gancho = (movIzq > escala * 0.25 &&
            munecaIzq.y < hombroIzq.y + escala * 0.40) ||
        (movDer > escala * 0.25 &&
            munecaDer.y < hombroDer.y + escala * 0.40);

    final uppercut = (movIzq > escala * 0.25 &&
            munecaIzq.y < munecaIzqAntes.y - escala * 0.20) ||
        (movDer > escala * 0.25 &&
            munecaDer.y < munecaDerAntes.y - escala * 0.20);

    final caderaIzqAntes = _punto(anterior, PoseLandmarkType.leftHip);
    final caderaDerAntes = _punto(anterior, PoseLandmarkType.rightHip);

    final bajada = caderaIzqAntes != null &&
        caderaDerAntes != null &&
        ((caderaIzq.y + caderaDer.y) / 2) >
            ((caderaIzqAntes.y + caderaDerAntes.y) / 2) +
                escala * 0.12;

    final esquiva = movIzq > escala * 0.15 &&
        movDer > escala * 0.15 &&
        (munecaIzq.y < munecaIzqAntes.y ||
            munecaDer.y < munecaDerAntes.y);

    final desplazamiento =
        (munecaIzq.x - munecaIzqAntes.x).abs() > escala * 0.20 ||
        (munecaDer.x - munecaDerAntes.x).abs() > escala * 0.20;

    bool correcto = false;

    switch (_movimientos[_indiceMovimiento]['nombre']) {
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
        correcto = bajada;
        break;
      case 'DESPLAZAMIENTO':
        correcto = desplazamiento;
        break;
    }

    if (correcto) {
      _registrarAcierto();
    } else if (jab ||
        cross ||
        gancho ||
        uppercut ||
        guardia ||
        esquiva ||
        bajada ||
        desplazamiento) {
      _registrarIntento();
    }
  }

  void _registrarAcierto() {
    if (!mounted || !_entrenando || _knockout) return;

    _ultimoMovimiento = DateTime.now();

    setState(() {
      _puntos += 10;
      _aciertos++;
      _mensaje = 'Movimiento correcto. +10 puntos';
      _rivalImpactando = true;
      _dialogoRival = '¡Buen golpe!';
    });

    _temporizadorImpacto?.cancel();

    _temporizadorImpacto = Timer(
      const Duration(milliseconds: 500),
      () {
        if (!mounted) return;
        setState(() {
          _rivalImpactando = false;
        });
      },
    );

    _hablar('Bien hecho. Me pegaste fuerte.');
    _siguienteMovimiento();
  }

  void _registrarIntento() {
    if (!mounted || !_entrenando || _knockout) return;

    _ultimoMovimiento = DateTime.now();

    setState(() {
      _intentos++;
      _mensaje = 'Seguí intentando. Vos podés';
    });
  }

  void _programarAtaqueRival() {
    _temporizadorAtaque?.cancel();

    if (!_entrenando || _knockout) return;

    final demora = math.max(
      2,
      6 - widget.capitulo,
    );

    _temporizadorAtaque = Timer(
      Duration(seconds: demora + _azar.nextInt(3)),
      () {
        if (!mounted || !_entrenando || _knockout) return;

        final ataque = _azar.nextInt(3);
        final nombreAtaque = ataque == 0
            ? 'jab'
            : ataque == 1
                ? 'cross'
                : 'gancho';

        setState(() {
          _rivalAtacando = true;
          _mensaje = '¡Defendete!';
          _dialogoRival = 'Voy a lanzar un $nombreAtaque. ¡Cuidado!';
        });

        _hablar('Voy a golpear con un $nombreAtaque. ¡Defendete!');

        _temporizadorImpacto?.cancel();

        _temporizadorImpacto = Timer(
          const Duration(milliseconds: 1600),
          _resolverAtaqueRival,
        );
      },
    );
  }

  void _resolverAtaqueRival() {
    if (!mounted || !_entrenando || _knockout) return;

    final pose = _ultimaPose;
    bool defendido = false;

    if (pose != null && _landmarksValidos(pose)) {
      final nariz = _punto(pose, PoseLandmarkType.nose);
      final munecaIzq = _punto(pose, PoseLandmarkType.leftWrist);
      final munecaDer = _punto(pose, PoseLandmarkType.rightWrist);
      final hombroIzq = _punto(pose, PoseLandmarkType.leftShoulder);
      final hombroDer = _punto(pose, PoseLandmarkType.rightShoulder);

      if (nariz != null &&
          munecaIzq != null &&
          munecaDer != null &&
          hombroIzq != null &&
          hombroDer != null) {
        final escala = _distancia(
          hombroIzq.position,
          hombroDer.position,
        );

        defendido =
            _distancia(munecaIzq.position, nariz.position) < escala * 0.75 &&
            _distancia(munecaDer.position, nariz.position) < escala * 0.75;
      }
    }

    setState(() {
      _rivalAtacando = false;

      if (defendido) {
        _defensas++;
        _puntos += 5;
        _mensaje = 'Buena defensa. +5 puntos';
        _dialogoRival = '¡Buena guardia! No pude entrar.';
      } else {
        _golpesRecibidos++;
        _mensaje = 'Te golpeó. Volvé a la guardia';
        _rivalImpactando = true;
        _dialogoRival = '¡Te alcancé! No bajes la guardia.';
      }
    });

    if (defendido) {
      _hablar('Buena defensa. No pude entrar.');
    } else {
      _hablar('Te golpeé. Volvé a la guardia.');

      _temporizadorImpacto?.cancel();

      _temporizadorImpacto = Timer(
        const Duration(milliseconds: 600),
        () {
          if (!mounted) return;
          setState(() {
            _rivalImpactando = false;
          });
        },
      );
    }

    if (_golpesRecibidos >= _maximoGolpes) {
      _finalizarKnockout();
    } else {
      _programarAtaqueRival();
    }
  }

  void _finalizarKnockout() {
    if (!mounted) return;

    setState(() {
      _knockout = true;
      _entrenando = false;
      _rivalAtacando = false;
      _rivalImpactando = false;
      _victoria = false;
      _mensaje = 'KNOCKOUT. Entrenamiento finalizado';
      _dialogoRival = 'Ganaste esta pelea. Nos vemos en la próxima.';
    });

    _temporizadorAtaque?.cancel();

    _hablar('Knockout. Entrenamiento finalizado.');
  }

  Future<void> _finalizarVictoria() async {
    if (!mounted || !_entrenando) return;

    _temporizadorAtaque?.cancel();

    setState(() {
      _entrenando = false;
      _knockout = true;
      _victoria = true;
      _rivalAtacando = false;
      _mensaje = '¡VICTORIA!';
      _dialogoRival = 'Ganaste. Sos un gran boxeador.';
    });

    await _hablar('Victoria. Ganaste el combate.');

    if (widget.historia && mounted) {
      final p = await SharedPreferences.getInstance();
      final actual = p.getInt('historia_capitulo') ?? 1;
      if (widget.capitulo >= actual && actual < 5) {
        await p.setInt('historia_capitulo', widget.capitulo + 1);
      }
      await p.setInt(
        'historia_victorias',
        (p.getInt('historia_victorias') ?? 0) + 1,
      );
    }
  }

  void _reiniciarEntrenamiento() {
    _temporizadorAtaque?.cancel();
    _temporizadorImpacto?.cancel();

    setState(() {
      _entrenando = false;
      _knockout = false;
      _victoria = false;
      _rivalAtacando = false;
      _rivalImpactando = false;

      _puntos = 0;
      _aciertos = 0;
      _intentos = 0;
      _golpesRecibidos = 0;
      _defensas = 0;

      _estado = EstadoPosicion.rojo;
      _inicioVerde = null;

      _mensaje = 'Ubicate dentro del marco para comenzar';
      _movimientoActual = 'Ubicate frente a la cámara';
      _dialogoRival = 'Vamos a entrenar.';
    });

    _hablar('Entrenamiento reiniciado.');
  }

  Color _colorEstado() {
    switch (_estado) {
      case EstadoPosicion.rojo:
        return Colors.redAccent;
      case EstadoPosicion.amarillo:
        return Colors.amber;
      case EstadoPosicion.verde:
        return Colors.greenAccent;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _camera?.dispose();
      _camera = null;
    } else if (state == AppLifecycleState.resumed) {
      _iniciarCamara();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _temporizadorReintento?.cancel();
    _temporizadorAtaque?.cancel();
    _temporizadorImpacto?.cancel();

    _camera?.dispose();
    _detector.close();
    _tts.stop();

    super.dispose();
  }  @override
  Widget build(BuildContext context) {
    final camera = _camera;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (camera != null && camera.value.isInitialized)
              CameraPreview(camera)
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
              painter: MarcoPainter(
                color: _colorEstado(),
                entrenando: _entrenando,
              ),
            ),

            if (_ultimaPose != null)
              CustomPaint(
                painter: EsqueletoPainter(
                  pose: _ultimaPose!,
                  anchoImagen: _anchoImagen.toDouble(),
                  altoImagen: _altoImagen.toDouble(),
                ),
              ),

            CustomPaint(
              painter: RivalPainter(
                atacando: _rivalAtacando,
                impactando: _rivalImpactando,
                knockout: _knockout,
                historia: widget.historia,
              ),
            ),

            _construirInterfaz(),
          ],
        ),
      ),
    );
  }

  Widget _construirInterfaz() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          color: Colors.black.withOpacity(0.68),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                color: Colors.white,
              ),
              const Icon(
                Icons.sports_mma,
                color: Colors.greenAccent,
                size: 26,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.historia
                      ? 'HISTORIA • CAPÍTULO ${widget.capitulo}'
                      : 'BOXEO LIBRE',
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                '$_puntos PTS',
                style: const TextStyle(
                  color: Colors.amber,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),

        if (widget.historia)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            color: Colors.black.withOpacity(0.55),
            child: Text(
              '${widget.rival.toUpperCase()} • ${widget.objetivo}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.amber,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),

        const Spacer(),

        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.74),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _rivalAtacando
                  ? Colors.redAccent
                  : Colors.greenAccent.withOpacity(0.45),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.record_voice_over,
                    color: Colors.amber,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.rival.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _dialogoRival,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _mensaje,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _colorEstado(),
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_entrenando && !_knockout) ...[
                const SizedBox(height: 6),
                Text(
                  'TU MOVIMIENTO: $_movimientoActual',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 8),

        Container(
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.80),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _dato('ACIERTOS', '$_aciertos', Colors.greenAccent),
                  _dato('INTENTOS', '$_intentos', Colors.amber),
                  _dato('DEFENSAS', '$_defensas', Colors.cyanAccent),
                  _dato(
                    'GOLPES',
                    '$_golpesRecibidos/$_maximoGolpes',
                    Colors.redAccent,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (!_entrenando && !_knockout)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _comenzarEntrenamiento,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('COMENZAR COMBATE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.greenAccent,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ),

              if (_entrenando)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _finalizarVictoria,
                    icon: const Icon(Icons.flag),
                    label: const Text('FINALIZAR Y GANAR'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ),

              if (_knockout)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _reiniciarEntrenamiento,
                    icon: const Icon(Icons.refresh),
                    label: const Text('VOLVER A ENTRENAR'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dato(String titulo, String valor, Color color) {
    return Column(
      children: [
        Text(
          titulo,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          valor,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
      ],
    );
  }
}

class MarcoPainter extends CustomPainter {
  final Color color;
  final bool entrenando;

  MarcoPainter({
    required this.color,
    required this.entrenando,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    final rect = Rect.fromLTWH(
      size.width * 0.12,
      size.height * 0.12,
      size.width * 0.76,
      size.height * 0.65,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect,
        const Radius.circular(24),
      ),
      paint,
    );

    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.12),
      entrenando ? 8 : 12,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant MarcoPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.entrenando != entrenando;
  }
}

class EsqueletoPainter extends CustomPainter {
  final Pose pose;
  final double anchoImagen;
  final double altoImagen;

  EsqueletoPainter({
    required this.pose,
    required this.anchoImagen,
    required this.altoImagen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final escalaX = size.width / anchoImagen;
    final escalaY = size.height / altoImagen;

    Offset? punto(PoseLandmarkType tipo) {
      final landmark = pose.landmarks[tipo];

      if (landmark == null || landmark.likelihood < 0.25) {
        return null;
      }

      return Offset(
        landmark.x * escalaX,
        landmark.y * escalaY,
      );
    }

    final huesos = [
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

    final linea = Paint()
      ..color = Colors.greenAccent.withOpacity(0.90)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final articulacion = Paint()
      ..color = Colors.greenAccent
      ..style = PaintingStyle.fill;

    for (final hueso in huesos) {
      final a = punto(hueso[0]);
      final b = punto(hueso[1]);

      if (a != null && b != null) {
        canvas.drawLine(a, b, linea);
      }
    }

    final articulaciones = [
      PoseLandmarkType.nose,
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.leftElbow,
      PoseLandmarkType.rightElbow,
      PoseLandmarkType.leftWrist,
      PoseLandmarkType.rightWrist,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.rightHip,
      PoseLandmarkType.leftKnee,
      PoseLandmarkType.rightKnee,
      PoseLandmarkType.leftAnkle,
      PoseLandmarkType.rightAnkle,
    ];

    for (final tipo in articulaciones) {
      final p = punto(tipo);
      if (p != null) canvas.drawCircle(p, 5, articulacion);
    }
  }

  @override
  bool shouldRepaint(covariant EsqueletoPainter oldDelegate) {
    return oldDelegate.pose != pose ||
        oldDelegate.anchoImagen != anchoImagen ||
        oldDelegate.altoImagen != altoImagen;
  }
}

class RivalPainter extends CustomPainter {
  final bool atacando;
  final bool impactando;
  final bool knockout;
  final bool historia;

  RivalPainter({
    required this.atacando,
    required this.impactando,
    required this.knockout,
    required this.historia,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Rival de cuerpo completo, con escala cercana a la del jugador.
    final escala = size.height / 720;
    final centroX = size.width * 0.76;
    final baseY = size.height * 0.79;

    final colorBase = knockout
        ? Colors.grey
        : impactando
            ? Colors.amber
            : Colors.redAccent;

    final cuerpo = Paint()
      ..color = colorBase.withOpacity(0.20)
      ..style = PaintingStyle.fill;

    final borde = Paint()
      ..color = colorBase.withOpacity(0.70)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final sombra = Paint()
      ..color = Colors.black.withOpacity(0.30)
      ..style = PaintingStyle.fill;

    final cabeza = Offset(centroX, baseY - 500 * escala);
    final cuello = Offset(centroX, baseY - 440 * escala);

    final hombroIzq = Offset(
      centroX - 75 * escala,
      baseY - 420 * escala,
    );

    final hombroDer = Offset(
      centroX + 75 * escala,
      baseY - 420 * escala,
    );

    final caderaIzq = Offset(
      centroX - 48 * escala,
      baseY - 245 * escala,
    );

    final caderaDer = Offset(
      centroX + 48 * escala,
      baseY - 245 * escala,
    );

    // Sombra y aura holográfica.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centroX, baseY + 4 * escala),
        width: 190 * escala,
        height: 30 * escala,
      ),
      sombra,
    );

    final aura = Paint()
      ..color = colorBase.withOpacity(0.08)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centroX, baseY - 250 * escala),
        width: 190 * escala,
        height: 530 * escala,
      ),
      aura,
    );

    // Cabeza y rostro.
    canvas.drawOval(
      Rect.fromCenter(
        center: cabeza,
        width: 76 * escala,
        height: 94 * escala,
      ),
      cuerpo,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: cabeza,
        width: 76 * escala,
        height: 94 * escala,
      ),
      borde,
    );

    canvas.drawLine(
      Offset(centroX - 25 * escala, cabeza.dy - 5 * escala),
      Offset(centroX - 8 * escala, cabeza.dy - 5 * escala),
      borde,
    );

    canvas.drawLine(
      Offset(centroX + 8 * escala, cabeza.dy - 5 * escala),
      Offset(centroX + 25 * escala, cabeza.dy - 5 * escala),
      borde,
    );

    canvas.drawLine(
      Offset(centroX, cabeza.dy + 5 * escala),
      Offset(centroX - 5 * escala, cabeza.dy + 18 * escala),
      borde,
    );

    canvas.drawLine(
      Offset(centroX - 15 * escala, cabeza.dy + 30 * escala),
      Offset(centroX + 15 * escala, cabeza.dy + 30 * escala),
      borde,
    );

    // Cuello y torso.
    canvas.drawLine(
      Offset(centroX - 22 * escala, cuello.dy),
      Offset(centroX + 22 * escala, cuello.dy),
      borde,
    );

    final torso = Path()
      ..moveTo(hombroIzq.dx, hombroIzq.dy)
      ..lineTo(hombroDer.dx, hombroDer.dy)
      ..lineTo(caderaDer.dx + 18 * escala, caderaDer.dy)
      ..lineTo(caderaIzq.dx - 18 * escala, caderaIzq.dy)
      ..close();

    canvas.drawPath(torso, cuerpo);
    canvas.drawPath(torso, borde);

    // Pecho y abdomen.
    canvas.drawLine(
      Offset(centroX, baseY - 410 * escala),
      Offset(centroX, baseY - 260 * escala),
      borde,
    );

    canvas.drawLine(
      Offset(centroX - 40 * escala, baseY - 330 * escala),
      Offset(centroX + 40 * escala, baseY - 330 * escala),
      borde,
    );

    // Piernas.
    final rodillaIzq = Offset(
      centroX - 70 * escala,
      baseY - 120 * escala,
    );

    final rodillaDer = Offset(
      centroX + 70 * escala,
      baseY - 120 * escala,
    );

    final tobilloIzq = Offset(
      centroX - 85 * escala,
      baseY - 10 * escala,
    );

    final tobilloDer = Offset(
      centroX + 85 * escala,
      baseY - 10 * escala,
    );

    canvas.drawLine(caderaIzq, rodillaIzq, borde);
    canvas.drawLine(caderaDer, rodillaDer, borde);
    canvas.drawLine(rodillaIzq, tobilloIzq, borde);
    canvas.drawLine(rodillaDer, tobilloDer, borde);

    canvas.drawLine(
      Offset(tobilloIzq.dx - 25 * escala, tobilloIzq.dy),
      Offset(tobilloIzq.dx + 20 * escala, tobilloIzq.dy),
      borde,
    );

    canvas.drawLine(
      Offset(tobilloDer.dx - 20 * escala, tobilloDer.dy),
      Offset(tobilloDer.dx + 25 * escala, tobilloDer.dy),
      borde,
    );

    // Brazos y guantes.
    final codoIzq = Offset(
      centroX - 125 * escala,
      baseY - 330 * escala,
    );

    final codoDer = Offset(
      centroX + 125 * escala,
      baseY - 330 * escala,
    );

    final guanteIzq = Offset(
      centroX - 115 * escala,
      baseY - 390 * escala,
    );

    final guanteDer = Offset(
      centroX + 115 * escala,
      baseY - 390 * escala,
    );

    if (atacando) {
      final guanteAtaque = Offset(
        centroX - 180 * escala,
        baseY - 405 * escala,
      );

      canvas.drawLine(hombroDer, codoDer, borde);
      canvas.drawLine(codoDer, guanteAtaque, borde);
      canvas.drawLine(hombroIzq, codoIzq, borde);
      canvas.drawLine(codoIzq, guanteIzq, borde);

      canvas.drawCircle(guanteAtaque, 34 * escala, cuerpo);
      canvas.drawCircle(guanteAtaque, 34 * escala, borde);
      canvas.drawCircle(guanteIzq, 30 * escala, cuerpo);
      canvas.drawCircle(guanteIzq, 30 * escala, borde);
    } else {
      canvas.drawLine(hombroIzq, codoIzq, borde);
      canvas.drawLine(codoIzq, guanteIzq, borde);
      canvas.drawLine(hombroDer, codoDer, borde);
      canvas.drawLine(codoDer, guanteDer, borde);

      canvas.drawCircle(guanteIzq, 30 * escala, cuerpo);
      canvas.drawCircle(guanteIzq, 30 * escala, borde);
      canvas.drawCircle(guanteDer, 30 * escala, cuerpo);
      canvas.drawCircle(guanteDer, 30 * escala, borde);
    }

    // Guantes destacados.
    final guantes = Paint()
      ..color = colorBase.withOpacity(0.38)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(guanteIzq, 25 * escala, guantes);
    if (!atacando) {
      canvas.drawCircle(guanteDer, 25 * escala, guantes);
    }

    // Impacto visual.
    if (impactando) {
      final efecto = Paint()
        ..color = Colors.amber.withOpacity(0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5;

      canvas.drawCircle(cabeza, 60 * escala, efecto);
      canvas.drawCircle(
        Offset(centroX, baseY - 350 * escala),
        85 * escala,
        efecto,
      );
    }

    // Knockout.
    if (knockout) {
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
          centroX - texto.width / 2,
          cabeza.dy - 85 * escala,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant RivalPainter oldDelegate) {
    return oldDelegate.atacando != atacando ||
        oldDelegate.impactando != impactando ||
        oldDelegate.knockout != knockout ||
        oldDelegate.historia != historia;
  }
}
