import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'high_performance_user_painter.dart';
import '../bloc/map_animation_provider.dart';

class MapOverlayEngine extends StatelessWidget {
  final MapAnimationProvider provider;

  const MapOverlayEngine({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    // Obtenemos la cámara del contexto para proyectar coordenadas
    final camera = MapCamera.of(context);

    return CustomPaint(
      painter: HighPerformanceUserPainter(
        provider: provider,
        camera: camera,
      ),
      size: Size.infinite,
    );
  }
}