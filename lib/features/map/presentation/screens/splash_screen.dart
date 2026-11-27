import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:the_mm_app/main.dart';

class MapSplashScreen extends StatefulWidget {
  const MapSplashScreen({super.key});

  @override
  State<MapSplashScreen> createState() => _MapSplashScreenState();
}

class _MapSplashScreenState extends State<MapSplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // 1. Simula o ejecuta la carga de configuración, permisos de GPS, etc.
    // Aquí podrías inicializar tu WebSocketMapRepository
    await Future.delayed(const Duration(seconds: 3)); 

    if (!mounted) return;

    // 2. Navegación hacia la pantalla principal con una transición suave
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const MapProviderInjector(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Fondo con un degradado sutil para que parezca una Splash profesional
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black38, const Color.fromARGB(255, 41, 80, 80)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icono animado
            RotationTransition(
              turns: _controller,
              child: const Icon(
                Icons.public,
                size: 80,
                color: Colors.cyanAccent,
              ),
            ),
            const SizedBox(height: 24),
            // Texto con estilo de marca
            DefaultTextStyle(
              style: const TextStyle(fontSize: 24.0, color: Colors.white70, fontWeight: FontWeight.w500),
              child: AnimatedTextKit(
                animatedTexts: [
                  WavyAnimatedText('The Map Mission App'),
                ],
                isRepeatingAnimation: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}