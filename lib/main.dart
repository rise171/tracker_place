import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/supabase.dart';
import 'services/auth_service.dart';
import 'services/place_services.dart';
import 'services/photo_services.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/favourite_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/place/add_place_screen.dart';
import 'screens/place/place_details_screen.dart';
import 'models/place.dart'; // Добавлен импорт модели Place

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseClientProvider.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (_) => AuthService()),
        Provider(create: (_) => PlaceService()),
        Provider(create: (_) => PhotoService()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Твое Место',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          useMaterial3: true,
        ),
        initialRoute: '/login',
        routes: {
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/home': (context) => const HomeScreen(),
          '/favorites': (context) => const FavouriteScreen(),
          '/profile': (context) => const ProfileScreen(),
          '/add-place': (context) => const AddPlaceScreen(),
          '/place-details': (context) {
            final args = ModalRoute.of(context)!.settings.arguments;
            if (args is Place) {
              return PlaceDetailsScreen(place: args);
            } else {
              // Возвращаем на домашний экран если аргументы неверные
              return const HomeScreen();
            }
          },
        },
        onUnknownRoute: (settings) {
          // При неизвестном маршруте возвращаем на домашний экран
          return MaterialPageRoute(
            builder: (context) => const HomeScreen(),
          );
        },
      ),
    );
  }
}