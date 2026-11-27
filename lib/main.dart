import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:latlong2/latlong.dart';

// Importaciones siguiendo la estructura de carpetas "Feature-First"
import 'features/map/data/repositories/websocket_map_repository.dart';
import 'features/map/domain/usecases/get_live_users_usecase.dart';
import 'features/map/presentation/bloc/map_animation_provider.dart';
import 'features/map/presentation/screens/global_map_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Inicialización de la capa de Datos
  final mapRepository = WebSocketMapRepository();

  // 2. Inicialización de la capa de Dominio (Casos de Uso)
  final getLiveUsersUseCase = GetLiveUsersUseCase(mapRepository);

  runApp(
    MultiProvider(
      providers: [
        // Usamos un Provider simple para el UseCase (no cambia en el tiempo)
        Provider.value(value: getLiveUsersUseCase),
      ],
      child: const GlobalMapApp(),
    ),
  );
}

class GlobalMapApp extends StatelessWidget {
  const GlobalMapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'The Map Mission - Flutter Edition',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.cyan,
      ),
      home: const MapProviderInjector(),
    );
  }
}

/// Este widget actúa como puente para inyectar el [MapAnimationProvider] 
/// una vez que el contexto de la app está listo.
class MapProviderInjector extends StatefulWidget {
  const MapProviderInjector({super.key});

  @override
  State<MapProviderInjector> createState() => _MapProviderInjectorState();
}

class _MapProviderInjectorState extends State<MapProviderInjector> 
    with SingleTickerProviderStateMixin {
  
  late AnimationController _masterController;

  @override
  void initState() {
    super.initState();
    _masterController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8), // Duración total de la coreografía
    );
  }

  @override
  void dispose() {
    _masterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Obtenemos el UseCase inyectado en el main
    final useCase = context.read<GetLiveUsersUseCase>();

    return ChangeNotifierProvider(
      create: (_) => MapAnimationProvider(
        getLiveUsersUseCase: useCase,
        masterController: _masterController,
        mapCenter: const LatLng(0, 0),
        localUserId: "0", // ID del usuario local (tú)
      ),
      child: const GlobalMapScreen(),
    );
  }
}