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
      title: 'Boxeo Libre',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF080D16),
        colorScheme: const ColorScheme.dark(
          primary: Colors.greenAccent,
          secondary: Colors.amber,
        ),
      ),
      home: const MenuPrincipalPage(),
    );
  }
}

enum ModoJuego { entrenamiento, combate, historia }

class MenuPrincipalPage extends StatefulWidget {
  const MenuPrincipalPage({super.key});

  @override
  State<MenuPrincipalPage> createState() => _MenuPrincipalPageState();
}

class _MenuPrincipalPageState extends State<MenuPrincipalPage> {
  int _nivel = 1;
  int _experiencia = 0;
  int _victorias = 0;
  int _mejorPuntaje = 0;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarProgreso();
  }

  Future<void> _cargarProgreso() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _nivel = p.getInt('bl_nivel') ?? 1;
      _experiencia = p.getInt('bl_xp') ?? 0;
      _victorias = p.getInt('bl_victorias') ?? 0;
      _mejorPuntaje = p.getInt('bl_mejor') ?? 0;
      _cargando = false;
    });
  }

  void _abrirModo(ModoJuego modo) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EntrenamientoPage(
          modo: modo,
          nivel: _nivel,
          alTerminar: _guardarResultado,
        ),
      ),
    ).then((_) => _cargarProgreso());
  }

  Future<void> _guardarResultado(
      int puntos, int aciertos, bool victoria) async {
    final p = await SharedPreferences.getInstance();
    final xpNueva = (p.getInt('bl_xp') ?? 0) + aciertos * 10;
    var nivelNuevo = p.getInt('bl_nivel') ?? 1;
    while (xpNueva >= nivelNuevo * 100 && nivelNuevo < 20) {
      nivelNuevo++;
    }
    await p.setInt('bl_xp', xpNueva);
    await p.setInt('bl_nivel', nivelNuevo);
    await p.setInt(
        'bl_mejor', math.max(p.getInt('bl_mejor') ?? 0, puntos));
    if (victoria) {
      await p.setInt(
          'bl_victorias', (p.getInt('bl_victorias') ?? 0) + 1);
    }
    if (!mounted) return;
    setState(() {
      _nivel = nivelNuevo;
      _experiencia = xpNueva;
      _mejorPuntaje = math.max(_mejorPuntaje, puntos);
      if (victoria) _victorias++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final xpParaNivel = _nivel * 100;
    return Scaffold(
      body: SafeArea(
        child: _cargando
            ? const Center(
                child: CircularProgressIndicator(
                    color: Colors.greenAccent))
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 12),
                  const Icon(Icons.sports_mma,
                      size: 78, color: Colors.greenAccent),
                  const Text(
                    'BOXEO LIBRE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Entrená. Defendete. Superate.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    color: const Color(0xFF142131),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('NIVEL $_nivel',
                              style: const TextStyle(
                                  color: Colors.greenAccent,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: (_experiencia % xpParaNivel) /
                                xpParaNivel,
                            color: Colors.greenAccent,
                            backgroundColor: Colors.white12,
                          ),
                          const SizedBox(height: 6),
                          Text(
                              '$_experiencia XP  •  ${xpParaNivel - (_experiencia % xpParaNivel)} XP para el próximo nivel'),
                          const SizedBox(height: 12),
                          Text(
                            'Victorias: $_victorias    Mejor puntaje: $_mejorPuntaje',
                            style: const TextStyle(
                                color: Colors.amberAccent),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _modoCard(
                    'ENTRENAMIENTO',
                    'Practicá movimientos y guardia sin límite de rondas.',
                    Icons.fitness_center,
                    Colors.greenAccent,
                    () => _abrirModo(ModoJuego.entrenamiento),
                  ),
                  _modoCard(
                    'COMBATE',
                    'Enfrentá al rival. Cuanto más alto tu nivel, más rápido atacará.',
                    Icons.sports_mma,
                    Colors.orangeAccent,
                    () => _abrirModo(ModoJuego.combate),
                  ),
                  _modoCard(
                    'HISTORIA',
                    'Superá desafíos por etapas y ganá experiencia para avanzar.',
                    Icons.emoji_events,
                    Colors.amber,
                    () => _abrirModo(ModoJuego.historia),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'La detección de movimientos es aproximada y sirve como práctica, no como evaluación profesional de técnica.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white54, fontSize: 11),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _modoCard(String titulo, String descripcion, IconData icono,
      Color color, VoidCallback accion) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        color: const Color(0xFF142131),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          leading: Icon(icono, color: color, size: 35),
          title: Text(
            titulo,
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 18),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(descripcion),
          ),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: accion,
        ),
      ),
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
  final ModoJuego modo;
  final int nivel;
  final Future<void> Function(int puntos, int aciertos, bool victoria)
      alTerminar;

  const EntrenamientoPage({
    super.key,
    this.modo = ModoJuego.entrenamiento,
    this.nivel = 1,
    required this.alTerminar,
  });

  @override
  State<EntrenamientoPage> createState() =>
      _EntrenamientoPageState();
}

class _EntrenamientoPageState extends State<EntrenamientoPage>
    with WidgetsBindingObserver {
  CameraController? _camera;
  late final PoseDetector _detector;
  final FlutterTts _tts = FlutterTts();

  bool _iniciando = true,
      _procesando = false,
      _entrenando = false;
  bool _rivalAtacando = false,
      _rivalImpactando = false,
      _knockout = false;
  bool _finalizado = false;

  String _mensaje = 'Preparando cámara...';
  String _movimientoActual = 'Ubicate frente a la cámara';

  int _puntos = 0,
      _aciertos = 0,
      _intentos = 0,
      _golpesRecibidos = 0;
  int _ronda = 1;

  static const int _maximoGolpes = 3;
  EstadoPosicion _estado = EstadoPosicion.rojo;

  DateTime? _inicioVerde, _ultimoMovimiento;
  Pose? _ultimaPose;

  int _anchoImagen = 1,
      _altoImagen = 1,
      _indiceMovimiento = 0;

  Timer? _temporizadorReintento,
      _temporizadorAtaque,
      _temporizadorImpacto;

  final List<Movimiento> _movimientos = const [
    Movimiento('JAB', 'Jab'),
    Movimiento('CROSS', 'Cross'),
    Movimiento('GANCHO', 'Gancho'),
    Movimiento('UPPERCUT', 'Uppercut'),
    Movimiento('GUARDIA', 'Guardia'),
    Movimiento('ESQUIVA', 'Esquiva'),
    Movimiento('AGÁCHATE', 'A-gá-cha-te'),
  ];

  String get _nombreModo {
    switch (widget.modo) {
      case ModoJuego.entrenamiento:
        return 'ENTRENAMIENTO';
      case ModoJuego.combate:
        return 'COMBATE';
      case ModoJuego.historia:
        return 'HISTORIA';
    }
  }

  int get _objetivo {
    if (widget.modo == ModoJuego.historia) return 5 + widget.nivel;    if (widget.modo == ModoJuego.combate) return 8 + widget.nivel;
    return 0;
  }

  int get _intervaloAtaque {
    return math.max(4, 8 - (widget.nivel ~/ 2));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _detector = PoseDetector(options: PoseDetectorOptions(mode: PoseDetectionMode.stream));
    _configurarVoz();
    _iniciarCamara();
  }

  Future<void> _configurarVoz() async {
    try {
      await _tts.setLanguage('es-ES');
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
  }

  Future<void> _hablar(String texto) async {
    try { await _tts.stop(); await _tts.speak(texto); } catch (_) {}
  }

  Future<void> _iniciarCamara() async {
    try {
      final camaras = await availableCameras();
      if (camaras.isEmpty) throw Exception('No se encontró cámara');
      CameraDescription elegida = camaras.first;
      for (final c in camaras) {
        if (c.lensDirection == CameraLensDirection.front) { elegida = c; break; }
      }
      final controller = CameraController(elegida, ResolutionPreset.medium,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.yuv420);
      await controller.initialize();
      if (!mounted) { await controller.dispose(); return; }
      _camera = controller;
      await controller.startImageStream(_analizarImagen);
      if (!mounted) return;
      setState(() { _iniciando = false; _mensaje = 'Ubicate dentro del marco'; });
      await _hablar('Modo $_nombreModo. Ubicate frente a la cámara');
    } catch (_) {
      if (!mounted) return;
      setState(() { _iniciando = false; _mensaje = 'No se pudo iniciar la cámara'; });
    }
  }

  Uint8List _convertirANv21(CameraImage image) {
    final w = image.width, h = image.height;
    final out = Uint8List(w * h + (w * h ~/ 2));
    final yPlane = image.planes[0], uPlane = image.planes[1], vPlane = image.planes[2];
    int d = 0;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final i = y * yPlane.bytesPerRow + x * (yPlane.bytesPerPixel ?? 1);
        out[d++] = yPlane.bytes[i];
      }
    }
    for (int y = 0; y < h ~/ 2; y++) {
      for (int x = 0; x < w ~/ 2; x++) {
        final u = y * uPlane.bytesPerRow + x * (uPlane.bytesPerPixel ?? 1);
        final v = y * vPlane.bytesPerRow + x * (vPlane.bytesPerPixel ?? 1);
        out[d++] = vPlane.bytes[v]; out[d++] = uPlane.bytes[u];
      }
    }
    return out;
  }

  Future<void> _analizarImagen(CameraImage image) async {
    if (_procesando || !mounted || _camera == null) return;
    _procesando = true;
    try {
      final rot = InputImageRotationValue.fromRawValue(_camera!.description.sensorOrientation) ?? InputImageRotation.rotation0deg;
      final gira = rot == InputImageRotation.rotation90deg || rot == InputImageRotation.rotation270deg;
      _anchoImagen = gira ? image.height : image.width;
      _altoImagen = gira ? image.width : image.height;
      final input = InputImage.fromBytes(bytes: _convertirANv21(image),
        metadata: InputImageMetadata(size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rot, format: InputImageFormat.nv21, bytesPerRow: image.width));
      final poses = await _detector.processImage(input);
      if (!mounted) return;
      if (poses.isNotEmpty) {
        _ultimaPose = poses.first;
        _actualizarPosicion(poses.first);
        if (_entrenando && !_knockout) _detectarMovimiento(poses.first);
      } else {
        _ultimaPose = null; _actualizarEstado(EstadoPosicion.rojo);
      }
      if (mounted) setState(() {});
    } catch (_) {
    } finally { _procesando = false; }
  }

  PoseLandmark? _punto(Pose pose, PoseLandmarkType tipo) => pose.landmarks[tipo];

  void _actualizarPosicion(Pose pose) {
    final nariz = _punto(pose, PoseLandmarkType.nose);
    final hi = _punto(pose, PoseLandmarkType.leftShoulder), hd = _punto(pose, PoseLandmarkType.rightShoulder);
    final ci = _punto(pose, PoseLandmarkType.leftHip), cd = _punto(pose, PoseLandmarkType.rightHip);
    if (nariz == null || hi == null || hd == null || ci == null || cd == null) { _actualizarEstado(EstadoPosicion.rojo); return; }
    final pts = [nariz.position, hi.position, hd.position, ci.position, cd.position];
    final mx = _anchoImagen * .07, my = _altoImagen * .04;
    final dentro = pts.every((p) => p.dx > mx && p.dx < _anchoImagen - mx && p.dy > my && p.dy < _altoImagen - my);
    final ancho = (hi.x - hd.x).abs(), cadera = (ci.y + cd.y) / 2;
    final bien = ancho > _anchoImagen * .16 && ancho < _anchoImagen * .75 && nariz.y < _altoImagen * .48 && cadera > _altoImagen * .42;
    if (dentro && bien) _actualizarEstado(EstadoPosicion.verde);
    else if (pts.any((p) => p.dx > 0 && p.dx < _anchoImagen && p.dy > 0 && p.dy < _altoImagen)) _actualizarEstado(EstadoPosicion.amarillo);
    else _actualizarEstado(EstadoPosicion.rojo);
  }

  void _actualizarEstado(EstadoPosicion nuevo) {
    if (_estado != nuevo) {
      _estado = nuevo; _inicioVerde = nuevo == EstadoPosicion.verde ? DateTime.now() : null;
      if (mounted) setState(() {});
    }
    if (!_entrenando && !_knockout && nuevo == EstadoPosicion.verde) {
      _inicioVerde ??= DateTime.now();
      if (DateTime.now().difference(_inicioVerde!).inSeconds >= 3) _comenzarEntrenamiento();
    }
  }

  Future<void> _comenzarEntrenamiento() async {
    if (_entrenando || _knockout || !mounted) return;
    setState(() { _entrenando = true; _mensaje = '¡Entrenamiento iniciado!'; _golpesRecibidos = 0; });
    await _hablar('Comenzamos. Preparado. Mantené la guardia');
    if (!mounted || !_entrenando) return;
    _nuevoMovimiento(); _programarAtaquesRival();
  }

  void _nuevoMovimiento() {
    if (!_entrenando || _knockout || !mounted) return;
    _temporizadorReintento?.cancel();
    _indiceMovimiento = math.Random().nextInt(_movimientos.length);
    final m = _movimientos[_indiceMovimiento];
    setState(() { _movimientoActual = m.nombre; _mensaje = 'MANTENÉ LA GUARDIA'; _intentos++; });
    _hablar(m.voz);
    _temporizadorReintento = Timer(const Duration(seconds: 7), _repetirMovimiento);
  }

  void _repetirMovimiento() {
    if (!_entrenando || _knockout || !mounted) return;
    setState(() { _mensaje = 'REPETIR MOVIMIENTO'; });
    _hablar('Repetir movimiento');
    _temporizadorReintento = Timer(const Duration(seconds: 4), _repetirMovimiento);
  }

  bool _manosCercaDeCara(Pose p) {
    final n = _punto(p, PoseLandmarkType.nose), hi = _punto(p, PoseLandmarkType.leftShoulder), hd = _punto(p, PoseLandmarkType.rightShoulder);
    final mi = _punto(p, PoseLandmarkType.leftWrist), md = _punto(p, PoseLandmarkType.rightWrist);
    if (n == null || hi == null || hd == null || mi == null || md == null) return false;
    return (mi.position - n.position).distance < _altoImagen * .32 &&
        (md.position - n.position).distance < _altoImagen * .32 &&
        mi.y < hi.y + _altoImagen * .08 && md.y < hd.y + _altoImagen * .08;
  }  bool _guardiaParaGolpear(Pose p) {
    final n = _punto(p, PoseLandmarkType.nose), hi = _punto(p, PoseLandmarkType.leftShoulder), hd = _punto(p, PoseLandmarkType.rightShoulder);
    final mi = _punto(p, PoseLandmarkType.leftWrist), md = _punto(p, PoseLandmarkType.rightWrist);
    if (n == null || hi == null || hd == null || mi == null || md == null) return false;
    final una = (mi.position - n.position).distance < _altoImagen * .32 || (md.position - n.position).distance < _altoImagen * .32;
    return una && mi.y < hi.y + _altoImagen * .16 && md.y < hd.y + _altoImagen * .16;
  }

  void _detectarMovimiento(Pose p) {
    if (_knockout || !_entrenando) return;
    final n = _punto(p, PoseLandmarkType.nose), hi = _punto(p, PoseLandmarkType.leftShoulder), hd = _punto(p, PoseLandmarkType.rightShoulder);
    final ci = _punto(p, PoseLandmarkType.leftElbow), cd = _punto(p, PoseLandmarkType.rightElbow);
    final mi = _punto(p, PoseLandmarkType.leftWrist), md = _punto(p, PoseLandmarkType.rightWrist);
    if (n == null || hi == null || hd == null || mi == null || md == null) return;
    final mov = _movimientos[_indiceMovimiento].nombre;
    final guardia = _manosCercaDeCara(p), guardiaGolpe = _guardiaParaGolpear(p);
    final centro = (hi.y + hd.y) / 2;
    final extendido = (mi.position - hi.position).distance > _anchoImagen * .19 || (md.position - hd.position).distance > _anchoImagen * .19;
    final cabezaBaja = n.y > centro + _altoImagen * .045;
    final manoArriba = mi.y < hi.y - _altoImagen * .10 || md.y < hd.y - _altoImagen * .10;
    bool ok = false;
    switch (mov) {
      case 'JAB': case 'CROSS': ok = guardiaGolpe && extendido; break;
      case 'GANCHO': ok = guardiaGolpe && extendido && (ci != null || cd != null); break;
      case 'UPPERCUT': ok = guardiaGolpe && manoArriba; break;
      case 'GUARDIA': ok = guardia; break;
      case 'ESQUIVA': ok = guardia && (n.x - (hi.x + hd.x) / 2).abs() > _anchoImagen * .045; break;
      case 'AGÁCHATE': ok = cabezaBaja; break;
    }
    if (ok) {
      final now = DateTime.now();
      if (_ultimoMovimiento == null || now.difference(_ultimoMovimiento!).inMilliseconds > 1100) {
        _ultimoMovimiento = now; _movimientoCorrecto();
      }
    }
  }

  void _movimientoCorrecto() {
    if (!mounted || !_entrenando || _knockout) return;
    _temporizadorReintento?.cancel();
    setState(() { _puntos += 10; _aciertos++; _mensaje = '+10 PUNTOS'; });
    _hablar('Muy bien');
    if (_objetivo > 0 && _aciertos >= _objetivo) {
      _temporizadorReintento = Timer(const Duration(milliseconds: 900), _ganarEtapa);
    } else {
      _temporizadorReintento = Timer(const Duration(milliseconds: 1100), () {
        if (mounted && _entrenando && !_knockout) _nuevoMovimiento();
      });
    }
  }

  void _programarAtaquesRival() {
    _temporizadorAtaque?.cancel();
    _temporizadorAtaque = Timer.periodic(Duration(seconds: _intervaloAtaque), (_) => _iniciarAtaqueRival());
  }

  void _iniciarAtaqueRival() {
    if (!mounted || !_entrenando || _knockout || _rivalAtacando) return;
    setState(() { _rivalAtacando = true; _rivalImpactando = false; _mensaje = '¡CUIDÁ TU GUARDIA!'; });
    _temporizadorImpacto?.cancel();
    _temporizadorImpacto = Timer(const Duration(milliseconds: 1000), _resolverAtaqueRival);
  }

  void _resolverAtaqueRival() {
    if (!mounted || !_entrenando || _knockout) return;
    final bloqueo = _ultimaPose != null && _manosCercaDeCara(_ultimaPose!);
    setState(() {
      _rivalImpactando = true;
      if (bloqueo) _mensaje = '¡GOLPE BLOQUEADO!';
      else { _golpesRecibidos++; _puntos = math.max(0, _puntos - 15); _mensaje = '-15 PUNTOS'; }
    });
    _hablar(bloqueo ? 'Bien. Bloqueaste el golpe' : 'Golpe recibido');
    if (_golpesRecibidos >= _maximoGolpes) {
      _temporizadorImpacto = Timer(const Duration(milliseconds: 500), _finalizarPorKnockout); return;
    }
    _temporizadorImpacto = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() { _rivalAtacando = false; _rivalImpactando = false; if (_entrenando && !_knockout) _mensaje = 'MANTENÉ LA GUARDIA'; });
    });
  }

  Future<void> _ganarEtapa() async {
    if (_finalizado || !mounted) return;
    _finalizado = true; _temporizadorAtaque?.cancel(); _temporizadorReintento?.cancel(); _temporizadorImpacto?.cancel();
    setState(() { _entrenando = false; _rivalAtacando = false; _rivalImpactando = false; _mensaje = '¡DESAFÍO SUPERADO!'; });
    await _hablar('Desafío superado. Ganaste experiencia');
    await widget.alTerminar(_puntos, _aciertos, true);
    if (!mounted) return;
    await showDialog<void>(context: context, barrierDismissible: false, builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFF142131),
      title: const Text('¡VICTORIA!', textAlign: TextAlign.center, style: TextStyle(color: Colors.greenAccent)),
      content: Text('Modo $_nombreModo\\nNivel ${widget.nivel}\\nPuntos: $_puntos\\nExperiencia ganada: ${_aciertos * 10} XP', textAlign: TextAlign.center),
      actions: [TextButton(onPressed: () { Navigator.pop(context); Navigator.pop(context); }, child: const Text('VOLVER AL MENÚ'))],
    ));
  }

  Future<void> _finalizarPorKnockout() async {
    if (!mounted || _knockout) return;
    _temporizadorAtaque?.cancel(); _temporizadorImpacto?.cancel(); _temporizadorReintento?.cancel();
    setState(() { _knockout = true; _entrenando = false; _rivalAtacando = false; _rivalImpactando = false; _mensaje = 'PERDISTE POR KNOCKOUT'; });
    await _hablar('Perdiste por knockout. La próxima no bajes la guardia');
    if (!_finalizado) { _finalizado = true; await widget.alTerminar(_puntos, _aciertos, false); }
  }

  void _reiniciarPartida() {
    _temporizadorAtaque?.cancel(); _temporizadorImpacto?.cancel(); _temporizadorReintento?.cancel();
    setState(() { _knockout = false; _finalizado = false; _entrenando = false; _rivalAtacando = false; _rivalImpactando = false; _golpesRecibidos = 0; _puntos = 0; _aciertos = 0; _intentos = 0; _ultimoMovimiento = null; _mensaje = 'Ubicate frente a la cámara'; _movimientoActual = 'Ubicate frente a la cámara'; });
    _hablar('Nueva partida. Prepará tu guardia');
  }

  void _detenerEntrenamiento() {
    _temporizadorReintento?.cancel(); _temporizadorAtaque?.cancel(); _temporizadorImpacto?.cancel();
    setState(() { _entrenando = false; _inicioVerde = null; _estado = EstadoPosicion.rojo; _mensaje = 'Entrenamiento detenido'; _movimientoActual = 'Ubicate frente a la cámara'; _rivalAtacando = false; _rivalImpactando = false; });
    _hablar('Entrenamiento detenido');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _temporizadorAtaque?.cancel(); _camera?.dispose(); _camera = null;
    } else if (state == AppLifecycleState.resumed && mounted) _iniciarCamara();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _temporizadorReintento?.cancel(); _temporizadorAtaque?.cancel(); _temporizadorImpacto?.cancel();
    _camera?.dispose(); _detector.close(); _tts.stop(); super.dispose();
  }

  Color get _colorEstado => _estado == EstadoPosicion.rojo ? Colors.redAccent : (_estado == EstadoPosicion.amarillo ? Colors.amber : Colors.greenAccent);
  String get _textoEstado => _estado == EstadoPosicion.rojo ? 'BUSCANDO TU POSICIÓN' : (_estado == EstadoPosicion.amarillo ? 'AJUSTÁ TU POSICIÓN' : (_entrenando ? 'POSICIÓN CORRECTA' : '¡MANTENÉ LA POSICIÓN!'));

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return Scaffold(
      body: SafeArea(child: Stack(fit: StackFit.expand, children: [
        if (camera != null && camera.value.isInitialized) CameraPreview(camera) else const ColoredBox(color: Color(0xFF101722)),
        if (_ultimaPose != null) CustomPaint(painter: EsqueletoPainter(pose: _ultimaPose!, anchoImagen: _anchoImagen.toDouble(), altoImagen: _altoImagen.toDouble())),
        IgnorePointer(child: CustomPaint(painter: MarcoPainter(color: _colorEstado))),
        Positioned(right: 0, top: 72, bottom: 100, width: 205, child: IgnorePointer(child: CustomPaint(painter: RivalPainter(atacando: _rivalAtacando, impactando: _rivalImpactando)))),
        Positioned(top: 12, left: 12, right: 12, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('BOXEO LIBRE • $_nombreModo', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
          Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8), decoration: BoxDecoration(color: Colors.black.withOpacity(.75), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.greenAccent)), child: Text('$_puntos PTS', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 17))),
        ])),
        Positioned(top: 65, left: 15, right: 15, child: Column(children: [
          Text(_textoEstado, textAlign: TextAlign.center, style: TextStyle(color: _colorEstado, fontWeight: FontWeight.w900, fontSize: 17, shadows: const [Shadow(color: Colors.black, blurRadius: 8)])),
          const SizedBox(height: 5),
          if (!_entrenando && !_knockout && _estado == EstadoPosicion.verde) const Text('Mantené la posición durante 3 segundos', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, shadows: [Shadow(color: Colors.black, blurRadius: 6)])),
          if (_objetivo > 0) Text('DESAFÍO: $_aciertos / $_objetivo movimientos', style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold)),
        ])),
        if (_entrenando && !_knockout) Positioned(left: 20, right: 20, bottom: 205, child: _guiaMovimiento(_movimientoActual)),
        Positioned(left: 15, right: 15, bottom: 105, child: Column(children: [
          Text(_knockout ? 'KNOCKOUT' : (_entrenando ? _movimientoActual : _mensaje), textAlign: TextAlign.center, style: TextStyle(fontSize: 29, fontWeight: FontWeight.w900, color: _knockout ? Colors.redAccent : Colors.white, shadows: const [Shadow(color: Colors.black, blurRadius: 10)])),
          const SizedBox(height: 7), Text(_mensaje, textAlign: TextAlign.center, style: const TextStyle(color: Colors.greenAccent, fontSize: 16, fontWeight: FontWeight.bold, shadows: [Shadow(color: Colors.black, blurRadius: 8)])),
          const SizedBox(height: 5), Text('GOLPES RECIBIDOS: $_golpesRecibidos / $_maximoGolpes', style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 13)),
        ])),
        Positioned(bottom: 15, left: 15, right: 15, child: Row(children: [
          Expanded(child: _dato('ACIERTOS', '$_aciertos')), const SizedBox(width: 6), Expanded(child: _dato('INTENTOS', '$_intentos')), const SizedBox(width: 6),
          Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: _knockout ? Colors.orange : (_entrenando ? Colors.redAccent : Colors.green), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15)),
            onPressed: _iniciando ? null : (_knockout ? _reiniciarPartida : (_entrenando ? _detenerEntrenamiento : (_estado == EstadoPosicion.verde ? _comenzarEntrenamiento : null))),
            child: Text(_knockout ? 'REINICIAR' : (_entrenando ? 'DETENER' : 'ENTRENAR'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))),
        ])),
        Positioned(left: 8, top: 8, child: IconButton(onPressed: () { _detenerEntrenamiento(); Navigator.pop(context); }, icon: const Icon(Icons.arrow_back, color: Colors.white))),
        if (_iniciando) const Center(child: CircularProgressIndicator(color: Colors.greenAccent)),
      ])),
    );
  }


  Widget _guiaMovimiento(String movimiento) {
    IconData icono = Icons.arrow_forward;
    String guia = 'Extendé el brazo hacia adelante y volvé a la guardia';
    switch (movimiento) {
      case 'JAB':
        icono = Icons.arrow_forward;
        guia = 'JAB: brazo delantero recto hacia el rival. ¡Volvé a la guardia!';
        break;
      case 'CROSS':
        icono = Icons.trending_up;
        guia = 'CROSS: girá un poco el torso y lanzá el puño trasero en línea recta';
        break;
      case 'GANCHO':
        icono = Icons.turn_right;
        guia = 'GANCHO: codo flexionado, puño en un recorrido lateral y curvo';
        break;
      case 'UPPERCUT':
        icono = Icons.arrow_upward;
        guia = 'UPPERCUT: flexioná un poco el brazo y subí el puño desde abajo';
        break;
      case 'GUARDIA':
        icono = Icons.shield;
        guia = 'GUARDIA: levantá ambas manos cerca de las mejillas y protegé la cara';
        break;
      case 'ESQUIVA':
        icono = Icons.swap_horiz;
        guia = 'ESQUIVA: mové suavemente el torso hacia un costado, sin perder equilibrio';
        break;      case 'AGÁCHATE':
        icono = Icons.keyboard_arrow_down;
        guia = 'AGACHATE: bajá apenas el cuerpo flexionando un poco las rodillas';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: Colors.black.withOpacity(.78), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.amberAccent, width: 1.5)),
      child: Row(children: [
        Icon(icono, color: Colors.amberAccent, size: 36),
        const SizedBox(width: 10),
        Expanded(child: Text(guia, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
      ]),
    );
  }

  Widget _dato(String titulo, String valor) => Container(
    padding: const EdgeInsets.symmetric(vertical: 11),
    decoration: BoxDecoration(color: Colors.black.withOpacity(.72), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
    child: Column(children: [Text(valor, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: Colors.greenAccent)), Text(titulo, style: const TextStyle(fontSize: 10, color: Colors.white))]),
  );
}

class MarcoPainter extends CustomPainter {
  final Color color;
  MarcoPainter({required this.color});
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 4;
    final rect = Rect.fromCenter(center: Offset(size.width / 2, size.height * .48), width: size.width * .76, height: size.height * .67);
    const c = 28.0;
    final path = Path()..moveTo(rect.left, rect.top + c)..lineTo(rect.left, rect.top)..lineTo(rect.left + c, rect.top)
      ..moveTo(rect.right - c, rect.top)..lineTo(rect.right, rect.top)..lineTo(rect.right, rect.top + c)
      ..moveTo(rect.left, rect.bottom - c)..lineTo(rect.left, rect.bottom)..lineTo(rect.left + c, rect.bottom)
      ..moveTo(rect.right - c, rect.bottom)..lineTo(rect.right, rect.bottom)..lineTo(rect.right, rect.bottom - c);
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(covariant MarcoPainter oldDelegate) => oldDelegate.color != color;
}

class EsqueletoPainter extends CustomPainter {
  final Pose pose; final double anchoImagen, altoImagen;
  EsqueletoPainter({required this.pose, required this.anchoImagen, required this.altoImagen});
  @override
  void paint(Canvas canvas, Size size) {
    final puntos = pose.landmarks;
    final escala = math.max(size.width / anchoImagen, size.height / altoImagen);
    final iw = anchoImagen * escala, ih = altoImagen * escala;
    final dx = (size.width - iw) / 2, dy = (size.height - ih) / 2;
    Offset? punto(PoseLandmarkType t) {
      final p = puntos[t]; if (p == null) return null;
      return Offset(size.width - (p.x * escala + dx), p.y * escala + dy);
    }
    final conexiones = [
      [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
      [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow], [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
      [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow], [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
      [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip], [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
      [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
      [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee], [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
      [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee], [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
      [PoseLandmarkType.leftAnkle, PoseLandmarkType.leftHeel], [PoseLandmarkType.leftHeel, PoseLandmarkType.leftFootIndex],
      [PoseLandmarkType.rightAnkle, PoseLandmarkType.rightHeel], [PoseLandmarkType.rightHeel, PoseLandmarkType.rightFootIndex],
    ];
    final linea = Paint()..color = Colors.greenAccent..strokeWidth = 4..strokeCap = StrokeCap.round;
    for (final con in conexiones) { final a = punto(con[0]), b = punto(con[1]); if (a != null && b != null) canvas.drawLine(a, b, linea); }
    final circulo = Paint()..color = Colors.greenAccent;
    for (final t in [PoseLandmarkType.nose, PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder, PoseLandmarkType.leftElbow, PoseLandmarkType.rightElbow, PoseLandmarkType.leftWrist, PoseLandmarkType.rightWrist, PoseLandmarkType.leftHip, PoseLandmarkType.rightHip, PoseLandmarkType.leftKnee,
      PoseLandmarkType.rightKnee, PoseLandmarkType.leftAnkle, PoseLandmarkType.rightAnkle,
      PoseLandmarkType.leftHeel, PoseLandmarkType.rightHeel, PoseLandmarkType.leftFootIndex,
      PoseLandmarkType.rightFootIndex]) {
      final p = punto(t); if (p != null) canvas.drawCircle(p, 5, circulo);
    }
  }
  @override
  bool shouldRepaint(covariant EsqueletoPainter oldDelegate) => true;
}

class RivalPainter extends CustomPainter {
  final bool atacando, impactando;
  RivalPainter({required this.atacando, required this.impactando});

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / 190, size.height / 440);
    final x = size.width * .53;
    final headY = size.height * .16;
    final skin = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFD2A4), Color(0xFFB8734D), Color(0xFF75432D)],
      ).createShader(Rect.fromLTWH(x - 50 * s, headY - 35 * s, 100 * s, 80 * s));
    final dark = Paint()..color = const Color(0xFF17191F);
    final shorts = Paint()..shader = const LinearGradient(
      colors: [Color(0xFF202A3A), Color(0xFF090D16)],
    ).createShader(Rect.fromLTWH(x - 45 * s, size.height * .61, 90 * s, 120 * s));
    final outline = Paint()..color = Colors.white.withOpacity(.35)
      ..style = PaintingStyle.stroke..strokeWidth = 2 * s;
    final shadow = Paint()..color = Colors.black.withOpacity(.55);

    canvas.drawOval(Rect.fromCenter(
      center: Offset(x, size.height * .96), width: 150 * s, height: 22 * s), shadow);

    final leg = Paint()..color = const Color(0xFF9C6245)
      ..strokeWidth = 24 * s..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x - 20 * s, size.height * .72),
      Offset(x - 31 * s, size.height * .90), leg);
    canvas.drawLine(Offset(x + 20 * s, size.height * .72),
      Offset(x + 31 * s, size.height * .90), leg);
    canvas.drawRRect(RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, size.height * .68),
        width: 90 * s, height: 85 * s), Radius.circular(15 * s)), shorts);
    canvas.drawLine(Offset(x, size.height * .64),
      Offset(x, size.height * .72), outline);
    final foot = Paint()..color = const Color(0xFF17191F)
      ..strokeWidth = 15 * s..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x - 31 * s, size.height * .90),
      Offset(x - 5 * s, size.height * .92), foot);
    canvas.drawLine(Offset(x + 31 * s, size.height * .90),
      Offset(x + 58 * s, size.height * .92), foot);

    final chest = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, size.height * .47),
        width: 105 * s, height: 160 * s), Radius.circular(38 * s));
    canvas.drawRRect(chest, skin);
    canvas.drawRRect(chest, outline);
    canvas.drawOval(Rect.fromCenter(
      center: Offset(x - 30 * s, size.height * .40), width: 40 * s, height: 30 * s), skin);
    canvas.drawOval(Rect.fromCenter(
      center: Offset(x + 30 * s, size.height * .40), width: 40 * s, height: 30 * s), skin);

    canvas.drawRRect(RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, headY + 28 * s),
        width: 34 * s, height: 42 * s), Radius.circular(12 * s)), skin);
    canvas.drawCircle(Offset(x, headY), 37 * s, skin);
    canvas.drawArc(Rect.fromCircle(center: Offset(x, headY - 7 * s), radius: 38 * s),
      math.pi, math.pi, true, dark);
    canvas.drawOval(Rect.fromCenter(center: Offset(x - 37 * s, headY + 3 * s),
      width: 12 * s, height: 18 * s), skin);
    canvas.drawOval(Rect.fromCenter(center: Offset(x + 37 * s, headY + 3 * s),
      width: 12 * s, height: 18 * s), skin);
    final eye = Paint()..color = const Color(0xFF18120E);
    canvas.drawCircle(Offset(x - 13 * s, headY + 1 * s), 3.5 * s, eye);
    canvas.drawCircle(Offset(x + 13 * s, headY + 1 * s), 3.5 * s, eye);
    canvas.drawLine(Offset(x, headY + 4 * s), Offset(x - 2 * s, headY + 14 * s), outline);
    canvas.drawLine(Offset(x - 9 * s, headY + 22 * s),
      Offset(x + 9 * s, headY + 22 * s), outline);

    final arm = Paint()..color = const Color(0xFFAD704F)
      ..strokeWidth = 24 * s..strokeCap = StrokeCap.round;
    final leftShoulder = Offset(x - 43 * s, size.height * .40);
    final rightShoulder = Offset(x + 43 * s, size.height * .40);
    final leftElbow = Offset(x - 67 * s, size.height * .48);
    final rightElbow = Offset(x + 65 * s, size.height * .48);
    final leftGlove = Offset(x - 60 * s, size.height * .37);
    final rightGlove = atacando
        ? Offset(x - 95 * s, size.height * .42)
        : Offset(x + 58 * s, size.height * .37);
    canvas.drawLine(leftShoulder, leftElbow, arm);
    canvas.drawLine(leftElbow, leftGlove, arm);
    canvas.drawLine(rightShoulder, rightElbow, arm);
    canvas.drawLine(rightElbow, rightGlove, arm);

    final glove = Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFF5A55), Color(0xFFB90018), Color(0xFF52000A)],
    ).createShader(Rect.fromCenter(center: leftGlove, width: 52 * s, height: 48 * s));
    void drawGlove(Offset p) {
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(center: p, width: 54 * s, height: 48 * s),
        Radius.circular(18 * s));
      canvas.drawRRect(r, glove);
      canvas.drawRRect(r, outline);
      canvas.drawLine(Offset(p.dx - 14 * s, p.dy + 12 * s),
        Offset(p.dx + 14 * s, p.dy + 12 * s), outline);
      canvas.drawOval(Rect.fromCenter(center: Offset(p.dx - 10 * s, p.dy - 12 * s),
        width: 18 * s, height: 8 * s), Paint()..color = Colors.white.withOpacity(.28));
    }
    drawGlove(leftGlove);
    drawGlove(rightGlove);
    if (atacando) {
      final trail = Paint()..color = Colors.redAccent.withOpacity(.6)
        ..strokeWidth = 4 * s..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(rightGlove.dx - 25 * s, rightGlove.dy),
        Offset(rightGlove.dx - 80 * s, rightGlove.dy), trail);
    }
    if (impactando) {
      final flash = Paint()..color = Colors.orangeAccent
        ..style = PaintingStyle.stroke..strokeWidth = 5 * s;
      canvas.drawCircle(rightGlove, 34 * s, flash);
    }
  }

  @override
  bool shouldRepaint(covariant RivalPainter oldDelegate) =>
      oldDelegate.atacando != atacando || oldDelegate.impactando != impactando;
}
