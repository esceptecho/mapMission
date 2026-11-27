import 'package:material_ui/material_ui.dart';
import 'package:the_mm_app/features/map/presentation/bloc/map_animation_provider.dart';
import 'package:the_mm_app/features/map/presentation/widgets/image_carrusel_card.dart';
import 'dart:async';
import 'package:provider/provider.dart';
// Asegúrate de importar tu MapAnimationProvider e ImageCarouselCard

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late PageController _pageController;
  Timer? _autoScrollTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: 0,
      viewportFraction: 0.85, // Esto permite ver un poco de la siguiente tarjeta
    );

    // Configurar el scroll automático
    _startAutoScroll();
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      final provider = Provider.of<MapAnimationProvider>(context, listen: false);
      if (provider.visibleUsers.isEmpty) return;

      if (_currentPage < provider.visibleUsers.length - 1) {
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

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Usuarios Favoritos', 
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Consumer<MapAnimationProvider>(
        builder: (context, provider, child) {
          final users = provider.users;

          if (users.isEmpty) {
            return const Center(
              child: Text('No hay usuarios visibles en el área'),
            );
          }

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 350, // Altura suficiente para el ImageCarouselCard
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: users.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return AnimatedBuilder(
                      animation: _pageController,
                      builder: (context, child) {
                        // Efecto de escala para la tarjeta central
                        double value = 1.0;
                        if (_pageController.position.haveDimensions) {
                          value = (_pageController.page! - index).abs();
                          value = (1 - (value * 0.1)).clamp(0.9, 1.0);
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
                        description: 'Estado: ${user.isOnline ? "En línea" : "Desconectado"}',
                        onFollowPressed: () => print('Siguiendo a ${user.name}'),
                        onSavePressed: () => print('Guardado ${user.name}'),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              // Indicador de puntos (Dots)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  users.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 8,
                    width: _currentPage == index ? 24 : 8,
                    decoration: BoxDecoration(
                      color: _currentPage == index ? Colors.blueAccent : Colors.grey,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
