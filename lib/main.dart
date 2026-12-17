import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() => runApp(const BoxeoLibre());

const verde = Color(0xFF00E676);
const fondo = Color(0xFF101010);
const panel = Color(0xFF202020);

class BoxeoLibre extends StatelessWidget {
  const BoxeoLibre({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Boxeo Libre',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: fondo,
      colorScheme: const ColorScheme.dark(primary: verde),
      appBarTheme: const AppBarTheme(backgroundColor: fondo),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: verde,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.all(16),
        ),
      ),
    ),
    home: const HomePage(),
  );
}

const rutinas = [
  Rutina('Fundamentos', 'Guardia, postura, jab y cross.', 'Principiante', 120),
  Rutina('Velocidad', 'Combinaciones cortas y rápidas.', 'Todos', 60),
  Rutina('Cardio de boxeo', 'Rounds de sombra y resistencia.', 'Todos', 180),
  Rutina('Defensa personal', 'Guardia, distancia y esquivas.', 'Todos', 120),
  Rutina('Footwork', 'Pasos adelante, atrás y laterales.', 'Todos', 60),
  Rutina('Shadowboxing', 'Golpes, defensa y desplazamientos.', 'Todos', 180),
  Rutina('Entrenamiento completo', 'Técnica, velocidad y cardio.', 'Todos', 120),
];

class Rutina {
  final String nombre, descripcion, nivel;
  final int segundos;
  const Rutina(this.nombre, this.descripcion, this.nivel, this.segundos);
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('🥊 BOXEO LIBRE',
        style: TextStyle(color: verde, fontWeight: FontWeight.bold)),
    ),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ENTRENÁ.\nSUPERATE.\nDEFENDETE.',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
            SizedBox(height: 12),
            Text('Boxeo, cardio y defensa para todos. '
                'Sin anuncios, pagos ni niveles bloqueados.'),
          ],
        ),
      ),
      const SizedBox(height: 18),
      ElevatedButton.icon(
        icon: const Icon(Icons.timer),
        label: const Text('ENTRENAMIENTO PERSONALIZADO'),
        onPressed: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const SetupPage())),
      ),
      const SizedBox(height: 24),
      const Text('TODAS LAS RUTINAS',
        style: TextStyle(color: verde, fontSize: 20,
          fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      ...rutinas.map((r) => Card(
        color: panel,
        child: ListTile(
          leading: const Icon(Icons.sports_mma, color: verde),
          title: Text(r.nombre),
          subtitle: Text('${r.nivel} • ${r.descripcion}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => SetupPage(rutina: r))),
        ),
      )),
      const SizedBox(height: 16),
      const Text('GRATUITO PARA TODOS • CÓDIGO ABIERTO MIT',
        textAlign: TextAlign.center,
        style: TextStyle(color: verde)),
      const SizedBox(height: 8),
      const Text('Entrená de forma gradual. Esta app es educativa '
          'y no reemplaza a un entrenador profesional.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white60)),
    ]),
  );
}

class SetupPage extends StatefulWidget {
  final Rutina? rutina;
  const SetupPage({super.key, this.rutina});

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  int rounds = 3, roundSecs = 120, restSecs = 60;
  bool voice = true;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('CONFIGURAR')),
    body: ListView(padding: const EdgeInsets.all(22), children: [
      Text(widget.rutina?.nombre ?? 'Entrenamiento libre',
        style: const TextStyle(fontSize: 27, color: verde,
          fontWeight: FontWeight.bold)),
      const SizedBox(height: 18),
      const Text('Rounds'),
      DropdownButton<int>(
        value: rounds,
        isExpanded: true,
        items: [3, 6, 8, 12].map((n) =>
          DropdownMenuItem(value: n, child: Text('$n rounds'))).toList(),
        onChanged: (v) => setState(() => rounds = v!),
      ),
      const SizedBox(height: 14),
      const Text('Duración de cada round'),
      DropdownButton<int>(
        value: roundSecs,
        isExpanded: true,
        items: [60, 120, 180, 300].map((n) =>
          DropdownMenuItem(value: n, child: Text('${n ~/ 60} minuto(s)'))).toList(),
        onChanged: (v) => setState(() => roundSecs = v!),
      ),
      const SizedBox(height: 14),
      const Text('Descanso'),
      DropdownButton<int>(
        value: restSecs,
        isExpanded: true,
        items: [30, 60, 90].map((n) =>
          DropdownMenuItem(value: n, child: Text('$n segundos'))).toList(),
        onChanged: (v) => setState(() => restSecs = v!),
      ),
      SwitchListTile(
        title: const Text('Indicaciones por voz'),
        value: voice,
        activeColor: verde,
        onChanged: (v) => setState(() => voice = v),
      ),
      const SizedBox(height: 24),
      ElevatedButton(
        child: const Text('COMENZAR'),
        onPressed: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => SessionPage(
            rounds: rounds,
            roundSecs: roundSecs,
            restSecs: restSecs,
            voice: voice,
            routine: widget.rutina,
          ))),
      ),
    ]),
  );
}

class SessionPage extends StatefulWidget {
  final int rounds, roundSecs, restSecs;
  final bool voice;
  final Rutina? routine;

  const SessionPage({
    super.key,
    required this.rounds,
    required this.roundSecs,
    required this.restSecs,
    required this.voice,
    this.routine,
  });

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  final tts = FlutterTts();
  final rng = Random();
  Timer? timer;

  int round = 1, left = 0;
  bool running = false, resting = false, finished = false;
  String cue = 'GUARDIA ARRIBA';

  final calls = [
    'JAB',
    'CROSS',
    'JAB-CROSS',
    'HOOK IZQUIERDO',
    'HOOK DERECHO',
    'ESQUIVA Y SALÍ',
    'PASO LATERAL',
    'GUARDIA Y RESPIRÁ',
  ];

  @override
  void initState() {
    super.initState();
    left = widget.roundSecs;
    tts.setLanguage('es-AR');
    tts.setSpeechRate(0.48);
  }

  String clock(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:'
      '${(s % 60).toString().padLeft(2, '0')}';

  Future<void> say(String s) async {
    if (widget.voice) {
      await tts.stop();
      await tts.speak(s);
    }
  }

  void start() {
    if (running || finished) return;

    setState(() => running = true);
    say('Round $round. Guardia arriba. Vamos.');

    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;

      setState(() {
        if (left > 0) left--;

        if (!resting && left > 0 && left % 10 == 0 &&
            widget.routine?.nombre != 'Fundamentos') {
          cue = calls[rng.nextInt(calls.length)];
          say(cue);
        }

        if (left == 0) {
          if (!resting && round < widget.rounds) {
            resting = true;
            left = widget.restSecs;
            cue = 'RECUPERÁ';
            say('Round terminado. Descanso. Respirá y recuperate.');
          } else if (resting) {
            round++;
            resting = false;
            left = widget.roundSecs;
            cue = 'GUARDIA ARRIBA';
            say('Round $round. Vamos.');
          } else {
            finished = true;
            running = false;
            cue = '¡BUEN TRABAJO!';
            t.cancel();
            say('Entrenamiento completado. Buen trabajo.');
          }
        }
      });
    });
  }

  void pause() {
    timer?.cancel();
    setState(() => running = false);
    say('Pausa');
  }

  void reset() {
    timer?.cancel();
    setState(() {
      round = 1;
      left = widget.roundSecs;
      running = false;
      resting = false;
      finished = false;
      cue = 'GUARDIA ARRIBA';
    });
    tts.stop();
  }

  @override
  void dispose() {
    timer?.cancel();
    tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ROUND DE BOXEO')),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(widget.routine?.nombre.toUpperCase() ??
                'ENTRENAMIENTO LIBRE',
              textAlign: TextAlign.center,
              style: const TextStyle(color: verde, fontSize: 20,
                fontWeight: FontWeight.bold)),
            const SizedBox(height: 18),
            Text(finished ? 'FINALIZADO' :
              resting ? 'DESCANSO • ROUND $round/${widget.rounds}' :
              'ROUND $round/${widget.rounds}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 20),
            Text(clock(left),
              style: const TextStyle(fontSize: 72, color: verde,
                fontWeight: FontWeight.w900)),
            const SizedBox(height: 20),
            Text(cue,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28,
                fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: finished ? reset : running ? pause : start,
                child: Text(finished ? 'REPETIR' :
                  running ? 'PAUSAR' : 'INICIAR / CONTINUAR'),
              ),
            ),
            OutlinedButton(
              onPressed: reset,
              child: const Text('REINICIAR SESIÓN'),
            ),
          ],
        ),
      ),
    ),
  );
}
