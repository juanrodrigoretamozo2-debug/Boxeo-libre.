
import 'dart:async';
import 'package:flutter/material.dart';

void main() {
  runApp(const BoxeoLibre());
}

class BoxeoLibre extends StatelessWidget {
  const BoxeoLibre({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Boxeo Libre',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF101010),
        colorScheme: const ColorScheme.dark(
          primary: Colors.red,
          secondary: Colors.orange,
        ),
      ),
      home: const Inicio(),
    );
  }
}

class Inicio extends StatelessWidget {
  const Inicio({super.key});

  final List<Map<String, dynamic>> entrenamientos = const [
    {
      'nombre': 'VELOCIDAD',
      'descripcion': 'Reflejos, rapidez y explosividad',
      'icono': Icons.flash_on,
      'color': Colors.orange,
      'ejercicios': [
        'Jab rápido',
        'Jab y cross',
        'Combinaciones explosivas',
        'Golpes al aire a máxima velocidad',
      ]
    },
    {
      'nombre': 'CARDIO',
      'descripcion': 'Resistencia y capacidad pulmonar',
      'icono': Icons.favorite,
      'color': Colors.red,
      'ejercicios': [
        'Saltar la soga',
        'Boxeo sin pausa',
        'Desplazamientos rápidos',
        'Round de resistencia',
      ]
    },
    {
      'nombre': 'TÉCNICA',
      'descripcion': 'Golpes, postura y combinaciones',
      'icono': Icons.sports_martial_arts,
      'color': Colors.blue,
      'ejercicios': [
        'Guardia y postura',
        'Jab y cross',
        'Hook y uppercut',
        'Combinaciones técnicas',
      ]
    },
    {
      'nombre': 'DEFENSA',
      'descripcion': 'Esquivas, bloqueos y movimientos',
      'icono': Icons.shield,
      'color': Colors.green,
      'ejercicios': [
        'Bloqueo alto',
        'Esquiva lateral',
        'Movimiento de cintura',
        'Contraataque y desplazamiento',
      ]
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.red,
        title: const Text(
          'BOXEO LIBRE',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ENTRENÁ COMO UN CAMPEÓN',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tu cuerpo. Tu disciplina. Tu progreso.',
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 25),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.red, Color(0xFF620000)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ENTRENAMIENTO LIBRE',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Elegí tu intensidad y empezá a entrenar.'),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const Cronometro(),
                        ),
                      );
                    },
                    child: const Text('COMENZAR ROUND'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'MODOS DE ENTRENAMIENTO',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            ...entrenamientos.map((e) {
              return Card(
                color: const Color(0xFF202020),
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(15),
                  leading: Icon(
                    e['icono'],
                    color: e['color'],
                    size: 35,
                  ),
                  title: Text(
                    e['nombre'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(e['descripcion']),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => Rutina(
                          nombre: e['nombre'],
                          ejercicios: e['ejercicios'],
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'BOXEO LIBRE • DISCIPLINA Y SUPERACIÓN',
                style: TextStyle(color: Colors.white38),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Rutina extends StatelessWidget {
  final String nombre;
  final List<String> ejercicios;

  const Rutina({
    super.key,
    required this.nombre,
    required this.ejercicios,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(nombre),
        backgroundColor: Colors.red,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'TU PLAN DE ENTRENAMIENTO',
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          ...ejercicios.asMap().entries.map((e) {
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.red,
                  child: Text('${e.key + 1}'),
                ),
                title: Text(e.value),
                subtitle: const Text('Realizá el ejercicio a tu ritmo'),
              ),
            );
          }),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              padding: const EdgeInsets.all(18),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const Cronometro(),
                ),
              );
            },
            child: const Text('INICIAR ENTRENAMIENTO'),
          ),
        ],
      ),
    );
  }
}

class Cronometro extends StatefulWidget {
  const Cronometro({super.key});

  @override
  State<Cronometro> createState() => _CronometroState();
}

class _CronometroState extends State<Cronometro> {
  Timer? timer;
  int segundos = 180;
  int round = 1;
  bool iniciado = false;
  bool descanso = false;

  void comenzar() {
    if (iniciado) return;

    iniciado = true;

    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (segundos > 0) {
        setState(() {
          segundos--;
        });
      } else {
        t.cancel();
        setState(() {
          iniciado = false;
        });
      }
    });

    setState(() {});
  }

  void reiniciar() {
    timer?.cancel();

    setState(() {
      segundos = descanso ? 60 : 180;
      iniciado = false;
    });
  }

  void siguienteRound() {
    timer?.cancel();

    setState(() {
      round++;
      descanso = false;
      segundos = 180;
      iniciado = false;
    });
  }

  String formato() {
    final minutos = segundos ~/ 60;
    final resto = segundos % 60;

    return '${minutos.toString().padLeft(2, '0')}:'
        '${resto.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ROUND DE BOXEO'),
        backgroundColor: Colors.red,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                descanso ? 'DESCANSO' : 'ROUND $round',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 30),
              Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: descanso ? Colors.orange : Colors.red,
                    width: 8,
                  ),
                ),
                child: Center(
                  child: Text(
                    formato(),
                    style: const TextStyle(
                      fontSize: 55,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  minimumSize: const Size(220, 55),
                ),
                onPressed: comenzar,
                child: Text(iniciado ? 'ROUND EN CURSO' : 'COMENZAR'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: reiniciar,
                child: const Text('REINICIAR'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: siguienteRound,
                child: const Text('SIGUIENTE ROUND'),
              ),
              const SizedBox(height: 20),
              const Text(
                'Entrená con responsabilidad y respetá tus descansos.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
