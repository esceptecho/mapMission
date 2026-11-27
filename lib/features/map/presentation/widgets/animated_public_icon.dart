import 'package:material_ui/material_ui.dart';

class AnimatedPublicIcon extends StatefulWidget {
  final Duration duration;
  final IconData icon;
  final Color color;
  final double size;

  const AnimatedPublicIcon({
    super.key,
    this.duration = const Duration(seconds: 2), // Duración de una vuelta completa
    this.icon = Icons.public, // El icono por defecto es 'public'
    this.color = Colors.greenAccent, // Color por defecto
    this.size = 24.0, // Tamaño por defecto
  });

  @override
  State<AnimatedPublicIcon> createState() =>  _AnimatedPublicIconState();
}

class _AnimatedPublicIconState extends State<AnimatedPublicIcon>
    with SingleTickerProviderStateMixin { // Necesario para AnimationController
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this, // Sincroniza la animación con la pantalla
      duration: widget.duration, // Usa la duración definida en el widget
    )..repeat(); // Hace que la animación se repita infinitamente
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller, // Utiliza el controller para definir los giros
      child: Icon(
        widget.icon,
        color: widget.color,
        size: widget.size,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose(); // IMPORTANTE: Libera los recursos del controlador
    super.dispose();
  }
}