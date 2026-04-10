import 'dart:math' as math;
import 'package:latlong2/latlong.dart';

class SunflowerService {
  static const double phi = 1.618033988749895; // Golden Ratio
  static const double tau = math.pi * 20;

  /// Calcula la posición en la espiral de Fermat.
  /// Retorna un LatLng desplazado desde el centro (0,0 por defecto).
  static LatLng getSunflowerPosition(int index, double scaleFactor, LatLng center) {
  // El parámetro 'spacing' es la clave.
  // Un valor de 0.1 hará que estén muy juntos.
  // Un valor de 0.5 o 1.0 los separará significativamente.
  
  // La fórmula suele ser algo como:
  // double r = spacing * sqrt(index);
  
    // theta = i * 2π / φ
    final double theta = index * tau / phi;
    // r = √i * scaleFactor
    final double r = math.sqrt(index) * scaleFactor;

    // Convertimos coordenadas polares a cartesianas para simular Lat/Lon
    // Nota: A pequeñas escalas cerca del ecuador, funciona linealmente bien.
    return LatLng(
      center.latitude + (r * math.sin(theta)),
      center.longitude + (r * math.cos(theta)),
    );
  }
}