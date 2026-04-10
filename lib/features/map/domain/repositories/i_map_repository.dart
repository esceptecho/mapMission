import '../entities/user_marker_entity.dart';


abstract class IMapRepository {
  /// Stream que emite la lista completa o actualizaciones parciales de usuarios.
  Stream<List<UserMarkerEntity>> getLiveUsersStream();
  
  /// Método para cerrar conexiones al destruir el módulo.
  Future<void> dispose();
}