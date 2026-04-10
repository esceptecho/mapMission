import 'dart:async';
import 'dart:math';
import 'package:latlong2/latlong.dart';
import '../../domain/entities/user_marker_entity.dart';
import '../../domain/repositories/i_map_repository.dart';

class WebSocketMapRepository implements IMapRepository {
  final _controller = StreamController<List<UserMarkerEntity>>.broadcast();
  Timer? _mockTimer;
  
  // Estado local del repositorio para simular persistencia en sesión
  final Map<String, UserMarkerEntity> _cachedUsers = {};

  WebSocketMapRepository() {
    _initMockStreaming();
  }

  @override
  Stream<List<UserMarkerEntity>> getLiveUsersStream() => _controller.stream;

  void _initMockStreaming() {
    final random = Random();
    for (int i = 0; i < 100; i++) { // Simulamos 100 usuarios globales
      final id = i.toString();
      _cachedUsers[id] = UserMarkerEntity(
        id: id,
        name: 'User $i',
        avatarUrl: 'https://i.pravatar.cc/150?u=$id',
        isOnline: random.nextBool(), // Asigna un estado de conexión aleatorio
        // Genera coordenadas globales reales
        realLocation: LatLng(
          (random.nextDouble() * 160) - 80, // Latitud: de -70 a 70 (evita polos)
          (random.nextDouble() * 360) - 180, // Longitud: de -180 a 180 (todo el ancho)
        ),
        lastUpdate: DateTime.now(),
      );
    }
    _controller.add(_cachedUsers.values.toList());

    // 2. Simulamos actualizaciones de movimiento cada 2 segundos
    _mockTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      for (var id in _cachedUsers.keys) {
        // Solo actualizamos algunos usuarios aleatoriamente para simular tráfico real
        if (Random().nextBool()) {
          final current = _cachedUsers[id]!;
          _cachedUsers[id] = current.copyWith(
            realLocation: LatLng(
              current.realLocation.latitude + (Random().nextDouble() - 0.5) * 0.1,
              current.realLocation.longitude + (Random().nextDouble() - 0.5) * 0.1,
            ),
            lastUpdate: DateTime.now(),
          );
        }
      }
      _controller.add(_cachedUsers.values.toList());
    });
  }

  @override
  Future<void> dispose() async {
    _mockTimer?.cancel();
    await _controller.close();
  }
}