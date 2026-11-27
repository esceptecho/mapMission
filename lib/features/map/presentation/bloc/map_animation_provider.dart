import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:the_mm_app/core/utils/latlng_interpolation.dart';
import 'package:the_mm_app/features/map/domain/entities/user_marker_entity.dart';
import 'package:the_mm_app/features/map/domain/services/sunflower_service.dart';
import 'package:the_mm_app/features/map/domain/usecases/get_live_users_usecase.dart';
import 'package:the_mm_app/features/map/presentation/widgets/mission_post_card.dart';

class MapAnimationProvider extends ChangeNotifier {
  final GetLiveUsersUseCase getLiveUsersUseCase;
  final AnimationController masterController;
  final LatLng mapCenter;
  final String localUserId;
  
  // ==========================================
  // ESTADO DE UI Y RENDERIZADO
  // ==========================================
  
  double _currentZoom = 3.0; 
  final double zoomThreshold = 4.5; 
  bool _isInitialized = false;

  // Almacena los WIDGETS (MissionPostCard) listos para ser mostrados en el feed.
  // Es alimentada por generateMockFeed() o userPostsToFeed().
  List<MissionPostCard> _mockPosts = []; 
  List<MissionPostCard> _userMockPosts = [];

  // ==========================================
  // ESTADO DE DATOS (DOMINIO) 
  // ==========================================
  
  // Inicializamos con 7 usuarios mock por defecto. 
  // Nota: Estos serán reemplazados cuando el Stream emita datos reales.
  List<UserMarkerEntity> _currentUsers = List.generate(50, (index) => UserMarkerEntity.mock(index)); // Inicializamos con x numero de usuarios para evitar errores de lista vacía

  List<UserMarkerEntity> _visibleUsers = [];
  
  StreamSubscription? _usersSubscription;
  final Map<String, LatLng> _initialSunflowerPositions = {};

  // ==========================================
  // INICIALIZACIÓN
  // ==========================================

  MapAnimationProvider({
    required this.getLiveUsersUseCase,
    required this.masterController,
    required this.mapCenter,
    required this.localUserId,
  }) {
    _init();
  }

  void _init() {
    masterController.addListener(() => notifyListeners());
    _subscribeToUsers();
  }

  // ==========================================
  // LÓGICA DE USUARIOS Y MAPA
  // ==========================================

  void updateZoom(double zoom) {
    if (_currentZoom != zoom) {
      _currentZoom = zoom;
      notifyListeners();
    }
  }

  void loadMockUsers(int count) {
    _currentUsers = List.generate(count, (index) => UserMarkerEntity.mock(index));
    // Al cargar nuevos usuarios, limpiamos los postsData anteriores
    _mockPosts.clear(); 
    notifyListeners(); 
  }

  void updateVisibleUsers(List<UserMarkerEntity> users) {
    _visibleUsers = users;
    notifyListeners(); 
  }

  void _subscribeToUsers() {
    _usersSubscription = getLiveUsersUseCase.execute().listen((users) {
      _isInitialized = true;
      
      // Z-Index: Usuario local al final para que se dibuje arriba
      users.sort((a, b) {
        if (a.id == localUserId) return 1;
        if (b.id == localUserId) return -1;
        return 0;
      });

      _currentUsers = users;

      // Persistencia de posiciones Sunflower para evitar saltos visuales
      for (int i = 0; i < _currentUsers.length; i++) {
        final user = _currentUsers[i];
        if (!_initialSunflowerPositions.containsKey(user.id)) {
          _initialSunflowerPositions[user.id] = 
              SunflowerService.getSunflowerPosition(i, 2.0, mapCenter); 
        }
      }
      
      // Opcional: Si quieres que al llegar datos reales se generen postsData automáticos
      // generateSocialFeed();
      // generateMockFeed();
      
      notifyListeners();
    }, onError: (error) {
      _isInitialized = true;
      notifyListeners();
      print("Error en el stream de usuarios: $error");
    });
  }

  LatLng getAnimatedPosition(int index) {
    if (_currentUsers.isEmpty) return mapCenter;
    final user = _currentUsers[index];

    if (masterController.value >= 1.0) {
      return user.realLocation;
    }

    final sunflowerPos = _initialSunflowerPositions[user.id] ?? mapCenter;
    final double t = masterController.value;

    if (t <= 0.4) {
      double phaseT = Curves.easeOutCubic.transform(t / 0.4);
      return LatLngTween(begin: mapCenter, end: sunflowerPos).lerp(phaseT);
    } else if (t <= 0.5) {
      return sunflowerPos;
    } else {
      double phaseT = Curves.easeInOutExpo.transform((t - 0.5) / 0.5);
      return LatLngTween(begin: sunflowerPos, end: user.realLocation).lerp(phaseT);
    }
  }

  LatLng getUserInitialLocation(int index) {
    final user = _currentUsers[index];
    if (_currentUsers.isEmpty) return mapCenter;
    
    return user.realLocation;
  }

  // ==========================================
  // LÓGICA DE PUBLICACIONES (FEED SOCIAL)
  // ==========================================

  /// Paso 1: Genera la DATA (PostData) simulada para los usuarios.
  /// Asigna postsData aleatoriamente a los usuarios actuales.
  void generateSocialFeed() {
    final random = math.Random();
    
    _currentUsers = _currentUsers.map((user) {
      // 60% de probabilidad de que el usuario tenga postsData
      if (random.nextDouble() < 0.6) {
        final numPosts = random.nextInt(3) + 1; // De 1 a 3 postsData
        final mockPosts = List.generate(numPosts, (i) => PostData(
          id: "${user.id}-post-$i",
          content: "Explorando la zona. Señal detectada en sector ${i * 5} 📍 #TheMapMission",
          imageUrl: "https://picsum.photos/500/300?random=${user.id.hashCode + i}",
          createdAt: DateTime.now().subtract(Duration(minutes: random.nextInt(100))),
        ));
        
        return user.copyWith(postsData: mockPosts);
      }
      return user; 
    }).toList();
    
    // No llamamos notifyListeners aquí, lo llamaremos cuando convirtamos a Widgets
  }

  /// Paso 2 (Global): Convierte TODOS los PostData de todos los usuarios en Widgets.
  /// Ideal para el Feed general de la aplicación.
  void generateMockFeed() {
    if (_mockPosts.isNotEmpty) return;

    // Si ningún usuario tiene postsData, disparamos la generación de datos primero
    if (!_currentUsers.any((u) => u.postsData.isNotEmpty)) {
      generateSocialFeed();
    }

    List<MissionPostCard> allFeedWidgets = [];

    // Recorremos todos los usuarios y extraemos sus postsData reales (PostData)
    for (var user in _currentUsers) {
      for (var postData in user.postsData) {
        allFeedWidgets.add(
          MissionPostCard(
            key: ValueKey(postData.id),
            author: user, // Referencia directa al objeto de dominio
            content: postData.content,
            postImageUrl: postData.imageUrl,
            postTime: postData.createdAt,
          )
        );
      }
    }

    // (Opcional) Ordenar cronológicamente del más reciente al más antiguo
    allFeedWidgets.sort((a, b) => b.postTime.compareTo(a.postTime));

    _mockPosts = allFeedWidgets;
    notifyListeners();
  }

  /// Paso 2 (Individual): Convierte los PostData de UN SOLO usuario en Widgets.
  /// Ideal para ver el perfil de una persona.
  void userPostsToFeed(String userId) {
    try {
      final user = _currentUsers.firstWhere((u) => u.id == userId);

      // Limpiamos y sobreescribimos _mockPosts solo con las de este usuario
      _userMockPosts = user.postsData.map((postData) => MissionPostCard(
        author: user,
        content: postData.content,
        postImageUrl: postData.imageUrl,
        postTime: postData.createdAt,
      )).toList();

      notifyListeners();
    } catch (e) {
      print("Usuario no encontrado o no tiene postsData");
    }
  }

  @override
  void dispose() {
    _usersSubscription?.cancel();
    super.dispose();
  }

  // ==========================================
  // GETTERS PARA LA UI
  // ==========================================

  bool get useHighPerformanceMode => _currentZoom < zoomThreshold;
  bool get isInitialized => _isInitialized;
  List<UserMarkerEntity> get visibleUsers => _visibleUsers;
  List<UserMarkerEntity> get users => _currentUsers;
  List<MissionPostCard> get mockPosts => _mockPosts;
  List<MissionPostCard> get userPosts => _userMockPosts; 
}