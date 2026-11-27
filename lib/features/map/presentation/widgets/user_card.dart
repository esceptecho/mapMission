import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:the_mm_app/features/map/data/repositories/websocket_map_repository.dart';
import 'package:the_mm_app/features/map/domain/entities/user_marker_entity.dart';
import 'package:the_mm_app/features/map/domain/usecases/get_live_users_usecase.dart';
import 'package:the_mm_app/features/map/presentation/bloc/map_animation_provider.dart';

class UserCard extends StatefulWidget {
  final UserMarkerEntity user;

  const UserCard({super.key, required this.user});

  @override
  State<UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<UserCard> with SingleTickerProviderStateMixin {
  late MapAnimationProvider _controller;
  final String _myId = "0";

  @override
  void initState() {
    super.initState();
    // 2. Inyectamos dependencias (En producción usar GetIt o Riverpod)
    final repository = WebSocketMapRepository();
    final useCase = GetLiveUsersUseCase(repository);
    // 1. Inicializamos el controlador de animación
    _controller = MapAnimationProvider(
      getLiveUsersUseCase: useCase,
      masterController: AnimationController(
        vsync: this,
        duration: const Duration(seconds: 6),
      ),
      mapCenter: const LatLng(0, 0),
      localUserId: _myId,
    );

    

    // Generamos los posts una sola vez al cargar la pantalla
    _controller.generateMockFeed();
  }
  
  @override
  Widget build(BuildContext context) {
    // Supongamos que user.isOnline es un booleano que ya tienes
    final bool isOnline = widget.user.isOnline;
    
    final isMe = widget.user.id == _controller.localUserId;

    final mockUserPosts = _controller.userPosts.where((post) => post.author.id == widget.user.id).toList();

    return Slidable(
        // Specify a key if the Slidable is dismissible.
        key: ValueKey(widget.user.id),

        // The start action pane is the one at the left or the top side.
        startActionPane: ActionPane(
          // A motion is a widget used to control how the pane animates.
          motion: const BehindMotion(),

          // A pane can dismiss the Slidable.
          dismissible: DismissiblePane(onDismissed: () {}),

          // All actions are defined in the children parameter.
          children: [
            // A SlidableAction can have an icon and/or a label.
            SlidableAction(
              onPressed: (context) {
                print('Delete pressed for user: ${widget.user.id}');
              },
              backgroundColor: const Color(0xFFFE4A49),
              foregroundColor: Colors.white,
              icon: Icons.delete,
              label: 'Delete', 
            ),
            isMe ? const SizedBox() : SlidableAction(
              // An action can be bigger than the others.
              flex: 2,
              onPressed: (context) {
                print('Follow pressed for user: ${widget.user.id}');
              },
              backgroundColor: const Color.fromARGB(255, 58, 6, 82),
              foregroundColor: Colors.white,
              icon: Icons.person_add,
              label: 'Follow',
            ),
            isMe ? const SizedBox() : SlidableAction(
              // An action can be bigger than the others.
              flex: 2,
              onPressed: (context) {
                print('Follow pressed for user: ${widget.user.id}');
              },
              backgroundColor: const Color.fromARGB(255, 4, 42, 77),
              foregroundColor: Colors.white,
              icon: Icons.share,
              label: 'share',
            ),
          ],
        ),

        // The end action pane is the one at the right or the bottom side.
        endActionPane: ActionPane(
          
          motion: ScrollMotion(),
          children: [
            isMe ? const SizedBox() : SlidableAction(
              onPressed: (context) {
                openChat();
              },
              backgroundColor: const Color(0xFF0392CF),
              foregroundColor: Colors.white,
              icon: Icons.chat, 
              label: 'Chat',
            ),
             SlidableAction(
              onPressed: (context) {
                openProfile();
              },
              backgroundColor: const Color(0xFF7BC043),
              foregroundColor: Colors.white,
              icon: Icons.person,
              label: 'Profile',
            ),
          ],
        ),

        // The child of the Slidable is what the user sees when the
        // component is not dragged.
        child: Padding(
        padding: EdgeInsets.all(12.0),
        child: Row(
          children: [
            // Avatar con indicador de estado
            Stack(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.grey[200],
                  backgroundImage: NetworkImage(widget.user.avatarUrl),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Transform(
                    // Aquí puedes ajustar la escala del indicador según el zoom o mantenerlo constante
                    // Este widget se puede mejorar para que también cambie de tamaño o forma según el zoom, pero por ahora lo dejamos fijo
                    transform: Matrix4.identity()..scaleByDouble(1.0, 1.0, 1.0, 1.0), // Escala el indicador
                    child: Container(
                      height: 16,
                      width: 16,
                      decoration: BoxDecoration(
                        color: isOnline ? Colors.green : Colors.grey,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            // Información del usuario
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text( isMe ? "${widget.user.name} (Tú)" : widget.user.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color.fromARGB(255, 173, 200, 207),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    style: ButtonStyle(
                      padding: WidgetStateProperty.all<EdgeInsets>(EdgeInsets.zero),
                      minimumSize: WidgetStateProperty.all<Size>(const Size(0, 0)),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () {
                      // Acción: p.ej. mostrar detalles del usuario o iniciar chat
                    },
                    child: Text(
                      isOnline ? 'En línea' : 'Desconectado',
                      style: TextStyle(
                        fontSize: 13,
                        color: isOnline ? const Color.fromARGB(255, 77, 197, 83) : Colors.grey[600],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            FloatingActionButton(
              onPressed: () {
                print('Acción rápida para ${widget.user.name}');
              },
              backgroundColor: const Color.fromARGB(106, 5, 130, 134),
              child: Text(widget.user.postsData.length.toString(), style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      )
    );
  }
  void openProfile() {
    // Aquí iría la lógica para abrir el perfil del usuario
    // Acción al tocar el avatar (ej. mostrar perfil, enviar mensaje, etc.)
      final user = widget.user;
      bool isMe = user.id == _controller.localUserId;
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
                            child: Image.network(user.avatarUrl, fit: BoxFit.contain),
                          ),
                        ),
                      );
                    },
                    child: CircleAvatar(
                      backgroundImage: NetworkImage(user.avatarUrl),
                      radius: 40,
                      backgroundColor: Colors.grey[900],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isMe ? "Tú" : widget.user.name,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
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
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 12),

    
              // VALIDACIÓN DINÁMICA
              user.postsData.isEmpty 
                ? const Text("Este explorador no ha compartido señales aún.", 
                      style: TextStyle(color: Colors.white54))
                : CustomScrollView(
                    slivers: [
                      // Otros elementos como el encabezado del perfil
                      SliverToBoxAdapter(child: HeaderWidget()), 
                      
                      // El Grid que se extiende automáticamente
                      SliverPadding(
                        padding: const EdgeInsets.all(8),
                        sliver: SliverGrid(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final post = user.postsData[index];
                              return Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  image: DecorationImage(
                                    image: NetworkImage(post.imageUrl),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              );
                            },
                            childCount: user.postsData.length,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
  }

  Widget HeaderWidget() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        "Señales Compartidas",
        style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  void openChat() {
    // Aquí iría la lógica para abrir el chat con el usuario
    print('Abriendo chat con ${widget.user.name}');
  }
}