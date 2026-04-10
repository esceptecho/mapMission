// Model (UserMarkerEntity)	Define qué es un usuario y cómo se copia/compara.

import 'package:latlong2/latlong.dart';
import 'dart:math' as math;
import 'package:random_name_generator/random_name_generator.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:uuid/uuid.dart';

// Mantenemos el generador como global porque es una herramienta, no un resultado
final _nameGenerator = RandomNames(Zone.us);
final _random = math.Random();

  // print(randomNames.name());        // Random first name (man or woman)
  // print(randomNames.womanName());   // Random woman's first name
  // print(randomNames.manName());     // Random man's first name
  // print(randomNames.surname());     // Random last name
  // print(randomNames.fullName());    // Full name (first + last)}  

// Instancia global del generador de IDs
const _uuid = Uuid();

final String _randomName = _nameGenerator.fullName(); // Genera un nombre completo aleatorio
String randomAvatarUrl = 'https://i.pravatar.cc/150?u=${math.Random().nextInt(1000)}';
// "https://i.pravatar.cc/150?u=${index + 10}"
String get randomName => _randomName;
/// [UserMarkerEntity] es la representación de dominio de un usuario en el mapa.
/// Se utiliza una clase inmutable para facilitar el seguimiento de cambios
/// y optimizar el rendimiento en Flutter.

class PostData {
  final String id;
  final String content;
  final String imageUrl;
  final DateTime createdAt;

  PostData({
    required this.id,
    required this.content,
    required this.imageUrl,
    required this.createdAt,
  });

  String get postId => id; // Getter para obtener el ID del usuario, útil para asociar postsData o acciones específicas
}

class UserMarkerEntity {
  final String id;
  final String name;
  final String avatarUrl;
  final LatLng realLocation;
  final DateTime lastUpdate;
  final bool isOnline; // Nuevo campo para el estado de conexión 
  final List<PostData> postsData;

  UserMarkerEntity({
    String? id,
    String? name,
    String? avatarUrl,
    required this.realLocation,
    required this.lastUpdate,
    bool? isOnline, // parámetro opcional nullable
    List<PostData>? postsData,
  }) : id = id ?? _uuid.v4(), // Si no viene uno, genera un UUID único
      name = _nameGenerator.fullName(), // Genera uno nuevo cada vez si no se proporciona, pero mantiene el mismo para la instancia
      avatarUrl = avatarUrl ?? 'https://i.pravatar.cc/150?u=${(id ?? "").hashCode}', // Genera una URL de avatar única basada en el hash del ID para consistencia
      isOnline = isOnline ?? _random.nextBool(), // Si no se proporciona, asigna un estado de conexión aleatorio (online/offline)
      postsData = postsData ?? []; // Si no se proporcionan postsData, inicializa con una lista vacía

  // Consistencia en el Avatar: El avatarUrl ahora usa id.hashCode. Esto hace que, aunque el avatar sea "aleatorio", siempre sea el mismo para ese ID específico. 
  //Si el ID no cambia, la cara del usuario no cambiará cada vez que se redibuje el widget.

  /// Implementación de patrón Prototype (copyWith) para actualizaciones eficientes
  /// desde el Stream del WebSocket sin perder el estado previo.
  UserMarkerEntity copyWith({
    String? id,
    String? name,
    String? avatarUrl,
    LatLng? realLocation,
    DateTime? lastUpdate,
    bool? isOnline, // Nuevo campo para el estado de conexión
    List<PostData>? postsData,
  }) {
    return UserMarkerEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      realLocation: realLocation ?? this.realLocation,
      lastUpdate: lastUpdate ?? this.lastUpdate,
      isOnline: isOnline ?? this.isOnline, // Asegúrate de que este campo esté presente en tu entidad y constructor
      postsData: postsData ?? this.postsData, // Mantén los postsData anteriores si no se proporcionan nuevos
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserMarkerEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          realLocation == other.realLocation &&
          isOnline == other.isOnline; // Compara también el estado de conexión

  @override
  int get hashCode => id.hashCode ^ realLocation.hashCode ^ isOnline.hashCode; // Incluye el estado de conexión en el hash

  /// Método de fábrica para crear instancias de prueba con datos aleatorios.
  factory UserMarkerEntity.mock(int index) {
    return UserMarkerEntity(
      // El ID será único pero predecible según el índice si lo deseas
      id: 'user_mock_$index', 
      realLocation: const LatLng(0, 0),
      lastUpdate: DateTime.now(),
      name: _nameGenerator.fullName(),
    );
  }

  // 1. VARIABLE EN EL MODELO PARA OBTENER EL STRING
  // No guardamos el String (porque cambia cada minuto), 
  // creamos un "getter" que lo calcula al vuelo.
  String get lastUpdateAgo => timeago.format(lastUpdate, locale: 'es');
  String get username => name; // Getter para obtener el nombre del usuario, útil para mostrar en la UI
}