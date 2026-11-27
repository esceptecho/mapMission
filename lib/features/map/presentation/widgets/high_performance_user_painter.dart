import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../bloc/map_animation_provider.dart';

/// [HighPerformanceUserPainter] dibuja miles de usuarios en un solo frame de Canvas.
/// Es órdenes de magnitud más rápido que usar Widgets para cada marcador.
class HighPerformanceUserPainter extends CustomPainter {
  final MapAnimationProvider provider;
  final MapCamera camera; // Necesario para proyectar LatLng a Pixeles

  HighPerformanceUserPainter({
    required this.provider,
    required this.camera,
  }) : super(repaint: provider); // Se repinta solo cuando el provider notifica

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final users = provider.users;
    final String myId = provider.localUserId;

    for (int i = 0; i < users.length; i++) {
      final user = users[i];
      final LatLng pos = provider.getAnimatedPosition(i);
      
      // Convertimos coordenadas geográficas a puntos en pantalla
      final Offset offset = camera.getOffsetFromOrigin(pos);

      // Solo dibujamos si el marcador está dentro del viewport actual
      if (offset.dx >= 0 && offset.dx <= size.width && 
          offset.dy >= 0 && offset.dy <= size.height) {
        
        final bool isMe = user.id == myId;

        // Dibujar sombra/aura
        paint.color = isMe ? Colors.yellowAccent.withValues(alpha: 0.5) : Colors.cyanAccent.withValues(alpha: 0.3);
        // El método drawCircle usa ese radio para el tamaño físico en pantalla
        canvas.drawCircle(offset, isMe ? 12.0 : 8.0, paint);

        // Dibujar el marcador (punto central)
        // Nota: Para imágenes de avatar en 10k+ usuarios, usaríamos un Image Atlas/SpriteBatch
        // Para este nivel, usaremos círculos sólidos para garantizar 60fps.
        paint.color = isMe ? Colors.yellow : Colors.cyan;
        canvas.drawCircle(offset, isMe ? 6.0 : 4.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HighPerformanceUserPainter oldDelegate) => true;
}