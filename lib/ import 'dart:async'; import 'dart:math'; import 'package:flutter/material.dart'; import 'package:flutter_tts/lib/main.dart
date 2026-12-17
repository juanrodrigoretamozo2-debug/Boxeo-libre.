
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() {
  runApp(const BoxeoLibre());
}

const verde = Color(0xFF00E676);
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
        colorScheme: const ColorScheme.dark(
          primary: verde,
          secondary: verde,
        ),
      ),
      home: const Inicio(),
    );
  }
}

class Inicio extends StatelessWidget {
  const Inicio({super.key});

  final rutinas = const [
    ['Fundamentos', 'Aprendé jab, cross y guardia'],
    ['Velocidad', 'Mejorá coordinación y reacción'],
    ['Cardio', 'Rounds intensos y resistencia'],
    ['Defensa', 'Esquivas y movimientos'],
    ['Shadowboxing', 'Boxeo en sombra'],
    ['Footwork', 'Desplazamientos y equilibrio'],
    ['Entrenamiento completo', 'Técnica, velocidad y cardio'],
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '🥊 BOXEO LIBRE',
          style: TextStyle(
            color: verde,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.black,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'ENTRENÁ.\nSUPERATE.\nDEFENDETE.',
            style: TextStyle(
              fontSize: 35,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Boxeo, cardio y defensa personal para todos.\n'
            'Gratis, sin anuncios ni pagos.',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 25),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const Configuracion(),
                ),
              );
            },
            child: const Text('INICIAR ENTRENAMIENTO'),
          ),
          const SizedBox(height: 25),
          const Text(
            'TODOS LOS ENTRENAMIENTOS',
            style: TextStyle(
              color: verde,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          ...rutinas.map(
            (r) => Card(
              color: panel,
              child: ListTile(
                leading: const Icon(
                  Icons.sports_mma,
                  color: verde,
                ),
                title: Text(r[0]),
                subtitle: Text(r[1]),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => Configuracion(modo: r[0]),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            '100% GRATIS • CÓDIGO ABIERTO',
            textAlign: TextAlign.center,
            style: TextStyle(color: verde),
          ),
        ],
      ),
    );
  }
}

class Configuracion extends StatefulWidget {
  final String modo;

  const Configuracion({
    super.key,
    this.modo = 'Entrenamiento completo',
  });

  @override
  State<Configuracion> createState() => _ConfiguracionState();
}

class _ConfiguracionState extends State<Configuracion> {
  int rounds = 3;
  int duracion = 120;
  int descanso = 60;
  bool voz = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CONFIGURAR'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            widget.modo,
            style: const TextStyle(
              fontSize: 27,
              color: verde,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 25),
          const Text('Cantidad de rounds'),
          DropdownButton<int>(
            value: rounds,
            isExpanded: true,
            items: [3, 6, 8, 12].map((n) {
              return DropdownMenuItem(
                value: n,
                child: Text('$n rounds'),
              );
            }).toList(),
            onChanged: (v) {
              setState(() => rounds = v!);
            },
          ),
          const SizedBox(height: 20),
          const Text('Duración del round'),
          DropdownButton<int>(
            value: duracion,
            isExpanded: true,
            items: [60, 120, 180, 300].map((n) {
              return DropdownMenuItem(
                value: n,
                child: Text('${n ~/ 60} minuto(s)'),
              );
            }).toList(),
            onChanged: (v) {
              setState(() => duracion = v!);
            },
          ),
          const SizedBox(height: 20),
          const Text('Descanso'),
          DropdownButton<int>(
            value: descanso,
            isExpanded: true,
            items: [30, 60, 90].map((n) {
              return DropdownMenuItem(
                value: n,
                child: Text('$n segundos'),
              );
            }).toList(),
            onChanged: (v) {
              setState(() => descanso = v!);
            },
          ),
          SwitchListTile(
            title: const Text('Entrenador de voz'),
            value: voz,
            activeThumbColor: verde,
            onChanged: (v) {
              setState(() => voz = v);
            },
          ),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Sesion(
                    rounds: rounds,
                    duracion: duracion,
                    descanso: descanso,
                    voz: voz,
                    modo: widget.modo,
                  ),
                ),
              );
            },
            child: const Text('COMENZAR'),
          ),
        ],
      ),
    );
  }
}

class Sesion extends StatefulWidget {
  final int rounds;
  final int duracion;
  final int descanso;
  final bool voz;
  final String modo;

  const Sesion({
    super.key,
    required this.rounds,
    required this.duracion,
    required this.descanso,
    required this.voz,
    required this.modo,
  });

  @override
  State<Sesion> createState() => _SesionState();
}

class _SesionState extends State<Sesion> {
  final FlutterTts tts = FlutterTts();
  final Random random = Random();

  Timer? reloj;

  int round = 1;
  int restante = 0;

  bool activo = false;
  bool descansando = false;
  bool terminado = false;

  String combinacion = 'GUARDIA ARRIBA';

  final golpes = [
    'JAB',
    'CROSS',
    'JAB CROSS',
    'HOOK IZQUIERDO',
    'HOOK DERECHO',
    'UPPERCUT IZQUIERDO',
    'UPPERCUT DERECHO',
    'ESQUIVA',
    'PASO LATERAL',
    'GUARDIA',
  ];

  @override
  void initState() {
    super.initState();
    restante = widget.duracion;
    tts.setLanguage('es-AR');
    tts.setSpeechRate(0.48);
  }

  String formato(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final r = (s % 60).toString().padLeft(2, '0');
    return '$m:$r';
  }

  Future<void> hablar(String texto) async {
    if (widget.voz) {
      await tts.stop();
      await tts.speak(texto);
    }
  }

  void iniciar() {
    if (activo || terminado) return;

    setState(() => activo = true);

    hablar('Round $round. Guardia arriba. Vamos.');

    reloj = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) return;

        setState(() {
          if (restante > 0) {
            restante--;
          }

          if (!descansando &&
              restante > 0 &&
              restante % 10 == 0 &&
              widget.modo != 'Fundamentos') {
            combinacion =
                golpes[random.nextInt(golpes.length)];
            hablar(combinacion);
          }

          if (restante == 0) {
            if (!descansando && round < widget.rounds) {
              descansando = true;
              restante = widget.descanso;
              combinacion = 'RECUPERATE';
              hablar('Tiempo. Descanso.');
            } else if (descansando) {
              round++;
              descansando = false;
              restante = widget.duracion;
              combinacion = 'GUARDIA ARRIBA';
              hablar('Round $round. Vamos.');
            } else {
              terminado = true;
              activo = false;
              combinacion = 'BUEN TRABAJO';
              timer.cancel();
              hablar('Entrenamiento terminado.');
            }
          }
        });
      },
    );
  }

  void pausar() {
    reloj?.cancel();
    setState(() => activo = false);
    hablar('Entrenamiento pausado');
  }

  void reiniciar() {
    reloj?.cancel();

    setState(() {
      round = 1;
      restante = widget.duracion;
      activo = false;
      descansando = false;
      terminado = false;
      combinacion = 'GUARDIA ARRIBA';
    });

    tts.stop();
  }

  @override
  void dispose() {
    reloj?.cancel();
    tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BOXEO LIBRE'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.modo.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  color: verde,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                terminado
                    ? 'FINAL'
                    : descansando
                        ? 'DESCANSO'
                        : 'ROUND $round / ${widget.rounds}',
                style: const TextStyle(fontSize: 25),
              ),
              const SizedBox(height: 25),
              Text(
                formato(restante),
                style: const TextStyle(
                  fontSize: 75,
                  fontWeight: FontWeight.bold,
                  color: verde,
                ),
              ),
              const SizedBox(height: 25),
              Text(
                combinacion,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 35),
              ElevatedButton(
                onPressed: terminado
                    ? reiniciar
                    : activo
                        ? pausar
                        : iniciar,
                child: Text(
                  terminado
                      ? 'OTRO ENTRENAMIENTO'
                      : activo
                          ? 'PAUSAR'
                          : 'INICIAR',
                ),
              ),
              OutlinedButton(
                onPressed: reiniciar,
                child: const Text('REINICIAR'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
