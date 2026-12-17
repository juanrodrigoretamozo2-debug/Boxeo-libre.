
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

  String _mensaje = 'Preparando cámara...';
  String _movimientoActual = 'Ubicate frente a la cámara';

  int _puntos = 0;
  int _aciertos = 0;
  int _intentos = 0;
  int _golpesRecibidos = 0;

  static const int _maximoGolpes = 3;

  EstadoPosicion _estado = EstadoPosicion.rojo;
  DateTime? _inicioVerde;
  DateTime? _ultimoMovimiento;

  Pose? _ultimaPose;

  int _anchoImagen = 1;
  int _altoImagen = 1;
  int _indiceMovimiento = 0;

  Timer? _temporizadorReintento;
  Timer? _temporizadorAtaque;
  Timer? _temporizadorImpacto;
  Timer? _temporizadorAnimacion;

  final List<Movimiento> _movimientos = const [
    Movimiento('JAB', 'Jab'),
    Movimiento('CROSS', 'Cross'),
    Movimiento('GANCHO', 'Gancho'),
    Movimiento('UPPERCUT', 'Uppercut'),
    Movimiento('GUARDIA', 'Guardia'),
    Movimiento('ESQUIVA', 'Esquiva'),
    Movimiento('AGÁCHATE', 'A-gá-cha-te'),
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
      await _tts.setSpeechRate(0.36);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
  }

  Future<void> _hablar(String texto) async {
    try {
      await _tts.stop();
      await _tts.speak(texto);
    } catch (_) {}
  }

  Future<void> _iniciarCamara() async {
    try {
      final camaras = await availableCameras();

      if (camaras.isEmpty) {
        throw Exception('No se encontró cámara');
      }

      CameraDescription elegida = camaras.first;

      for (final camara in camaras) {
        if (camara.lensDirection == CameraLensDirection.front) {
          elegida = camara;
          break;
        }
      }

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

      await _hablar('Ubicate frente a la cámara');
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _iniciando = false;
        _mensaje = 'No se pudo iniciar la cámara';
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

    int destino = 0;

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final pixel = y * yPlane.bytesPerRow +
            x * (yPlane.bytesPerPixel ?? 1);

        salida[destino++] = yPlane.bytes[pixel];
      }
    }

    for (int y = 0; y < height ~/ 2; y++) {
      for (int x = 0; x < width ~/ 2; x++) {
        final pixelU = y * uPlane.bytesPerRow +
            x * (uPlane.bytesPerPixel ?? 1);

        final pixelV = y * vPlane.bytesPerRow +
            x * (vPlane.bytesPerPixel ?? 1);

        salida[destino++] = vPlane.bytes[pixelV];
        salida[destino++] = uPlane.bytes[pixelU];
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

      final gira =
          rotacion == InputImageRotation.rotation90deg ||
          rotacion == InputImageRotation.rotation270deg;

      _anchoImagen = gira ? image.height : image.width;
      _altoImagen = gira ? image.width : image.height;

      final bytes = _convertirANv21(image);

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

      final poses = await _detector.processImage(input);

      if (!mounted) return;

      if (poses.isNotEmpty) {
        final pose = poses.first;
        _ultimaPose = pose;

        _actualizarPosicion(pose);

        if (_entrenando && !_knockout) {
          _detectarMovimiento(pose);
        }
      } else {
        _ultimaPose = null;
        _actualizarEstado(EstadoPosicion.rojo);
      }

      if (mounted) setState(() {});
    } catch (_) {
      // Se ignora el cuadro defectuoso y se continúa.
    } finally {
      _procesando = false;
    }
  }

  PoseLandmark? _punto(Pose pose, PoseLandmarkType tipo) {
    return pose.landmarks[tipo];
  }

  void _actualizarPosicion(Pose pose) {
    final nariz = _punto(pose, PoseLandmarkType.nose);
    final hombroI = _punto(pose, PoseLandmarkType.leftShoulder);
    final hombroD = _punto(pose, PoseLandmarkType.rightShoulder);
    final caderaI = _punto(pose, PoseLandmarkType.leftHip);
    final caderaD = _punto(pose, PoseLandmarkType.rightHip);

    if (nariz == null ||
        hombroI == null ||
        hombroD == null ||
        caderaI == null ||
        caderaD == null) {
      _actualizarEstado(EstadoPosicion.rojo);
      return;
    }

    final puntos = [
      nariz.position,
      hombroI.position,
      hombroD.position,
      caderaI.position,
      caderaD.position,
    ];

    final margenX = _anchoImagen * 0.07;
    final margenY = _altoImagen * 0.04;

    final dentro = puntos.every((p) =>
        p.dx > margenX &&
        p.dx < _anchoImagen - margenX &&
        p.dy > margenY &&
        p.dy < _altoImagen - margenY);

    final anchoHombros = (hombroI.x - hombroD.x).abs();
    final alturaCaderas = (caderaI.y + caderaD.y) / 2;

    final proporcionCorrecta =
        anchoHombros > _anchoImagen * 0.16 &&
        anchoHombros < _anchoImagen * 0.75 &&
        nariz.y < _altoImagen * 0.48 &&
        alturaCaderas > _altoImagen * 0.42;

    if (dentro && proporcionCorrecta) {
      _actualizarEstado(EstadoPosicion.verde);
    } else if (puntos.any((p) =>
        p.dx > 0 &&
        p.dx < _anchoImagen &&
        p.dy > 0 &&
        p.dy < _altoImagen)) {
      _actualizarEstado(EstadoPosicion.amarillo);
    } else {
      _actualizarEstado(EstadoPosicion.rojo);
    }
  }

  void _actualizarEstado(EstadoPosicion nuevo) {
    if (_estado != nuevo) {
      _estado = nuevo;
      _inicioVerde =
          nuevo == EstadoPosicion.verde ? DateTime.now() : null;

      if (mounted) setState(() {});
    }

    if (!_entrenando && !_knockout && nuevo == EstadoPosicion.verde) {
      _inicioVerde ??= DateTime.now();

      final segundos =
          DateTime.now().difference(_inicioVerde!).inSeconds;

      if (segundos >= 3) {
        _comenzarEntrenamiento();
      }
    }
  }

  Future<void> _comenzarEntrenamiento() async {
    if (_entrenando || _knockout || !mounted) return;

    setState(() {
      _entrenando = true;
      _mensaje = '¡Entrenamiento iniciado!';
      _golpesRecibidos = 0;
    });

    await _hablar('¡Comenzamos! Preparado. Mantené la guardia');

    if (!mounted || !_entrenando) return;

    _nuevoMovimiento();
    _programarAtaquesRival();
  }

  void _nuevoMovimiento() {
    if (!_entrenando || _knockout || !mounted) return;

    _temporizadorReintento?.cancel();

    _indiceMovimiento =
        math.Random().nextInt(_movimientos.length);

    final movimiento = _movimientos[_indiceMovimiento];

    setState(() {
      _movimientoActual = movimiento.nombre;
      _mensaje = 'MANTENÉ LA GUARDIA';
      _intentos++;
    });

    _hablar(movimiento.voz);

    _temporizadorReintento = Timer(
      const Duration(seconds: 7),
      _repetirMovimiento,
    );
  }

  void _repetirMovimiento() {
    if (!_entrenando || _knockout || !mounted) return;

    setState(() {
      _mensaje = 'REPETIR MOVIMIENTO';
    });

    _hablar('Repetir movimiento');

    _temporizadorReintento = Timer(
      const Duration(seconds: 4),
      _repetirMovimiento,
    );
  }

  bool _manosCercaDeCara(Pose pose) {
    final nariz = _punto(pose, PoseLandmarkType.nose);
    final hombroI = _punto(pose, PoseLandmarkType.leftShoulder);
    final hombroD = _punto(pose, PoseLandmarkType.rightShoulder);
    final munecaI = _punto(pose, PoseLandmarkType.leftWrist);
    final munecaD = _punto(pose, PoseLandmarkType.rightWrist);

    if (nariz == null ||
        hombroI == null ||
        hombroD == null ||
        munecaI == null ||
        munecaD == null) {
      return false;
    }

    final distanciaI =
        (munecaI.position - nariz.position).distance;
    final distanciaD =
        (munecaD.position - nariz.position).distance;

    final limite = _altoImagen * 0.32;

    final manoIArriba =
        munecaI.y < hombroI.y + _altoImagen * 0.08;
    final manoDArriba =
        munecaD.y < hombroD.y + _altoImagen * 0.08;

    return distanciaI < limite &&
        distanciaD < limite &&
        manoIArriba &&
        manoDArriba;
  }

  bool _guardiaParaGolpear(Pose pose) {
    final nariz = _punto(pose, PoseLandmarkType.nose);
    final hombroI = _punto(pose, PoseLandmarkType.leftShoulder);
    final hombroD = _punto(pose, PoseLandmarkType.rightShoulder);
    final munecaI = _punto(pose, PoseLandmarkType.leftWrist);
    final munecaD = _punto(pose, PoseLandmarkType.rightWrist);

    if (nariz == null ||
        hombroI == null ||
        hombroD == null ||
        munecaI == null ||
        munecaD == null) {
      return false;
    }

    final distanciaI =
        (munecaI.position - nariz.position).distance;
    final distanciaD =
        (munecaD.position - nariz.position).distance;

    final unaManoProtege =
        distanciaI < _altoImagen * 0.32 ||
        distanciaD < _altoImagen * 0.32;

    final ambasArriba =
        munecaI.y < hombroI.y + _altoImagen * 0.16 &&
        munecaD.y < hombroD.y + _altoImagen * 0.16;

    return unaManoProtege && ambasArriba;
  }

  void _detectarMovimiento(Pose pose) {
    if (_knockout || !_entrenando) return;

    final nariz = _punto(pose, PoseLandmarkType.nose);
    final hombroI = _punto(pose, PoseLandmarkType.leftShoulder);
    final hombroD = _punto(pose, PoseLandmarkType.rightShoulder);
    final codoI = _punto(pose, PoseLandmarkType.leftElbow);
    final codoD = _punto(pose, PoseLandmarkType.rightElbow);
    final munecaI = _punto(pose, PoseLandmarkType.leftWrist);
    final munecaD = _punto(pose, PoseLandmarkType.rightWrist);

    if (nariz == null ||
        hombroI == null ||
        hombroD == null ||
        munecaI == null ||
        munecaD == null) {
      return;
    }

    final movimiento = _movimientos[_indiceMovimiento].nombre;

    final guardiaCompleta = _manosCercaDeCara(pose);
    final guardiaDeGolpe = _guardiaParaGolpear(pose);

    final centroHombros = (hombroI.y + hombroD.y) / 2;

    final distanciaManoI =
        (munecaI.position - hombroI.position).distance;
    final distanciaManoD =
        (munecaD.position - hombroD.position).distance;

    final golpeExtendido =
        distanciaManoI > _anchoImagen * 0.19 ||
        distanciaManoD > _anchoImagen * 0.19;

    final cabezaBaja =
        nariz.y > centroHombros + _altoImagen * 0.10;

    final manoArriba =
        munecaI.y < hombroI.y - _altoImagen * 0.10 ||
        munecaD.y < hombroD.y - _altoImagen * 0.10;

    bool detectado = false;

    switch (movimiento) {
      case 'JAB':
      case 'CROSS':
        detectado = guardiaDeGolpe && golpeExtendido;
        break;

      case 'GANCHO':
        detectado = guardiaDeGolpe &&
            golpeExtendido &&
            (codoI != null || codoD != null);
        break;

      case 'UPPERCUT':
        detectado = guardiaDeGolpe && manoArriba;
        break;

      case 'GUARDIA':
        detectado = guardiaCompleta;
        break;

      case 'ESQUIVA':
        detectado = guardiaCompleta && cabezaBaja;
        break;

      case 'AGÁCHATE':
        detectado = guardiaCompleta && cabezaBaja;
        break;
    }

    if (detectado) {
      final ahora = DateTime.now();

      if (_ultimoMovimiento == null ||
          ahora.difference(_ultimoMovimiento!).inMilliseconds > 1100) {
        _ultimoMovimiento = ahora;
        _movimientoCorrecto();
      }
    }
  }

  void _movimientoCorrecto() {
    if (!mounted || !_entrenando || _knockout) return;

    _temporizadorReintento?.cancel();

    setState(() {
      _puntos += 10;
      _aciertos++;
      _mensaje = '+10 PUNTOS';
    });

    _hablar('Muy bien');

    _temporizadorReintento = Timer(
      const Duration(milliseconds: 1100),
      () {
        if (mounted && _entrenando && !_knockout) {
          _nuevoMovimiento();
        }
      },
    );
  }

  void _programarAtaquesRival() {
    _temporizadorAtaque?.cancel();

    _temporizadorAtaque = Timer.periodic(
      const Duration(seconds: 7),
      (_) => _iniciarAtaqueRival(),
    );
  }

  void _iniciarAtaqueRival() {
    if (!mounted ||
        !_entrenando ||
        _knockout ||
        _rivalAtacando) {
      return;
    }

    setState(() {
      _rivalAtacando = true;
      _rivalImpactando = false;
      _mensaje = '¡CUIDÁ TU GUARDIA!';
    });

    _temporizadorImpacto?.cancel();

    _temporizadorImpacto = Timer(
      const Duration(milliseconds: 1000),
      _resolverAtaqueRival,
    );
  }

  void _resolverAtaqueRival() {
    if (!mounted || !_entrenando || _knockout) return;

    final pose = _ultimaPose;
    final bloqueo =
        pose != null && _manosCercaDeCara(pose);

    setState(() {
      _rivalImpactando = true;

      if (bloqueo) {
        _mensaje = '¡GOLPE BLOQUEADO!';
      } else {
        _golpesRecibidos++;
        _puntos = math.max(0, _puntos - 15);
        _mensaje = '-15 PUNTOS';
      }
    });

    if (bloqueo) {
      _hablar('Bien. Bloqueaste el golpe');
    } else {
      _hablar('Golpe recibido');
    }

    if (_golpesRecibidos >= _maximoGolpes) {
      _temporizadorImpacto = Timer(
        const Duration(milliseconds: 500),
        _finalizarPorKnockout,
      );
      return;
    }

    _temporizadorImpacto = Timer(
      const Duration(milliseconds: 700),
      () {
        if (!mounted) return;

        setState(() {
          _rivalAtacando = false;
          _rivalImpactando = false;
          if (_entrenando && !_knockout) {
            _mensaje = 'MANTENÉ LA GUARDIA';
          }
        });
      },
    );
  }

  Future<void> _finalizarPorKnockout() async {
    if (!mounted || _knockout) return;

    _temporizadorAtaque?.cancel();
    _temporizadorImpacto?.cancel();
    _temporizadorReintento?.cancel();

    setState(() {
      _knockout = true;
      _entrenando = false;
      _rivalAtacando = false;
      _rivalImpactando = false;
      _mensaje = 'PERDISTE POR KNOCKOUT';
    });

    await _hablar(
      'Perdiste por knockout. La próxima no bajes la guardia',
    );
  }

  void _reiniciarPartida() {
    _temporizadorAtaque?.cancel();
    _temporizadorImpacto?.cancel();
    _temporizadorReintento?.cancel();

    setState(() {
      _knockout = false;
      _entrenando = false;
      _rivalAtacando = false;
      _rivalImpactando = false;
      _golpesRecibidos = 0;
      _puntos = 0;
      _aciertos = 0;
      _intentos = 0;
      _ultimoMovimiento = null;
      _mensaje = 'Ubicate frente a la cámara';
      _movimientoActual = 'Ubicate frente a la cámara';
    });

    _hablar('Nueva partida. Prepará tu guardia');
  }

  void _detenerEntrenamiento() {
    _temporizadorReintento?.cancel();
    _temporizadorAtaque?.cancel();
    _temporizadorImpacto?.cancel();

    setState(() {
      _entrenando = false;
      _inicioVerde = null;
      _estado = EstadoPosicion.rojo;
      _mensaje = 'Entrenamiento detenido';
      _movimientoActual = 'Ubicate frente a la cámara';
      _rivalAtacando = false;
      _rivalImpactando = false;
    });

    _hablar('Entrenamiento detenido');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _temporizadorAtaque?.cancel();
      _camera?.dispose();
      _camera = null;
    } else if (state == AppLifecycleState.resumed && mounted) {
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

  Color get _colorEstado {
    switch (_estado) {
      case EstadoPosicion.rojo:
        return Colors.redAccent;
      case EstadoPosicion.amarillo:
        return Colors.amber;
      case EstadoPosicion.verde:
        return Colors.greenAccent;
    }
  }

  String get _textoEstado {
    switch (_estado) {
      case EstadoPosicion.rojo:
        return 'BUSCANDO TU POSICIÓN';
      case EstadoPosicion.amarillo:
        return 'AJUSTÁ TU POSICIÓN';
      case EstadoPosicion.verde:
        return _entrenando
            ? 'POSICIÓN CORRECTA'
            : '¡MANTENÉ LA POSICIÓN!';
    }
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
                color: Color(0xFF101722),
              ),

            if (_ultimaPose != null)
              CustomPaint(
                painter: EsqueletoPainter(
                  pose: _ultimaPose!,
                  anchoImagen: _anchoImagen.toDouble(),
                  altoImagen: _altoImagen.toDouble(),
                ),
              ),

            IgnorePointer(
              child: CustomPaint(
                painter: MarcoPainter(color: _colorEstado),
              ),
            ),

            Positioned(
              right: 5,
              top: 100,
              bottom: 110,
              width: 125,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: RivalPainter(
                    atacando: _rivalAtacando,
                    impactando: _rivalImpactando,
                  ),
                ),
              ),
            ),

            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'BOXEO LIBRE',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: Colors.white,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.greenAccent,
                      ),
                    ),
                    child: Text(
                      '$_puntos PTS',
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Positioned(
              top: 65,
              left: 15,
              right: 15,
              child: Column(
                children: [
                  Text(
                    _textoEstado,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _colorEstado,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                      shadows: const [
                        Shadow(
                          color: Colors.black,
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (!_entrenando &&
                      !_knockout &&
                      _estado == EstadoPosicion.verde)
                    const Text(
                      'Mantené la posición durante 3 segundos',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        shadows: [
                          Shadow(
                            color: Colors.black,
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            Positioned(
              left: 15,
              right: 15,
              bottom: 105,
              child: Column(
                children: [
                  Text(
                    _knockout
                        ? 'KNOCKOUT'
                        : (_entrenando
                            ? _movimientoActual
                            : _mensaje),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.w900,
                      color: _knockout
                          ? Colors.redAccent
                          : Colors.white,
                      shadows: const [
                        Shadow(
                          color: Colors.black,
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _mensaje,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: Colors.black,
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'GOLPES RECIBIDOS: $_golpesRecibidos / $_maximoGolpes',
                    style: const TextStyle(
                      color: Colors.orangeAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            Positioned(
              bottom: 15,
              left: 15,
              right: 15,
              child: Row(
                children: [
                  Expanded(
                    child: _dato('ACIERTOS', '$_aciertos'),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _dato('INTENTOS', '$_intentos'),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _knockout
                            ? Colors.orange
                            : (_entrenando
                                ? Colors.redAccent
                                : Colors.green),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 15,
                        ),
                      ),
                      onPressed: _iniciando
                          ? null
                          : (_knockout
                              ? _reiniciarPartida
                              : (_entrenando
                                  ? _detenerEntrenamiento
                                  : (_estado == EstadoPosicion.verde
                                      ? _comenzarEntrenamiento
                                      : null))),
                      child: Text(
                        _knockout
                            ? 'REINICIAR'
                            : (_entrenando
                                ? 'DETENER'
                                : 'ENTRENAR'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (_iniciando)
              const Center(
                child: CircularProgressIndicator(
                  color: Colors.greenAccent,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dato(String titulo, String valor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Text(
            valor,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: Colors.greenAccent,
            ),
          ),
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class MarcoPainter extends CustomPainter {
  final Color color;

  MarcoPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.48),
      width: size.width * 0.76,
      height: size.height * 0.67,
    );

    const esquina = 28.0;

    final path = Path()
      ..moveTo(rect.left, rect.top + esquina)
      ..lineTo(rect.left, rect.top)
      ..lineTo(rect.left + esquina, rect.top)
      ..moveTo(rect.right - esquina, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.top + esquina)
      ..moveTo(rect.left, rect.bottom - esquina)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left + esquina, rect.bottom)
      ..moveTo(rect.right - esquina, rect.bottom)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.right, rect.bottom - esquina);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant MarcoPainter oldDelegate) {
    return oldDelegate.color != color;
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
    final puntos = pose.landmarks;

    final escala = math.max(
      size.width / anchoImagen,
      size.height / altoImagen,
    );

    final imagenAncho = anchoImagen * escala;
    final imagenAlto = altoImagen * escala;

    final desplazamientoX = (size.width - imagenAncho) / 2;
    final desplazamientoY = (size.height - imagenAlto) / 2;

    Offset? punto(PoseLandmarkType tipo) {
      final p = puntos[tipo];
      if (p == null) return null;

      final x = p.x * escala + desplazamientoX;
      final y = p.y * escala + desplazamientoY;

      return Offset(size.width - x, y);
    }

    final conexiones = [
      [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
      [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
      [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
      [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
      [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
      [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
      [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
      [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
    ];

    final linea = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    for (final conexion in conexiones) {
      final a = punto(conexion[0]);
      final b = punto(conexion[1]);

      if (a != null && b != null) {
        canvas.drawLine(a, b, linea);
      }
    }

    final circulo = Paint()..color = Colors.greenAccent;

    for (final tipo in [
      PoseLandmarkType.nose,
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.leftElbow,
      PoseLandmarkType.rightElbow,
      PoseLandmarkType.leftWrist,
      PoseLandmarkType.rightWrist,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.rightHip,
    ]) {
      final p = punto(tipo);
      if (p != null) {
        canvas.drawCircle(p, 4, circulo);
      }
    }
  }

  @override
  bool shouldRepaint(covariant EsqueletoPainter oldDelegate) {
    return true;
  }
}

class RivalPainter extends CustomPainter {
  final bool atacando;
  final bool impactando;

  RivalPainter({
    required this.atacando,
    required this.impactando,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.width * 0.58;
    final desplazamiento = atacando ? -17.0 : 0.0;

    final cuerpo = Paint()
      ..color = const Color(0xFFB7D0E8).withOpacity(0.25);

    final borde = Paint()
      ..color = Colors.white.withOpacity(0.40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final cabeza = Offset(centro, size.height * 0.14);

    canvas.drawCircle(cabeza, 22, cuerpo);
    canvas.drawCircle(cabeza, 22, borde);

    final torso = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(centro, size.height * 0.42),
        width: 48,
        height: 105,
      ),
      const Radius.circular(22),
    );

    canvas.drawRRect(torso, cuerpo);
    canvas.drawRRect(torso, borde);

    final brazo = Paint()
      ..color = const Color(0xFFB7D0E8).withOpacity(0.35)
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round;

    final hombroI = Offset(
      centro - 15,
      size.height * 0.35,
    );

    final hombroD = Offset(
      centro + 15,
      size.height * 0.35,
    );

    final codoI = Offset(
      centro - 32,
      size.height * 0.46,
    );

    final punoI = Offset(
      centro - 42,
      size.height * 0.34,
    );

    final codoD = atacando
        ? Offset(centro - 5, size.height * 0.40)
        : Offset(centro + 32, size.height * 0.46);

    final punoD = atacando
        ? Offset(
            centro - 70 + desplazamiento,
            size.height * 0.42,
          )
        : Offset(
            centro + 42,
            size.height * 0.34,
          );

    canvas.drawLine(hombroI, codoI, brazo);
    canvas.drawLine(codoI, punoI, brazo);

    canvas.drawLine(hombroD, codoD, brazo);
    canvas.drawLine(codoD, punoD, brazo);

    final pierna = Paint()
      ..color = const Color(0xFFB7D0E8).withOpacity(0.30)
      ..strokeWidth = 17
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(centro - 12, size.height * 0.86),
      Offset(centro - 22, size.height * 0.99),
      pierna,
    );

    canvas.drawLine(
      Offset(centro + 12, size.height * 0.86),
      Offset(centro + 22, size.height * 0.99),
      pierna,
    );

    final guante = Paint()
      ..color = atacando
          ? Colors.redAccent.withOpacity(0.85)
          : Colors.lightBlueAccent.withOpacity(0.65);

    canvas.drawCircle(punoI, 11, guante);
    canvas.drawCircle(punoD, 12, guante);

    if (atacando) {
      final lineaAtaque = Paint()
        ..color = Colors.redAccent.withOpacity(0.65)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(centro - 48, size.height * 0.42),
        Offset(centro - 105, size.height * 0.42),
        lineaAtaque,
      );
    }

    if (impactando) {
      final destello = Paint()
        ..color = Colors.orangeAccent.withOpacity(0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4;

      canvas.drawCircle(
        Offset(centro - 85, size.height * 0.43),
        22,
        destello,
      );
    }
  }

  @override
  bool shouldRepaint(covariant RivalPainter oldDelegate) {
    return oldDelegate.atacando != atacando ||
        oldDelegate.impactando != impactando;
  }
}
