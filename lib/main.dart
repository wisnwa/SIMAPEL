import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// Import Layout & Screens
import 'admin_main_layout.dart';
import 'login_screen.dart';
import 'submission.dart';
import 'tracking_pengajuan_screens.dart';
import 'landing_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SIMAPEL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0077B6)),
        useMaterial3: true,
        fontFamily: 'Poppins',
      ),
      // Halaman pertama
      initialRoute: '/',

      // Rute Statis (Tanpa Parameter)
      routes: {
        '/': (context) => const LandingPage(),
        '/form_pengajuan': (context) => const FormPengajuanMagang(),
        '/tracking': (context) => const TrackingPengajuanScreen(),
        '/login': (context) => const LoginScreen(),
      },

      // Rute Dinamis (Untuk menangani data Login ke Dashboard)
      onGenerateRoute: (settings) {
        if (settings.name == '/admin_dashboard') {
          // Mengambil email yang dikirim dari LoginScreen
          final email = settings.arguments as String? ?? '';

          return MaterialPageRoute(
            builder: (context) => AdminMainLayout(adminEmail: email),
          );
        }
        return null;
      },
    );
  }
}
