import '../entities/user_marker_entity.dart';
import '../repositories/i_map_repository.dart';

/// Sigue el principio de responsabilidad única (Single Responsibility Principle).
/// [GetLiveUsersUseCase] es la pieza de lógica de negocio pura, el orquestador que conecta la UI con los datos.
/// Aquí es donde aplicaríamos reglas como:
/// - Filtrar usuarios bloqueados.
/// - Priorizar amigos sobre desconocidos.
/// - Limitar la cantidad de usuarios para dispositivos de gama baja.
class GetLiveUsersUseCase {
  final IMapRepository repository;

  GetLiveUsersUseCase(this.repository);

  /// Ejecuta el stream de usuarios. 
  /// En el futuro, este método podría recibir parámetros de filtrado.
  Stream<List<UserMarkerEntity>> execute() {
    return repository.getLiveUsersStream().map((users) {
      // Regla de Negocio: Solo mostramos usuarios activos en las últimas 24h
      final now = DateTime.now();
      return users.where((user) {
        return now.difference(user.lastUpdate).inHours < 1;
      }).toList();
    });
  }
}