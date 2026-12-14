import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/setup_screen.dart';
import 'services/iglesia_service.dart';
import 'services/firestore_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  try {
    await initializeDateFormatting('es', null);
  } catch (_) {}

  // Personalización de ErrorWidget para evitar pantallas grises silenciosas
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  size: 48, color: AppColors.error),
              const SizedBox(height: 14),
              const Text(
                'Ocurrió un problema visual al cargar',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textoPrimario),
              ),
              const SizedBox(height: 8),
              Text(
                '${details.exception}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textoSecundario),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  };

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Esdra',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.tema,
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: AppColors.fondoPrincipal,
              body: Center(
                child: CircularProgressIndicator(
                    color: AppColors.acento),
              ),
            );
          }
          if (snapshot.hasData) {
            return FutureBuilder(
              future: IglesiaService().getUsuario(),
              builder: (context, userSnap) {
                if (userSnap.connectionState ==
                    ConnectionState.waiting) {
                  return const Scaffold(
                    backgroundColor: AppColors.fondoPrincipal,
                    body: Center(
                      child: CircularProgressIndicator(
                          color: AppColors.acento),
                    ),
                  );
                }
                final usuario = userSnap.data;
                final iglesiaId = usuario?.iglesiaId;
                if (iglesiaId == null || iglesiaId.isEmpty) {
                  FirestoreService.iglesiaIdActual = null;
                  return SetupScreen();
                }
                // Se establece SIEMPRE aquí, tanto en login activo como
                // al reabrir la app con una sesión ya guardada, para
                // que ninguna pantalla consulte Firestore con un
                // iglesiaId desactualizado o vacío.
                FirestoreService.iglesiaIdActual = iglesiaId;
                return const HomeScreen();
              },
            );
          }
          FirestoreService.iglesiaIdActual = null;
          return const LoginScreen();
        },
      ),
    );
  }
}