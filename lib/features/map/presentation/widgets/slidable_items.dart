
import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:the_mm_app/features/map/data/repositories/websocket_map_repository.dart';
import 'package:the_mm_app/features/map/domain/entities/user_marker_entity.dart';
import 'package:the_mm_app/features/map/domain/usecases/get_live_users_usecase.dart';
import 'package:the_mm_app/features/map/presentation/bloc/map_animation_provider.dart';

class SlidableItems extends StatefulWidget {
  final UserMarkerEntity user;

  const SlidableItems({super.key, required this.user});

  @override
  State<SlidableItems> createState() => _SlidableItemsState();
}

class _SlidableItemsState extends State<SlidableItems> with SingleTickerProviderStateMixin {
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
    

     return Slidable(
        // Specify a key if the Slidable is dismissible.
        key: ValueKey(widget.user.id),

        // The start action pane is the one at the left or the top side.
        startActionPane: ActionPane(
          // A motion is a widget used to control how the pane animates.
          motion: const ScrollMotion(),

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
            SlidableAction(
              
              onPressed: (context) {
                print('Archive pressed for user: ${widget.user.id}');
              },
              backgroundColor: Color(0xFF7BC043),
              foregroundColor: Colors.white,
              icon: Icons.archive,
              label: 'Archive',
            ),
            SlidableAction(
              onPressed: (context) {
                print('Save pressed for user: ${widget.user.id}');
              },
              backgroundColor: const Color(0xFF0392CF),
              foregroundColor: Colors.white,
              icon: Icons.save,
              label: 'Save',
            ),


            
          ],
        ),

        // The end action pane is the one at the right or the bottom side.
        endActionPane: ActionPane(
          
          motion: ScrollMotion(),
          children: [
            isMe ? const SizedBox() : SlidableAction(
              onPressed: (context) {
                print('Chat pressed for user: ${widget.user.id}');
              },
              backgroundColor: const Color(0xFF0392CF),
              foregroundColor: Colors.white,
              icon: Icons.chat, 
              label: 'Chat',
            ),
             isMe ? const SizedBox() : SlidableAction(
              onPressed: (context) {
                print('Profile pressed for user: ${widget.user.id}');
              },
              backgroundColor: const Color(0xFF7BC043),
              foregroundColor: Colors.white,
              icon: Icons.person,
              label: 'Profile',
            ),
            isMe ? const SizedBox() : SlidableAction(
              // An action can be bigger than the others.
              // flex: 2,
              onPressed: (context) {
                print('Follow pressed for user: ${widget.user.id}');
              },
              backgroundColor: const Color.fromARGB(255, 254, 73, 215),
              foregroundColor: Colors.white,
              icon: Icons.person_add,
              label: 'Follow',
            ),
            SlidableAction(
              onPressed: (context) {
                print('Delete pressed for user: ${widget.user.id}');
              },
              backgroundColor: const Color(0xFF21B7CA),
              foregroundColor: Colors.white,
              icon: Icons.share,
              label: 'Share',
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
              backgroundColor: const Color(0xFF0392CF),
              child: const Icon(Icons.message, color: Colors.white),
            ),
          ],
        ),
      )
      );
  }
}