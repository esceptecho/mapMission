// // Provider / Logic	Crea la lista de usuarios (usando .mock()) y los vincula a los posts.
// // Este Provider es el corazón de la animación de los usuarios en el mapa. Se encarga de:
// // 1. Mantener el estado de los usuarios visibles y su animación.
// // 2. Escuchar el Stream de usuarios en vivo y actualizar la UI en consecuencia.
// // 3. Generar posiciones animadas desde el centro del mapa hacia la ubicación real de cada usuario utilizando una coreografía de animación en fases (Sunflower + Dispersión).
// // 4. Proporcionar un modo de renderizado de alto rendimiento (puntos) cuando el zoom es bajo, y cambiar a avatares detallados cuando el zoom es alto.

// // ignore_for_file: unused_field

// import 'dart:async';
// import 'dart:math' as math;
// import 'package:flutter/material.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:the_mm_app/features/map/presentation/widgets/mission_post_card.dart';
// import '../../domain/entities/user_marker_entity.dart';
// import '../../domain/usecases/get_live_users_usecase.dart';
// import '../../domain/services/sunflower_service.dart';
// import '../../../../core/utils/latlng_interpolation.dart';

// class MapAnimationProvider extends ChangeNotifier {
//   final GetLiveUsersUseCase getLiveUsersUseCase;
//   final AnimationController masterController;
//   final LatLng mapCenter;
//   final String localUserId;
//   List<MissionPostCard> _mockPosts = []; // Variable interna
  
  
//   double _currentZoom = 3.0; // variable para rastrear el zoom actual y determinar qué modo de renderizado usar.
//   final double zoomThreshold = 4.5; // Umbral para cambiar de puntos a avatares

//   void updateZoom(double zoom) {
//     if (_currentZoom != zoom) {
//       _currentZoom = zoom;
//       notifyListeners();
//     }
//   }
  
//   // Inicializamos con x numero de usuarios mock de una vez
//   List<UserMarkerEntity> _currentUsers = List.generate(
//     7, 
//     (index) => UserMarkerEntity.mock(index)
//   );
  

//   // Si necesitas recargar o cambiar la cantidad después
//   void loadMockUsers(int count) {
//     _currentUsers = List.generate(
//       count, 
//       (index) => UserMarkerEntity.mock(index)
//     );
//     notifyListeners(); // Avisa a la UI que la lista cambió
//   }

//   // Nueva variable para almacenar los usuarios visibles y método para actualizarla
//   List<UserMarkerEntity> _visibleUsers = [];

//   void updateVisibleUsers(List<UserMarkerEntity> users) {
//     _visibleUsers = users;
//     notifyListeners(); // Esto disparará el redibujado de tus Cards
//   }

//   bool _isInitialized = false;


//   // final user = UserMarkerEntity.mock(index); // Ejemplo de usuario para pruebas, puedes eliminarlo o adaptarlo según tus necesidades


//   StreamSubscription? _usersSubscription;
//   final Map<String, LatLng> _initialSunflowerPositions = {};

//   MapAnimationProvider({
//     required this.getLiveUsersUseCase,
//     required this.masterController,
//     required this.mapCenter,
//     required this.localUserId,
//   }) {
//     _init();
//   }

//   void _init() {
//     masterController.addListener(() => notifyListeners());
//     _subscribeToUsers();
//   }

//   void _subscribeToUsers() {
//     _usersSubscription = getLiveUsersUseCase.execute().listen((users) {
//       // 1. Marcamos como inicializado en cuanto llega el primer evento del Stream
//       _isInitialized = true;
//       // Z-Index: Usuario local al final para que se dibuje arriba
//       users.sort((a, b) {
//         if (a.id == localUserId) return 1;
//         if (b.id == localUserId) return -1;
//         return 0;
//       });

//       _currentUsers = users;

//       // Persistencia de posiciones Sunflower para evitar saltos visuales
//       for (int i = 0; i < _currentUsers.length; i++) {
//         final user = _currentUsers[i];
//         if (!_initialSunflowerPositions.containsKey(user.id)) {
//           _initialSunflowerPositions[user.id] = 
//               SunflowerService.getSunflowerPosition(i, 2.0, mapCenter); // <--- Aumenta este valor (antes era 0.5) para separar los puntos
//         }
//       }
//       // 4. Notificamos a la UI
//       notifyListeners();
//     }, onError: (error) {
//       // IMPORTANTE: Si hay un error, también deberías detener el loading
//       // o manejar el estado de error.
//       _isInitialized = true;
//       notifyListeners();
//       print("Error en el stream de usuarios: $error");
//     });
//   }

//   LatLng getAnimatedPosition(int index) {
//     final user = _currentUsers[index];

//     // Si la animación terminó, devolvemos la posición fija para evitar saltos
//     if (masterController.value >= 1.0) {
//       return user.realLocation;
//     }

//     final sunflowerPos = _initialSunflowerPositions[user.id] ?? mapCenter;
//     final double t = masterController.value;

//     // FASE 1: Del Centro exacto (0,0) a la formación Sunflower
//     if (t <= 0.4) {
//       double phaseT = Curves.easeOutCubic.transform(t / 0.4);
//       return LatLngTween(begin: mapCenter, end: sunflowerPos).lerp(phaseT);
//     } 
//     // FASE 2: Breve pausa en la formación Sunflower (opcional pero elegante)
//     else if (t <= 0.5) {
//       return sunflowerPos;
//     } 
//     // FASE 3: Dispersión desde Sunflower hacia la Ubicación Real del Usuario
//     else {
//       double phaseT = Curves.easeInOutExpo.transform((t - 0.5) / 0.5);
//       return LatLngTween(begin: sunflowerPos, end: user.realLocation).lerp(phaseT);
//     }
//   }

//   List<MissionPostCard> _posts = [];

//   void generateMockFeed() {
//     // Solo generamos si la lista está vacía para evitar duplicados en cada rebuild
//     if (_mockPosts.isNotEmpty) return;

//     _mockPosts = List.generate(_currentUsers.length, (index) {
//       final user = _currentUsers[index];
//       return MissionPostCard(
//         author: user,
//         postTime: user.lastUpdate,
//         content: "Nueva señal detectada en el sector ${index * 5}. #TheMapMission",
//         postImageUrl: "https://picsum.photos/500/300?random=$index",
//       );
//     });
//     notifyListeners();
//   }

//   void generateSocialFeed() {
//     final random = math.Random();
//     _currentUsers = _currentUsers.map((user) {
//       // 60% de probabilidad de que el usuario tenga posts
//       if (random.nextDouble() < 0.6) {
//         final numPosts = random.nextInt(3) + 1; // De 1 a 3 posts
//         final mockPosts = List.generate(numPosts, (i) => PostData(
//           id: "${user.id}-post-$i",
//           content: "Misión cumplida en el sector $i",
//           imageUrl: "https://picsum.photos/200/200?random=${user.id.hashCode + i}",
//           createdAt: DateTime.now(),
//         ));
        
//         // Usamos copyWith para actualizar al usuario con sus nuevos posts
//         return user.copyWith(posts: mockPosts);
//       }
//       return user; // El usuario se queda sin posts (lista vacía)
//     }).toList();
//     notifyListeners();
//   }

//   void userPostsToFeed(String userId) {
//     try {
//       // 1. Buscamos al usuario real en nuestra lista persistente
//       final user = _currentUsers.firstWhere((u) => u.id == userId);

//       // 2. Convertimos sus DATOS (PostData) en WIDGETS (MissionPostCard)
//       _mockPosts = user.posts.map((post) => MissionPostCard(
//         author: user,
//         content: post.content,
//         postImageUrl: post.imageUrl,
//         postTime: post.createdAt,
//       )).toList();

//       // 3. Avisamos a la UI que _mockPosts ahora tiene contenido
//       notifyListeners();
//     } catch (e) {
//       print("Usuario no encontrado o no tiene posts");
//     }
//   }

//   @override
//   void dispose() {
//     _usersSubscription?.cancel();
//     super.dispose();
//   }

//   // Getters para la UI

//   bool get useHighPerformanceMode => _currentZoom < zoomThreshold;
//   bool get isInitialized => _isInitialized;
//   List<UserMarkerEntity> get visibleUsers => _visibleUsers;
//   List<UserMarkerEntity> get users => _currentUsers;
//   List<MissionPostCard> get mockPosts => _mockPosts; // Getter para la UI
// }