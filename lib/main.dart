
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() => runApp(const BoxeoLibre());

const rojo = Color(0xFFE53935);
const fondo = Color(0xFF101010);
const panel = Color(0xFF202020);

class BoxeoLibre extends StatelessWidget {
  const BoxeoLibre({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Boxeo Libre',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: fondo,
        colorScheme: const ColorScheme.dark(primary: rojo),
        appBarTheme: const AppBarTheme(
          backgroundColor: fondo,
          foregroundColor: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: rojo,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class Rutina {
  final String nombre;
  final String descripcion;
  final String nivel;
  final int segundos;
  final IconData icono;

  const Rutina(
    this.nombre,
    this.descripcion,
    this.nivel,
    this.segundos,
    this.icono,
  );
}

const rutinas = [
  Rutina('Fundamentos', 'Aprendé guardia, postura, jab y cross.',
      'Principiante', 120, Icons.school),
  Rutina('Velocidad', 'Combinaciones rápidas y reflejos.',
      'Todos', 60, Icons.bolt),
  Rutina('Cardio de boxeo', 'Resistencia y movimiento constante.',
      'Todos', 180, Icons.favorite),
  Rutina('Defensa personal', 'Guardia, distancia y esquivas.',
      'Principiante', 120, Icons.shield),
  Rutina('Footwork', 'Desplazamientos y equilibrio.',
      'Todos', 60, Icons.directions_walk),
  Rutina('Shadowboxing', 'Golpes y movimientos al aire.',
      'Todos', 180, Icons.sports_mma),
  Rutina('Entrenamiento completo', 'Técnica, velocidad y cardio.',
      'Intermedio', 180, Icons.fitness_center),
];

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.sports_mma, color: rojo, size: 30),
            SizedBox(width: 10),
            Text('BOXEO LIBRE',
                style: TextStyle(
                    color: rojo,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7F1010), Color(0xFF241010)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: rojo.withOpacity(0.5)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ENTRENÁ.',
                    style: TextStyle(
                        fontSize: 34, fontWeight: FontWeight.w900)),
                Text('SUPERATE.',
                    style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: rojo)),
                Text('DEFENDETE.',
                    style: TextStyle(
                        fontSize: 34, fontWeight: FontWeight.w900)),
                SizedBox(height: 12),
                Text(
                  'Tu entrenamiento comienza hoy. '
                  'Disciplina, técnica y resistencia.',
                  style: TextStyle(fontSize: 15, color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('COMENZAR ENTRENAMIENTO'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SetupPage(),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'ÁREAS DE ENTRENAMIENTO',
            style: TextStyle(
                color: rojo, fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              _area(context, 'VELOCIDAD', Icons.bolt, rutinas[1]),
              _area(context, 'CARDIO', Icons.favorite, rutinas[2]),
              _area(context, 'TÉCNICA', Icons.school, rutinas[0]),
              _area(context, 'DEFENSA', Icons.shield, rutinas[3]),
            ],
          ),
          const SizedBox(height: 26),
          const Text(
            'TODAS LAS RUTINAS',
            style: TextStyle(
                color: rojo, fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...rutinas.map((r) => Card(
                color: panel,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  leading: Icon(r.icono, color: rojo, size: 30),
                  title: Text(r.nombre,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${r.nivel} • ${r.descripcion}'),
                  trailing: const Icon(Icons.chevron_right, color: rojo),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SetupPage(rutina: r),
                    ),
                  ),
                ),
              )),
          const SizedBox(height: 20),
          Card(
            color: panel,
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                children: [
                  Icon(Icons.psychology, color: rojo, size: 38),
                  SizedBox(height: 8),
                  Text('ENTRENADOR INTELIGENTE',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: rojo,
                          fontSize: 17)),
                  SizedBox(height: 8),
                  Text(
                    'Consignas de entrenamiento, combinaciones '
                    'y ejercicios guiados por voz.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'BOXEO LIBRE • GRATUITO PARA TODOS',
            textAlign: TextAlign.center,
            style: TextStyle(color: rojo, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Entrená progresivamente. La aplicación es educativa '
            'y no reemplaza la supervisión de un entrenador.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _area(
      BuildContext context, String titulo, IconData icono, Rutina rutina) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SetupPage(rutina: rutina)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: rojo.withOpacity(0.35)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, color: rojo, size: 34),
            const SizedBox(height: 8),
            Text(titulo,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class SetupPage extends StatefulWidget {
  final Rutina? rutina;

  const SetupPage({super.key, this.rutina});

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  int rounds = 3;
  int roundSecs = 120;
  int restSecs = 60;
  bool voice = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CONFIGURAR ENTRENAMIENTO')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Icon(widget.rutina?.icono ?? Icons.sports_mma,
              color: rojo, size: 65),
          const SizedBox(height: 12),
          Text(
            widget.rutina?.nombre ?? 'Entrenamiento libre',
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: rojo, fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 25),
          const Text('CANTIDAD DE ROUNDS'),
          DropdownButton<int>(
            value: rounds,
            isExpanded: true,
            items: [3, 6, 8, 12]
                .map((n) => DropdownMenuItem(
                    value: n, child: Text('$n rounds')))
                .toList(),
            onChanged: (v) => setState(() => rounds = v!),
          ),
          const SizedBox(height: 20),
          const Text('DURACIÓN DEL ROUND'),
          DropdownButton<int>(
            value: roundSecs,
            isExpanded: true,
            items: [60, 120, 180, 300]
                .map((n) => DropdownMenuItem(
                    value: n, child: Text('${n ~/ 60} minuto(s)')))
                .toList(),
            onChanged: (v) => setState(() => roundSecs = v!),
          ),
          const SizedBox(height: 20),
          const Text('DESCANSO'),
          DropdownButton<int>(
            value: restSecs,
            isExpanded: true,
            items: [30, 60, 90]
                .map((n) => DropdownMenuItem(
                    value: n, child: Text('$n segundos')))
                .toList(),
            onChanged: (v) => setState(() => restSecs = v!),
          ),
          const SizedBox(height: 15),
          SwitchListTile(
            title: const Text('ENTRENADOR POR VOZ'),
            secondary: const Icon(Icons.volume_up, color: rojo),
            value: voice,
            activeColor: rojo,
            onChanged: (v) => setState(() => voice = v),
          ),
          const SizedBox(height: 30),
          ElevatedButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('COMENZAR'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SessionPage(
                  rounds: rounds,
                  roundSecs: roundSecs,
                  restSecs: restSecs,
                  voice: voice,
                  routine: widget.rutina,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SessionPage extends StatefulWidget {
  final int rounds;
  final int roundSecs;
  final int restSecs;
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

  late int left;
  int round = 1;
  bool running = false;
  bool resting = false;
  bool finished = false;

  String cue = '¡GUARDIA ARRIBA!';

  final calls = [
    'JAB',
    'CROSS',
    'JAB CROSS',
    'GANCHO IZQUIERDO',
    'GANCHO DERECHO',
    'ESQUIVA Y SALÍ',
    'PASO LATERAL',
    'GUARDIA Y RESPIRÁ',
    'MOVETE Y MANTENÉ LA DISTANCIA',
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

  Future<void> say(String text) async {
    if (widget.voice) {
      await tts.stop();
      await tts.speak(text);
    }
  }

  void start() {
    if (running || finished) return;

    setState(() => running = true);
    say(resting ? 'Terminó el descanso. Vamos.' : 'Guardia arriba. Vamos.');

    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }

      setState(() {
        if (left > 0) left--;

        if (!resting &&
            left > 0 &&
            left % 15 == 0 &&
            widget.routine?.nombre != 'Fundamentos') {
          cue = calls[rng.nextInt(calls.length)];
          say(cue);
        }

        if (left == 0) {
          if (!resting && round < widget.rounds) {
            resting = true;
            left = widget.restSecs;
            cue = 'RECUPERÁ Y RESPIRÁ';
            say('Round terminado. Descanso. Recuperate.');
          } else if (resting) {
            round++;
            resting = false;
            left = widget.roundSecs;
            cue = '¡GUARDIA ARRIBA!';
            say('Round $round. Vamos.');
          } else {
            finished = true;
            running = false;
            cue = '¡EXCELENTE TRABAJO!';
            t.cancel();
            say('Entrenamiento completado. Felicitaciones.');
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
      cue = '¡GUARDIA ARRIBA!';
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ENTRENAMIENTO')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.sports_mma, color: rojo, size: 65),
              Text(
                widget.routine?.nombre.toUpperCase() ??
                    'ENTRENAMIENTO LIBRE',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: rojo, fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 25),
              Text(
                finished
                    ? 'FINALIZADO'
                    : resting
                        ? 'DESCANSO • ROUND $round/${widget.rounds}'
                        : 'ROUND $round/${widget.rounds}',
                style: const TextStyle(fontSize: 22),
              ),
              const SizedBox(height: 25),
              Text(
                clock(left),
                style: const TextStyle(
                    fontSize: 76,
                    color: rojo,
                    fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  cue,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 25, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: Icon(finished
                      ? Icons.refresh
                      : running
                          ? Icons.pause
                          : Icons.play_arrow),
                  onPressed: finished ? reset : running ? pause : start,
                  label: Text(finished
                      ? 'REPETIR'
                      : running
                          ? 'PAUSAR'
                          : 'INICIAR / CONTINUAR'),
                ),
              ),
              OutlinedButton.icon(
                onPressed: reset,
                icon: const Icon(Icons.restart_alt),
                label: const Text('REINICIAR'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
