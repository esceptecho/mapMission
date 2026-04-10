// ignore_for_file: deprecated_member_use
// Widget (MissionPostCard)	Recibe un UserMarkerEntity y solo se encarga de pintarlo bonito.

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:the_mm_app/features/map/domain/entities/user_marker_entity.dart';
import 'package:timeago/timeago.dart' as timeago;

class MissionPostCard extends StatelessWidget {
  // En lugar de username y avatarUrl por separado, usamos la entidad
  final UserMarkerEntity author;
  final String content;
  final String postImageUrl;
  final DateTime postTime;

  MissionPostCard({
    super.key,
    required this.author, // Pasamos el usuario completo
    required this.content,
    required this.postImageUrl,
    DateTime? postTime,
  }) : postTime = postTime ?? _generateRandomPastDate();

  // Función para generar fechas aleatorias en el pasado
  static DateTime _generateRandomPastDate() {
    final random = Random();
    // Genera un número de minutos aleatorio entre 1 y 10,000 (aprox una semana)
    return DateTime.now().subtract(Duration(minutes: random.nextInt(10000)));
  }

  // Convertir a String para usar en la UI
  String get timeAgo => timeago.format(postTime, locale: 'es');

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.black87, // Fondo semi-transparente
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Cabecera: Avatar + Nombre + Tiempo
          ListTile(
            leading: GestureDetector(
              onTap: () => openAuthorProfile(context), // Acción al hacer tap en el avatar
              child: CircleAvatar(
                backgroundImage: NetworkImage(
                  author.avatarUrl,
                ), // Usamos el avatar del usuario
                radius: 20,
              ),
            ),
            title: Text(
              author.name, // Usamos el nombre del usuario completo desde la entidad
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              timeAgo,
              style: TextStyle(
                color: Colors.cyanAccent.withOpacity(0.6),
                fontSize: 11,
              ),
            ),

            trailing: Text(
              author.postsData.length
                  .toString(), // Mostramos el ID del usuario para depuración (puedes quitarlo en producción)
              style: TextStyle(
                color: Colors.cyanAccent.withOpacity(0.6),
                fontSize: 11,
              ),
            ),
          ),
          // 2. Contenido de Texto
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              content,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),

          // 3. Imagen de la Publicación
          Padding(
            padding: const EdgeInsets.all(12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: GestureDetector(
                onTap: () {
                  // Acción al hacer tap (ej. abrir imagen en pantalla completa)
                  showDialog(
                    context: context,
                    builder: (context) => Dialog(
                      backgroundColor: Colors.transparent,
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Image.network(postImageUrl, fit: BoxFit.contain),
                      ),
                    ),
                  );
                },
                child: Image.network(
                  postImageUrl,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: 200,
                  // Placeholder mientras carga
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      height: 200,
                      color: Colors.white10,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  },
                ),
                onLongPress: () {
                  // Acción al hacer long press (ej. mostrar opciones)
                  openPostOptions(context);
                },
              ),
            ),
          ),

          // 4. Barra de Interacción (Opcional, para realismo)
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
            child: Row(
              children: [
                _buildActionButton(Icons.favorite_border, "24"),
                const SizedBox(width: 20),
                _buildActionButton(Icons.chat_bubble_outline, "12"),
                const Spacer(),
                const Icon(
                  Icons.bookmark_border,
                  color: Colors.white54,
                  size: 20,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String count) {
    return Row(
      children: [
        Icon(icon, color: Colors.cyanAccent, size: 18),
        const SizedBox(width: 6),
        Text(
          count,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ],
    );
  }

  void openAuthorProfile(BuildContext context) {
    // Aquí podrías navegar a una pantalla de perfil del autor, pasando su ID o entidad completa
    // Navigator.push(context, MaterialPageRoute(builder: (_) => AuthorProfileScreen(authorId: author.id)));
      // Acción al hacer long press (ej. mostrar opciones)
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.black87,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    "${author.name}'s Galery",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                onTap: () {
                  // Lógica para reportar la imagen
                  Navigator.pop(context);
                },
                subtitle: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: author
                      .postsData
                      .length, // Número de miniaturas de posts recientes
                  itemBuilder: (context, index) {
                    return Container(
                      padding: const EdgeInsets.all(2),
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.grey[800],
                        borderRadius: BorderRadius.circular(8),
                        image: DecorationImage(
                          image: author.postsData[index].imageUrl.isNotEmpty
                              ? NetworkImage(author.postsData[index].imageUrl)
                              : const NetworkImage(
                                  "https://via.placeholder.com/150",
                                ), // Placeholder si no hay imagen
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
  }

void openPostOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black87,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.download, color: Colors.white),
              title: const Text(
                "Descargar Imagen",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                // Lógica para descargar la imagen
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share, color: Colors.white),
              title: const Text(
                "Compartir",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                // Lógica para compartir la imagen
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.link, color: Colors.white),
              title: const Text(
                "Copiar Enlace",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                // Lógica para copiar el enlace de la imagen
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.report, color: Colors.redAccent),
              title: const Text(
                "Reportar Contenido",
                style: TextStyle(color: Colors.redAccent),
              ),
              onTap: () {
                // Lógica para reportar la imagen
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

}
