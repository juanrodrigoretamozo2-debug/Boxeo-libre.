import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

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
      title: 'Boxeo Libre',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF080D16),
        colorScheme: const ColorScheme.dark(
          primary: Colors.greenAccent,
          secondary: Colors.amber,
        ),
      ),
      home: const EntrenamientoPage(),
    );
  }
}

enum EstadoPosicion { rojo, amarillo, verde }

class Movimiento {
  final String nombre;
  final String voz;
  const Movimiento(this.nombre, this.voz);
}

class EntrenamientoPage extends StatefulWidget {
  const EntrenamientoPage({super.key});

  @override
  State<EntrenamientoPage> createState() => _EntrenamientoPageState();
}

class _EntrenamientoPageState extends State<EntrenamientoPage>
    with WidgetsBindingObserver {
  CameraController? _camera;
  late final PoseDetector _detector;
  final FlutterTts _tts = FlutterTts();

  bool _iniciando = true;
  bool _procesando = false;
  bool _entrenando = false;
  bool _rivalAtacando = false;
  bool _rivalImpactando = false;
  bool _knockout = false;
  bool _vozLista = false;

  String _mensaje = 'Preparando cámara...';
  String _movimientoActual = 'Ubicate frente a la cámara';

  int _puntos = 0;
  int _aciertos = 0;
  int _intentos = 0;
  int _golpesRecibidos = 0;
  int _defensas = 0;
  static const int _maximoGolpes = 3;

  EstadoPosicion _estado = EstadoPosicion.rojo;
  DateTime? _inicioVerde;
  DateTime? _ultimoMovimiento;
  DateTime? _ultimoCuadroPose;
  Pose? _ultimaPose;
  Pose? _poseAnterior;

  int _anchoImagen = 1;
  int _altoImagen = 1;
  int _indiceMovimiento = 0;
  int _framesSinPose = 0;

  Timer? _temporizadorReintento;
  Timer? _temporizadorAtaque;
  Timer? _temporizadorImpacto;
  Timer? _temporizadorAnimacion;

  final math.Random _azar = math.Random();

  final List<Movimiento> _movimientos = const [
    Movimiento('JAB', 'Jab'),
    Movimiento('CROSS', 'Cross'),
    Movimiento('GANCHO', 'Gancho'),
    Movimiento('UPPERCUT', 'Uppercut'),
    Movimiento('GUARDIA', 'Guardia'),
    Movimiento('ESQUIVA', 'Esquiva'),
    Movimiento('AGÁCHATE', 'Agáchate'),
    Movimiento('DESPLAZAMIENTO', 'Desplazate lateralmente'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _detector = PoseDetector(
      options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
    );
    _configurarVoz();
    _iniciarCamara();
  }

  Future<void> _configurarVoz() async {
    try {
      await _tts.setLanguage('es-ES');
      await _tts.setSpeechRate(0.40);
      await _tts.setPitch(1.0);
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
      if (camaras.isEmpty) throw Exception('No se encontró cámara');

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

      if (!mounted) return;
      setState(() {
        _iniciando = false;
        _mensaje = 'Ubicate dentro del marco';
      });
      _hablar('Ubicate frente a la cámara. Mostrá tu cabeza y torso');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _iniciando = false;
        _mensaje = 'No se pudo iniciar la cámara. Revisá permisos.';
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

    // Copia Y teniendo en cuenta el row stride real del dispositivo.
    for (var y = 0; y < height; y++) {
      final fila = y * yPlane.bytesPerRow;
      for (var x = 0; x < width; x++) {
        final pixel = fila + x * (yPlane.bytesPerPixel ?? 1);
        salida[destino++] = yPlane.bytes[pixel];
      }
    }

    // NV21 requiere V y luego U, intercalados.
    final chromaWidth = width ~/ 2;
    final chromaHeight = height ~/ 2;
    for (var y = 0; y < chromaHeight; y++) {
      for (var x = 0; x < chromaWidth; x++) {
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
          size: Size(image.width.toDouble(), image.height.toDouble()),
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
        _ultimoCuadroPose = DateTime.now();
        _framesSinPose = 0;
        _actualizarPosicion(pose);
        if (_entrenando && !_knockout) _detectarMovimiento(pose);
      } else {
        _framesSinPose++;
        if (_framesSinPose >= 4) {
          _ultimaPose = null;
          _actualizarEstado(EstadoPosicion.rojo);
        }
      }
      if (mounted) setState(() {});
    } catch (_) {
      // Los cuadros inválidos se descartan para no interrumpir la cámara.
    } finally {
      _procesando = false;
    }
  }

  PoseLandmark? _punto(Pose pose, PoseLandmarkType tipo) =>
      pose.landmarks[tipo];  double _distancia(Offset a, Offset b) {
    final dx = a.dx - b.dx;
    final dy = a.dy - b.dy;
    return math.sqrt(dx * dx + dy * dy);
  }

  double _distanciaMuñeca(Pose pose, PoseLandmarkType muñeca) {
    final punto = _punto(pose, muñeca);
    final cadera = _punto(pose, PoseLandmarkType.leftHip);
    final hombro = _punto(pose, PoseLandmarkType.leftShoulder);
    if (punto == null || cadera == null || hombro == null) return 0;
    final escala = _distancia(cadera.position, hombro.position);
    if (escala < 1) return 0;
    return _distancia(punto.position, hombro.position) / escala;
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

    final cuerpoVisible = centroCadera.y < _altoImagen * 0.92;

    if (dentroHorizontal && cabezaVisible && cuerpoVisible) {
      _actualizarEstado(EstadoPosicion.verde);
    } else {
      _actualizarEstado(EstadoPosicion.amarillo);
    }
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
      _mensaje = '¡Perfecto! Mantené la posición';
      _temporizadorReintento?.cancel();
      _temporizadorReintento = Timer(
        const Duration(seconds: 3),
        _comprobarInicio,
      );
    }
  }

  void _comprobarInicio() {
    if (!mounted || _entrenando || _estado != EstadoPosicion.verde) return;
    if (_inicioVerde == null) return;
    final tiempo = DateTime.now().difference(_inicioVerde!);
    if (tiempo.inSeconds >= 3) {
      _comenzarEntrenamiento();
    }
  }

  Future<void> _comenzarEntrenamiento() async {
    if (_entrenando || !mounted) return;
    setState(() {
      _entrenando = true;
      _knockout = false;
      _puntos = 0;
      _aciertos = 0;
      _intentos = 0;
      _golpesRecibidos = 0;
      _defensas = 0;
      _indiceMovimiento = _azar.nextInt(_movimientos.length);
      _movimientoActual = _movimientos[_indiceMovimiento].nombre;
      _mensaje = '¡Comienza el entrenamiento!';
    });
    await _hablar('Comienza el entrenamiento. ${_movimientos[_indiceMovimiento].voz}');
    _programarAtaqueRival();
  }

  void _siguienteMovimiento() {
    if (!mounted || !_entrenando || _knockout) return;
    var nuevo = _azar.nextInt(_movimientos.length);
    if (_movimientos.length > 1 && nuevo == _indiceMovimiento) {
      nuevo = (nuevo + 1) % _movimientos.length;
    }
    _indiceMovimiento = nuevo;
    _movimientoActual = _movimientos[nuevo].nombre;
    _mensaje = '¡Bien! Prepará el próximo movimiento';
    _hablar(_movimientos[nuevo].voz);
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

    final muñecaIzq = _punto(pose, PoseLandmarkType.leftWrist);
    final muñecaDer = _punto(pose, PoseLandmarkType.rightWrist);
    final muñecaIzqAntes = _punto(anterior, PoseLandmarkType.leftWrist);
    final muñecaDerAntes = _punto(anterior, PoseLandmarkType.rightWrist);
    final hombroIzq = _punto(pose, PoseLandmarkType.leftShoulder);
    final hombroDer = _punto(pose, PoseLandmarkType.rightShoulder);
    final nariz = _punto(pose, PoseLandmarkType.nose);
    final caderaIzq = _punto(pose, PoseLandmarkType.leftHip);
    final caderaDer = _punto(pose, PoseLandmarkType.rightHip);

    if (muñecaIzq == null ||
        muñecaDer == null ||
        muñecaIzqAntes == null ||
        muñecaDerAntes == null ||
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
      muñecaIzq.position,
      muñecaIzqAntes.position,
    );
    final movDer = _distancia(
      muñecaDer.position,
      muñecaDerAntes.position,
    );

    final guardia =
        _distancia(muñecaIzq.position, nariz.position) < escala * 0.75 &&
        _distancia(muñecaDer.position, nariz.position) < escala * 0.75;

    final jab = movIzq > escala * 0.30 &&
        muñecaIzq.x < hombroIzq.x - escala * 0.20;
    final cross = movDer > escala * 0.30 &&
        muñecaDer.x > hombroDer.x + escala * 0.20;

    final gancho = (movIzq > escala * 0.25 &&
            muñecaIzq.y < hombroIzq.y + escala * 0.40) ||
        (movDer > escala * 0.25 &&
            muñecaDer.y < hombroDer.y + escala * 0.40);

    final uppercut = (movIzq > escala * 0.25 &&
            muñecaIzq.y < muñecaIzqAntes.y - escala * 0.20) ||
        (movDer > escala * 0.25 &&
            muñecaDer.y < muñecaDerAntes.y - escala * 0.20);

    final caderaCentroAntes = _punto(anterior, PoseLandmarkType.leftHip);
    final caderaCentroDerAntes = _punto(anterior, PoseLandmarkType.rightHip);
    final bajada = caderaCentroAntes != null &&
        caderaCentroDerAntes != null &&
        ((caderaIzq.y + caderaDer.y) / 2) >
            ((caderaCentroAntes.y + caderaCentroDerAntes.y) / 2) +
                escala * 0.12;

    final esquiva = movIzq > escala * 0.15 &&
        movDer > escala * 0.15 &&
        (muñecaIzq.y < muñecaIzqAntes.y ||
            muñecaDer.y < muñecaDerAntes.y);

    final desplazamiento = (muñecaIzq.x - muñecaIzqAntes.x).abs() >
            escala * 0.20 ||
        (muñecaDer.x - muñecaDerAntes.x).abs() > escala * 0.20;

    bool correcto = false;
    switch (_movimientos[_indiceMovimiento].nombre) {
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
      case 'AGÁCHATE':
        correcto = bajada;
        break;
      case 'DESPLAZAMIENTO':
        correcto = desplazamiento;
        break;
    }

    if (correcto) {
      _registrarAcierto();
    } else if (jab || cross || gancho || uppercut || guardia ||
        esquiva || bajada || desplazamiento) {
      _registrarIntento();
    }
  }  void _registrarAcierto() {
    if (!mounted || !_entrenando || _knockout) return;
    _ultimoMovimiento = DateTime.now();
    setState(() {
      _puntos += 10;
      _aciertos++;
      _mensaje = '¡Movimiento correcto! +10 puntos';
      _rivalImpactando = true;
    });
    _temporizadorImpacto?.cancel();
    _temporizadorImpacto = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() {
        _rivalImpactando = false;
      });
    });
    _hablar('¡Bien hecho!');
    _siguienteMovimiento();
  }

  void _registrarIntento() {
    if (!mounted || !_entrenando || _knockout) return;
    _ultimoMovimiento = DateTime.now();
    setState(() {
      _intentos++;
      _mensaje = 'Seguí intentando. ¡Vos podés!';
    });
  }

  void _programarAtaqueRival() {
    _temporizadorAtaque?.cancel();
    if (!_entrenando || _knockout) return;

    _temporizadorAtaque = Timer(
      Duration(seconds: 3 + _azar.nextInt(4)),
      () {
        if (!mounted || !_entrenando || _knockout) return;
        setState(() {
          _rivalAtacando = true;
          _mensaje = '¡Defendete! ¡Guardia o esquiva!';
        });
        _hablar('¡Defendete!');
        _temporizadorImpacto?.cancel();
        _temporizadorImpacto = Timer(
          const Duration(milliseconds: 1400),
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
      final muñecaIzq = _punto(pose, PoseLandmarkType.leftWrist);
      final muñecaDer = _punto(pose, PoseLandmarkType.rightWrist);
      final hombroIzq = _punto(pose, PoseLandmarkType.leftShoulder);
      final hombroDer = _punto(pose, PoseLandmarkType.rightShoulder);

      if (nariz != null &&
          muñecaIzq != null &&
          muñecaDer != null &&
          hombroIzq != null &&
          hombroDer != null) {
        final escala = _distancia(
          hombroIzq.position,
          hombroDer.position,
        );
        defendido = _distancia(muñecaIzq.position, nariz.position) <
                escala * 0.75 &&
            _distancia(muñecaDer.position, nariz.position) <
                escala * 0.75;
      }
    }

    setState(() {
      _rivalAtacando = false;
      if (defendido) {
        _defensas++;
        _puntos += 5;
        _mensaje = '¡Buena defensa! +5 puntos';
      } else {
        _golpesRecibidos++;
        _mensaje = '¡Te golpeó! ¡Volvé a la guardia!';
        _rivalImpactando = true;
      }
    });

    if (defendido) {
      _hablar('¡Buena defensa!');
    } else {
      _hablar('¡Te golpeó! Volvé a la guardia');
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
      _mensaje = '¡KNOCKOUT! Entrenamiento finalizado';
    });
    _temporizadorAtaque?.cancel();
    _hablar('Knockout. Entrenamiento finalizado');
  }

  void _reiniciarEntrenamiento() {
    _temporizadorAtaque?.cancel();
    _temporizadorImpacto?.cancel();
    setState(() {
      _entrenando = false;
      _knockout = false;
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
    });
    _hablar('Entrenamiento reiniciado. Ubicate frente a la cámara');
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
    _temporizadorAnimacion?.cancel();
    _camera?.dispose();
    _detector.close();
    _tts.stop();
    super.dispose();
  }

  @override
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
            horizontal: 14,
            vertical: 10,
          ),
          color: Colors.black.withOpacity(0.55),
          child: Row(
            children: [
              const Icon(
                Icons.sports_mma,
                color: Colors.greenAccent,
                size: 28,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'BOXEO LIBRE',
                  style: TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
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
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.60),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _colorEstado(), width: 2),
          ),
          child: Column(
            children: [
              Text(
                _mensaje,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _colorEstado(),
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              if (_entrenando && !_knockout) ...[
                const SizedBox(height: 6),
                Text(
                  'MOVIMIENTO: $_movimientoActual',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ],
          ),
        ),
        const Spacer(),
        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.72),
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
                  _dato('GOLPES', '$_golpesRecibidos/$_maximoGolpes',
                      Colors.redAccent),
                ],
              ),
              const SizedBox(height: 12),
              if (!_entrenando && !_knockout)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _comenzarEntrenamiento,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('COMENZAR ENTRENAMIENTO'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.greenAccent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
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
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              if (_entrenando)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _reiniciarEntrenamiento,
                    icon: const Icon(Icons.stop),
                    label: const Text('FINALIZAR ENTRENAMIENTO'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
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
  }}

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
      RRect.fromRectAndRadius(rect, const Radius.circular(24)),
      paint,
    );

    final puntoPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final radio = entrenando ? 8.0 : 12.0;
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.12),
      radio,
      puntoPaint,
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
      if (landmark == null || landmark.likelihood < 0.25) return null;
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
      if (p != null) {
        canvas.drawCircle(p, 5, articulacion);
      }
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

  RivalPainter({
    required this.atacando,
    required this.impactando,
    required this.knockout,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centroX = size.width * 0.78;
    final baseY = size.height * 0.72;
    final escala = size.width * 0.001;

    final cuerpoPaint = Paint()
      ..color = Colors.redAccent.withOpacity(0.30)
      ..style = PaintingStyle.fill;

    final lineaPaint = Paint()
      ..color = Colors.redAccent.withOpacity(0.65)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final cabeza = Offset(centroX, baseY - 180 * escala);
    final hombroIzq = Offset(centroX - 38 * escala, baseY - 130 * escala);
    final hombroDer = Offset(centroX + 38 * escala, baseY - 130 * escala);
    final caderaIzq = Offset(centroX - 25 * escala, baseY - 50 * escala);
    final caderaDer = Offset(centroX + 25 * escala, baseY - 50 * escala);

    canvas.drawCircle(cabeza, 28 * escala, cuerpoPaint);
    canvas.drawCircle(cabeza, 28 * escala, lineaPaint);

    canvas.drawLine(hombroIzq, hombroDer, lineaPaint);
    canvas.drawLine(hombroIzq, caderaIzq, lineaPaint);
    canvas.drawLine(hombroDer, caderaDer, lineaPaint);
    canvas.drawLine(caderaIzq, caderaDer, lineaPaint);

    final brazoIzq = Offset(
      hombroIzq.dx - 25 * escala,
      hombroIzq.dy + 55 * escala,
    );

    final brazoDer = Offset(
      hombroDer.dx + 25 * escala,
      hombroDer.dy + 55 * escala,
    );

    final puñoIzq = Offset(
      brazoIzq.dx - 20 * escala,
      brazoIzq.dy + 20 * escala,
    );

    final puñoDer = Offset(
      brazoDer.dx + 20 * escala,
      brazoDer.dy + 20 * escala,
    );

    if (atacando) {
      canvas.drawLine(
        hombroDer,
        Offset(centroX - 100 * escala, hombroDer.dy + 20 * escala),
        lineaPaint,
      );
      canvas.drawCircle(
        Offset(centroX - 100 * escala, hombroDer.dy + 20 * escala),
        12 * escala,
        cuerpoPaint,
      );
    } else {
      canvas.drawLine(hombroIzq, brazoIzq, lineaPaint);
      canvas.drawLine(hombroDer, brazoDer, lineaPaint);
      canvas.drawCircle(puñoIzq, 12 * escala, cuerpoPaint);
      canvas.drawCircle(puñoDer, 12 * escala, cuerpoPaint);
    }

    canvas.drawLine(
      caderaIzq,
      Offset(caderaIzq.dx - 15 * escala, baseY),
      lineaPaint,
    );
    canvas.drawLine(
      caderaDer,
      Offset(caderaDer.dx + 15 * escala, baseY),
      lineaPaint,
    );

    if (impactando) {
      final efectoPaint = Paint()
        ..color = Colors.amber.withOpacity(0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4;
      canvas.drawCircle(cabeza, 42 * escala, efectoPaint);
    }

    if (knockout) {
      final textoPainter = TextPainter(
        text: const TextSpan(
          text: 'K.O.',
          style: TextStyle(
            color: Colors.redAccent,
            fontSize: 36,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textoPainter.layout();
      textoPainter.paint(
        canvas,
        Offset(
          centroX - textoPainter.width / 2,
          cabeza.dy - 70 * escala,
        ),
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
