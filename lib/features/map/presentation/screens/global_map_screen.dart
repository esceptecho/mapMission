// ignore_for_file: deprecated_member_use

import 'dart:ui';
import 'package:geocoding/geocoding.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'dart:async'; // Necesario para Timer
import 'package:the_mm_app/core/constants/app_constants.dart';
import 'package:the_mm_app/features/map/domain/entities/user_marker_entity.dart';
import 'package:the_mm_app/features/map/presentation/screens/favorites_screen.dart';
import 'package:the_mm_app/features/map/presentation/widgets/image_carrusel_card.dart';
import 'package:the_mm_app/features/map/presentation/widgets/user_card.dart';
import '../bloc/map_animation_provider.dart';
import '../widgets/map_overlay_engine.dart';
import '../../domain/usecases/get_live_users_usecase.dart';
import '../../data/repositories/websocket_map_repository.dart';

// simple local helper that produces a distinct name per index

class GlobalMapScreen extends StatefulWidget {
  const GlobalMapScreen({super.key});

  @override
  State<GlobalMapScreen> createState() => _GlobalMapScreenState();
}

class _GlobalMapScreenState extends State<GlobalMapScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late MapAnimationProvider _animationProvider;
  final MapController _mapController = MapController();
  final String _myId = "0";
  bool _isListVisible = false;
  Timer? _debounce;

  final ValueNotifier<double> _sheetExtent = ValueNotifier(0.1);

  late PageController _pageController;
  Timer? _autoScrollTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();

    // 1. Inicializamos el controlador de animación
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );

    // 2. Inyectamos dependencias (En producción usar GetIt o Riverpod)
    final repository = WebSocketMapRepository();
    final useCase = GetLiveUsersUseCase(repository);

    _animationProvider = MapAnimationProvider(
      getLiveUsersUseCase: useCase,
      masterController: _controller,
      mapCenter: const LatLng(0, 0),
      localUserId: _myId,
    );

    // 3. Iniciamos la secuencia Sunflower -> Real
    _controller.forward();

    _pageController = PageController(
      initialPage: 0,
      viewportFraction:
          0.85, // Esto permite ver un poco de la siguiente tarjeta
    );

    // Configurar el scroll automático
    _startAutoScroll();

    // Generamos los posts una sola vez al cargar la pantalla
    _animationProvider.generateMockFeed();
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      final provider =
          50; // puntos totales que tenemos en el mock (ajusta según tu lógica real)
      if (provider.isNaN) return;

      if (_currentPage < provider - 1) {
        _currentPage++;
      } else {
        _currentPage = 0; // Reiniciar al principio
      }

      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  Future<String> getAddressFromLatLng(double latitude, double longitude) async {
    try {
      // 1. Obtenemos la lista de "Placemarks" (lugares) para esas coordenadas
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];

        // 2. Extraemos ciudad y país
        // 'locality' suele ser la ciudad, 'country' el país
        String city = place.locality ?? "Ciudad desconocida";
        String country = place.country ?? "País desconocido";

        return "$city, $country";
      }
    } catch (e) {
      print("Error en geocoding: $e");
    }
    return "Ubicación no encontrada";
  }

  @override
  void dispose() {
    _controller.dispose();
    _animationProvider.dispose();
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Usamos un Stack para que el UI Overlay flote sobre el mapa
      body: Stack(
        children: [
          ListenableBuilder(
            listenable: _animationProvider,
            builder: (context, child) {
              // Escuchamos el estado de inicialización
              final isReady = _animationProvider.isInitialized;
              return FlutterMap(
                // IMPORTANTE: Quitamos la Key de aquí para evitar que el mapa se reinicie al cambiar de modo
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: const LatLng(0, 0),
                  initialZoom: 3,
                  minZoom: 2,
                  maxZoom: 18,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  cameraConstraint: CameraConstraint.containLatitude(-85, 85),

                  // 3. Escuchamos los cambios de posición para actualizar los usuarios visibles
                  onPositionChanged: (position, hasGesture) {
                    _animationProvider.updateZoom(position.zoom);

                    // Si el timer está corriendo, lo cancelamos
                    if (_debounce?.isActive ?? false) _debounce!.cancel();

                    setState(() {
                      // Esperamos 150ms de "silencio" antes de ejecutar el filtro
                      _debounce = Timer(const Duration(milliseconds: 150), () {
                        final visibleBounds = position
                            .visibleBounds; // En versiones recientes es .bounds o .visibleBounds

                        // Filtramos los usuarios para quedarnos solo con los que están dentro del área visible
                        final visibleUsers = _animationProvider.users.where((
                          user,
                        ) {
                          // Verificamos si la ubicación del usuario está dentro del cuadro visible
                          return visibleBounds.contains(user.realLocation);
                        }).toList();

                        // 3. Actualizamos el provider en tiempo real - ACTUALIZAMOS EL PROVIDER AQUÍ (Fuera del build)
                        _animationProvider.updateVisibleUsers(visibleUsers);
                      });
                    });
                  },
                ),

                children: [
                  AnimatedSwitcher(
                    duration: const Duration(
                      milliseconds: 600,
                    ), // Duración de la transición
                    child: TileLayer(
                      key: ValueKey(
                        isDark,
                      ), // ¡IMPORTANTE! La Key le dice al widget que debe animar el cambio
                      urlTemplate: isDark ? MapThemes.dark : MapThemes.light,
                      userAgentPackageName: 'com.themmapp.app',
                    ),
                  ),

                  // CAPA 1: Puntos masivos (Painter)
                  // Usamos un Opacity o un condicional simple para no destruir el estado del mapa
                  if (_animationProvider.useHighPerformanceMode && isReady)
                    MapOverlayEngine(provider: _animationProvider),

                  // CAPA 2: Clusters y Avatares
                  if (!_animationProvider.useHighPerformanceMode)
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 800),
                      transitionBuilder:
                          (Widget child, Animation<double> animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: child,
                            );
                          },
                      child: MarkerClusterLayerWidget(
                        // La Key se queda solo en la capa, no en el mapa
                        key: const ValueKey('cluster_layer'),
                        options: MarkerClusterLayerOptions(
                          spiderfyCluster: true,
                          maxClusterRadius: 45,
                          size: const Size(40, 40),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(50),
                          showPolygon: false,
                          zoomToBoundsOnClick: true,
                          markers: _buildMarkers(),
                          builder: (context, markers) {
                            return _ClusterWidget(count: markers.length);
                          },
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          // CAPA 1: Filtro de Desenfoque y Opacidad Dinámico
          ValueListenableBuilder<double>(
            valueListenable: _sheetExtent,
            builder: (context, extent, child) {
              double blurValue = (extent - 0.1) * 15; // De 0 a 15 de desenfoque
              double opacity = (extent - 0.1) * 1.5;

              return IgnorePointer(
                ignoring: extent < 0.2,
                child: ClipRect(
                  // Necesario para que el blur no se salga del Stack
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: blurValue.clamp(0, 10),
                      sigmaY: blurValue.clamp(0, 10),
                    ),
                    child: Container(
                      color: Colors.black.withOpacity(opacity.clamp(0.0, 0.7)),
                    ),
                  ),
                ),
              );
            },
          ),

          // El UI Overlay debe estar FUERA del ListenableBuilder del mapa
          // para no re-renderizarse innecesariamente, o dentro de un Stack superior.
          DraggableScrollableSheet(
            initialChildSize: 0.3, // 30% de la pantalla al inicio
            minChildSize: 0.1, // 10% mínimo
            maxChildSize: 0.9, // 90% máximo
            builder: (context, scrollController) {
              // Si la lista de posts generados está vacía, mostramos un indicador o mensaje
              if (_animationProvider.mockPosts.isEmpty) {
                return Container(
                  color: Colors.white,
                  child: const Center(
                    child: Text(
                      "No hay publicaciones recientes en el área.",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                );
              }
              return Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 20,
                  ),
                  itemCount: _animationProvider
                      .mockPosts
                      .length, // Usamos el número real de posts
                  itemBuilder: (context, index) {
                    // LA MAGIA ESTÁ AQUÍ: En lugar de fabricar un MissionPostCard manual y aleatorio,
                    // devolvemos la tarjeta que el Provider ya construyó y vinculó al usuario correspondiente.
                    return _animationProvider.mockPosts[index];
                  },
                ),
              );
            },
          ),
          // LA LISTA (Solo aparece si _isListVisible es true)
          if (_isListVisible)
            // Usamos Flexible para que se adapte al espacio restante sin romper el layout
            Flexible(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 100,
                ),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(1.0),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white10),
                ),
                // Limitamos la altura máxima para que no explote en pantallas pequeñas
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.45,
                ),
                child: ListView(
                  padding: EdgeInsets.zero,
                  shrinkWrap:
                      true, // Mantenlo para que la lista solo ocupe lo que necesita
                  physics:
                      const ClampingScrollPhysics(), // Evita rebotes extraños en columnas
                  // children: _buildUserList().toList(),
                  children: _animationProvider.visibleUsers
                      .map((user) => UserCard(user: user))
                      .toList(),
                ),
              ),
            ),
          // Debajo o sobre el FlutterMap en un Stack
          // Las Cards flotantes
          Positioned(
            bottom: 30, // Separación del borde inferior
            left: 0,
            top: 40,
            child: SizedBox(
              height: 50, // Altura fija necesaria para el ListView horizontal
              child: Consumer<MapAnimationProvider>(
                builder: (context, mapProvider, child) {
                  // DEBUG: Descomenta la siguiente línea para ver en consola si detecta usuarios
                  // print("Usuarios visibles: ${mapProvider.visibleUsers.length}");

                  if (mapProvider.visibleUsers.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    physics:
                        const BouncingScrollPhysics(), // Scroll suave estilo iOS
                    itemCount: mapProvider.visibleUsers.length,
                    itemBuilder: (context, index) {
                      final user = mapProvider.visibleUsers[index];
                      return UserCard(user: user);
                    },
                  );
                },
              ),
            ),
          ),
          _buildUIOverlay(),
        ],
      ),
    );
  }

  List<Marker> _buildMarkers() {
    return List.generate(_animationProvider.users.length, (index) {
      final user = _animationProvider.users[index];
      final isMe = user.id == _animationProvider.localUserId;
      return Marker(
        point: _animationProvider.getAnimatedPosition(index),
        width: isMe ? 70 : 55,
        height: isMe ? 70 : 55,
        alignment: Alignment.center,
        child: _AvatarMarker(url: user.avatarUrl, isMe: isMe, user: user),
      );
    });
  }

  Widget _buildUIOverlay() {
    return Stack(
      children: [
        Positioned(
          top: MediaQuery.of(context).padding.top + 10,
          left: 20,
          right: 20,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Indicador de Estado
              _buildGlassCapsule(
                child: InkWell(
                  onTap: () {
                    // solo cambiamos el estado si hay usuarios visibles
                    if (_animationProvider.visibleUsers.isNotEmpty) {
                      setState(() {
                        _isListVisible =
                            !_isListVisible; // Alterna la visibilidad
                        _animationProvider
                            .visibleUsers
                            .length; // DEBUG: Imprime el número de usuarios visibles al tocar el indicador
                      });
                    } else {
                      // Correcto: Usar showDialog para "empujar" el widget a la pantalla
                      showDialog(
                        context: context,
                        builder: (BuildContext context) {
                          // Usamos StatefulBuilder para que el setState del PageView funcione dentro del diálogo
                          return StatefulBuilder(
                            builder: (context, setDialogState) {
                              return AlertDialog(
                                backgroundColor: Colors.white.withOpacity(0.9),
                                // Quitamos el Flexible y usamos un Container o SizedBox con ancho definido
                                content: SizedBox(
                                  width:
                                      MediaQuery.of(context).size.width *
                                      0.9, // 90% del ancho de pantalla
                                  child: Column(
                                    mainAxisSize: MainAxisSize
                                        .min, // Importante: que la columna no ocupe toda la pantalla
                                    children: [
                                      const SizedBox(height: 12),
                                      Text(
                                        textAlign: .center,
                                        'No hay usuarios visibles en el área actual. Acércate o muévete para descubrir exploradores cercanos.',
                                        style: TextStyle(
                                          background: Paint()
                                            ..color = Colors.white.withOpacity(
                                              0.8,
                                            ),
                                          color: Colors.black54,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      Text(
                                        textAlign: .center,
                                        'Proyectos que te podrían interesar',
                                        style: TextStyle(
                                          color: Colors.black87,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(
                                        height: 350,
                                        child: PageView.builder(
                                          controller: _pageController,
                                          itemCount: 12,
                                          onPageChanged: (index) {
                                            // IMPORTANTE: Usar el setDialogState del StatefulBuilder
                                            setDialogState(() {
                                              _currentPage = index;
                                            });
                                          },
                                          itemBuilder: (context, index) {
                                            // final user = UserMarkerEntity.mock(index);
                                            // Obtenemos el usuario que ya fue creado por el .mock() en el Provider
                                            final user =
                                                _animationProvider.users[index];

                                            return AnimatedBuilder(
                                              animation: _pageController,
                                              builder: (context, child) {
                                                double value = 1.0;
                                                if (_pageController
                                                    .position
                                                    .haveDimensions) {
                                                  value =
                                                      (_pageController.page! -
                                                              index)
                                                          .abs();
                                                  value = (1 - (value * 0.1))
                                                      .clamp(0.9, 1.0);
                                                }
                                                return Transform.scale(
                                                  scale: value,
                                                  child: child,
                                                );
                                              },
                                              child: ImageCarouselCard(
                                                user: user,
                                                imageUrl: user.avatarUrl,
                                                title: user.name,
                                                description:
                                                    'Estado: ${user.isOnline ? "En línea" : "Desconectado"}',
                                                onFollowPressed: () => print(
                                                  'Siguiendo a ${user.name}',
                                                ),
                                                onSavePressed: () => print(
                                                  'Guardado ${user.name}',
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      // Indicador de puntos (Dots)
                                      SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: List.generate(
                                            50, // Numero total de puntos en el mock (ajusta según tu lógica real)
                                            (index) => AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 300,
                                              ),
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 4,
                                                  ),
                                              height: 8,
                                              width: _currentPage == index
                                                  ? 24
                                                  : 8,
                                              decoration: BoxDecoration(
                                                color: _currentPage == index
                                                    ? const Color.fromARGB(
                                                        255,
                                                        90,
                                                        156,
                                                        156,
                                                      )
                                                    : Colors.grey,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    }
                  },

                  child: Row(
                    children: [
                      const Icon(
                        Icons.public,
                        color: Colors.cyanAccent,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "${_animationProvider.visibleUsers.length} usuarios visibles",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Botón de Ayuda o Filtro
              _buildGlassCapsule(
                child: SizedBox(
                  height: 24,
                  width: 24,
                  child: PopupMenuButton<String>(
                    splashRadius:
                        28, // Controla el tamaño del círculo al tocar el icono
                    popUpAnimationStyle: AnimationStyle(
                      curve: Curves.easeInOutQuart, // Efecto de ... al abrir
                      duration: const Duration(milliseconds: 500),
                      reverseCurve: Curves.easeIn, // Efecto al cerrar
                      reverseDuration: const Duration(milliseconds: 200),
                    ),
                    // 1. Bordes redondeados para el menú desplegable
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                    // 2. Reducir el tamaño del botón (el área de toque)
                    padding: EdgeInsets.zero,
                    icon: Container(
                      padding: const EdgeInsets.all(
                        0,
                      ), // Espacio interno del icono
                      decoration: BoxDecoration(
                        color: Colors
                            .transparent, // Fondo opcional para visibilidad
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.filter_list,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    onSelected: (value) {
                      // Manejo de las opciones del menú
                      switch (value) {
                        case 'tema':
                          setState(() {
                            isDark = !isDark; // La lógica que arreglamos antes
                          });
                          break;
                        case 'amigos':
                          // Tu lógica de amigos aquí
                          break;
                        // ... otras opciones
                      }
                    },
                    itemBuilder: (BuildContext context) => [
                      // Opción Dinámica: Cambia texto e icono según el estado
                      PopupMenuItem(
                        padding: EdgeInsets.only(left: 8),
                        value: 'tema',
                        child: Row(
                          children: [
                            Icon(
                              isDark ? Icons.light_mode : Icons.dark_mode,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 10),
                            Text(isDark ? "Modo Claro" : "Modo Oscuro"),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(), // Una línea divisoria estética
                      PopupMenuItem(
                        value: 'amigos',
                        child: ListTile(
                          onTap: () {
                            // Lógica para mostrar amigos
                          },
                          leading: Icon(Icons.people),
                          title: Text("Amigos"),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'favoritos',
                        child: ListTile(
                          onTap: () {
                            // Lógica para mostrar favoritos
                            Navigator.pop(
                              context,
                            ); // Cierra el menú después de seleccionar
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ChangeNotifierProvider.value(
                                  value:
                                      _animationProvider, // La instancia que ya tienes en el Mapa
                                  child: const FavoritesScreen(),
                                ),
                              ),
                            );
                          },
                          leading: Icon(Icons.favorite),
                          title: Text("Favoritos"),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'guardados',
                        child: ListTile(
                          onTap: () {
                            // Lógica para mostrar guardados
                            Navigator.pop(
                              context,
                            ); // Cierra el menú después de seleccionar
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ChangeNotifierProvider.value(
                                  value:
                                      _animationProvider, // La instancia que ya tienes en el Mapa
                                  child:
                                      Placeholder(), // Reutilizamos la pantalla de favoritos para guardados por simplicidad
                                ),
                              ),
                            );
                          },
                          leading: Icon(Icons.bookmark),
                          title: Text("Guardados"),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Widget utilitario para el estilo "Glassmorphism" del Overlay
  Widget _buildGlassCapsule({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.cyanAccent.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: child,
    );
  }
}

// Widget para el grupo de usuarios (Cluster)
class _ClusterWidget extends StatelessWidget {
  final int count;
  const _ClusterWidget({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.cyan.withOpacity(0.9),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Center(
        child: Text(
          '$count',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _AvatarMarker extends StatelessWidget {
  final String url;
  final bool isMe;
  final UserMarkerEntity user; // <--- Recibimos el objeto completo

  const _AvatarMarker({
    required this.url,
    required this.isMe,
    required this.user,
  }); // <--- Requerimos el usuario completo

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          strokeAlign: BorderSide
              .strokeAlignOutside, // Asegura que el borde no recorte el avatar
          color: isMe ? Colors.yellowAccent : Colors.cyanAccent,
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 4, spreadRadius: 1),
        ],
      ),
      child: InkWell(
        onTap: () {
          // Acción al tocar el avatar (ej. mostrar perfil, enviar mensaje, etc.)
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (context) => Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () {
                      // Acción al tocar el avatar en el modal (ej. ver perfil completo)
                      showDialog(
                        context: context,
                        builder: (context) => Dialog(
                          backgroundColor: Colors.transparent,
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Image.network(url, fit: BoxFit.contain),
                          ),
                        ),
                      );
                    },
                    child: CircleAvatar(
                      backgroundImage: NetworkImage(url),
                      radius: 40,
                      backgroundColor: Colors.grey[900],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isMe
                        ? "Tú"
                        : user.name, // <--- Mostramos el nombre real del usuario
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Nivel de Exploración: ${isMe ? 'Avanzado' : 'Intermedio'}",
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      // Acción de enviar mensaje o seguir
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.message, size: 18),
                    label: const Text("Enviar Mensaje"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyanAccent,
                      foregroundColor: Colors.black87,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: 6, // Número de miniaturas de posts recientes
                    itemBuilder: (context, index) {
                      return Container(
                        padding: const EdgeInsets.all(2),
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.grey[800],
                          borderRadius: BorderRadius.circular(8),
                          image: DecorationImage(
                            image: NetworkImage(
                              "https://picsum.photos/200/200?random=$index",
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // VALIDACIÓN DINÁMICA
                  user.postsData.isEmpty
                      ? const Text(
                          "Este explorador no ha compartido señales aún.",
                          style: TextStyle(color: Colors.white54),
                        )
                      : GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                              ),
                          itemCount: user.postsData.length, // Dinámico
                          itemBuilder: (context, index) {
                            final post = user
                                .postsData[index]; // Obtenemos el PostData real
                            return Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                image: DecorationImage(
                                  image: NetworkImage(
                                    post.imageUrl,
                                  ), // Imagen real del post
                                  fit: BoxFit.cover,
                                ),
                              ),
                            );
                          },
                        ),
                ],
              ),
            ),
          );
        },
        child: CircleAvatar(
          backgroundImage: NetworkImage(url),
          radius: isMe ? 30 : 25,
          backgroundColor: Colors.grey[900],
        ),
      ),
    );
  }
}
