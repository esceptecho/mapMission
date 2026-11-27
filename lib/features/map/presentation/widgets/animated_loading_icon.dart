import 'package:material_ui/material_ui.dart';

class AnimatedLoadingIcon extends StatefulWidget {
  final String text;

  const AnimatedLoadingIcon({super.key, this.text = "MapMissions"});

  @override
  State<AnimatedLoadingIcon> createState() => _AnimatedLoadingIconState();
}

class _AnimatedLoadingIconState extends State<AnimatedLoadingIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(); // Hace que gire infinitamente
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min, // Ajusta el espacio al contenido
        children: [
          // El icono girando
          RotationTransition(
            turns: _rotationController,
            child: const Icon(
              Icons.public,
              size: 70,
              color: Colors.cyanAccent,
            ),
          ),
          const SizedBox(height: 16),
          // El texto debajo centrado
          Text(
            widget.text,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w500,
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}