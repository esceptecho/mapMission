import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Interpolación lineal para coordenadas geográficas.
/// Esencial para la transición suave de Fase 1 a Fase 2.
class LatLngTween extends Tween<LatLng> {
  LatLngTween({required super.begin, required super.end});

  @override
  LatLng lerp(double t) {
    if (begin == null || end == null) return end ?? const LatLng(0, 0);
    final double lat = begin!.latitude + (end!.latitude - begin!.latitude) * t;
    final double lon = begin!.longitude + (end!.longitude - begin!.longitude) * t;
    return LatLng(lat, lon);
  }
}