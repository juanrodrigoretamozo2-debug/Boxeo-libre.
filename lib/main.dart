
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoxeoLibreApp());
}

class BoxeoLibreApp extends StatelessWidget {
  const BoxeoLibreApp({super.key});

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'BOXEO LIBRE',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        backgroundColor: Colors.red,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'ENTRENÁ. SUPERATE. DEFENDETE.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 25),
          menu(context, 'ENTRENAMIENTO DE BOXEO',
              Icons.sports_mma, Colors.red, 'Boxeo'),
          menu(context, 'VELOCIDAD Y REFLEJOS',
              Icons.flash_on, Colors.orange, 'Velocidad'),
          menu(context, 'CARDIO Y RESISTENCIA',
              Icons.favorite, Colors.green, 'Cardio'),
          menu(context, 'TÉCNICA Y COMBINACIONES',
              Icons.sports, Colors.blue, 'Tecnica'),
          menu(context, 'DEFENSA Y ESQUIVES',
              Icons.shield, Colors.purple, 'Defensa'),
          menu(context, 'CÁMARA Y PRÁCTICA',
              Icons.camera_alt, Colors.teal, 'Camara'),
          const SizedBox(height: 20),
          const Text(
            'Boxeo Libre - Entrenamiento para todos',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }

  Widget menu(BuildContext context, String texto, IconData icono,
      Color color, String modo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        height: 65,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: Icon(icono, size: 28),
          label: Text(
            texto,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Entrenamiento(modo: modo),
              ),
            );
          },
        ),
      ),
    );
  }
}

class Entrenamiento extends StatefulWidget {
  final String modo;

  const Entrenamiento({super.key, required this.modo});

  @override
  State<Entrenamiento> createState() => _EntrenamientoState();
}

class _EntrenamientoState extends State<Entrenamiento> {
  int segundos = 180;
  int golpes = 0;
  bool activo = false;
  Timer? reloj;
  CameraController? camara;
  String instruccion = 'Preparado para entrenar';

  @override
  void initState() {
    super.initState();
    if (widget.modo == 'Camara') {
      iniciarCamara();
    }
  }

  Future<void> iniciarCamara() async {
    try {
      final lista = await availableCameras();

      if (lista.isEmpty) {
        setState(() {
          instruccion = 'No se encontró una cámara';
        });
        return;
      }

      final frontal = lista.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => lista.first,
      );

      camara = CameraController(
        frontal,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await camara!.initialize();

      if (mounted) {
        setState(() {
          instruccion = 'Cámara lista. Practicá tus movimientos';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          instruccion = 'No se pudo iniciar la cámara';
        });
      }
    }
  }

  void iniciarReloj() {
    reloj?.cancel();

    setState(() {
      activo = true;
    });

    reloj = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (segundos <= 0) {
        timer.cancel();
        setState(() {
          activo = false;
          instruccion = '¡Round terminado!';
        });
      } else {
        setState(() {
          segundos--;
        });
      }
    });
  }

  void pausar() {
    reloj?.cancel();
    setState(() {
      activo = false;
    });
  }

  void reiniciar() {
    reloj?.cancel();
    setState(() {
      segundos = 180;
      golpes = 0;
      activo = false;
      instruccion = 'Preparado para entrenar';
    });
  }

  void movimiento(String nombre) {
    setState(() {
      golpes++;
      instruccion = nombre;
    });
  }

  String formatoTiempo() {
    final minutos = segundos ~/ 60;
    final resto = segundos % 60;
    return '${minutos.toString().padLeft(2, '0')}:'
        '${resto.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    reloj?.cancel();
    camara?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.modo.toUpperCase()),
        backgroundColor: Colors.red,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.modo == 'Camara')
            Container(
              height: 300,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red, width: 3),
                borderRadius: BorderRadius.circular(15),
              ),
              clipBehavior: Clip.hardEdge,
              child: camara != null &&
                      camara!.value.isInitialized
                  ? CameraPreview(camara!)
                  : const Center(
                      child: CircularProgressIndicator(),
                    ),
            ),

          const SizedBox(height: 20),

          Text(
            widget.modo == 'Cardio'
                ? 'CARDIO Y RESISTENCIA'
                : 'ROUND DE ENTRENAMIENTO',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.red.shade900,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                const Text('TIEMPO DEL ROUND'),
                Text(
                  formatoTiempo(),
                  style: const TextStyle(
                    fontSize: 50,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text('Movimientos registrados: $golpes'),
              ],
            ),
          ),

          const SizedBox(height: 15),

          Text(
            instruccion,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              color: Colors.orange,
            ),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: activo ? pausar : iniciarReloj,
                  child: Text(activo ? 'PAUSAR' : 'COMENZAR'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: reiniciar,
                  child: const Text('REINICIAR'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Text(
            'PRÁCTICA DE MOVIMIENTOS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              botonMovimiento('JAB', 'Jab'),
              botonMovimiento('CROSS', 'Cross'),
              botonMovimiento('GANCHO', 'Gancho'),
              botonMovimiento('ESQUIVE', 'Esquive'),
              botonMovimiento('GUARDIA', 'Guardia'),
              botonMovimiento('DESPLAZAMIENTO', 'Pies'),
            ],
          ),

          const SizedBox(height: 20),

          const Text(
            'Entrená con espacio libre y cuidá tus articulaciones.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }

  Widget botonMovimiento(String texto, String accion) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 15,
        ),
      ),
      onPressed: () => movimiento(accion),
      child: Text(texto),
    );
  }
}
