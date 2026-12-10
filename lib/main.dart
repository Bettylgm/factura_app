import 'package:flutter/material.dart';

import 'core/api_client.dart';
import 'core/session.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/recuperar_screen.dart';
import 'screens/auth/registro_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Session.instance.cargar();
  runApp(const FacturaApp());
}

class FacturaApp extends StatelessWidget {
  const FacturaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const semilla = Color(0xFF0B5FFF);
    return MaterialApp(
      title: 'Facturación Electrónica',
      debugShowCheckedModeBanner: false,
      navigatorKey: ApiClient.navigatorKey,
      theme: ThemeData(
        colorSchemeSeed: semilla,
        useMaterial3: true,
        inputDecorationTheme:
            const InputDecorationTheme(border: OutlineInputBorder()),
      ),

      darkTheme: ThemeData(
        colorSchemeSeed: semilla,
        brightness: Brightness.dark,
        useMaterial3: true,
        inputDecorationTheme:
            const InputDecorationTheme(border: OutlineInputBorder()),
      ),
      themeMode: ThemeMode.system,
      initialRoute: Session.instance.iniciada ? '/home' : '/login',
      routes: {
        '/login': (_) => const LoginScreen(),
        '/registro': (_) => const RegistroScreen(),
        '/recuperar': (_) => const RecuperarScreen(),
        '/home': (_) => const HomeScreen(),
      },
    );
  }
}