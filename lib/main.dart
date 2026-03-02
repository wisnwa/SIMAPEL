import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'admin_main_layout.dart';
import 'login_screen.dart';
import 'submission.dart';
import 'tracking_pengajuan_screens.dart';
import 'landing_page.dart';
import 'hasil_tracking_screens.dart';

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
        fontFamily: 'Poppins', // Opsional: jika Anda menggunakan font kustom
      ),
      // Halaman pertama yang muncul saat web dibuka
      initialRoute: '/',

      // Mendaftarkan rute navigasi
      routes: {
        '/': (context) => LandingPage(),
        '/admin_dashboard': (context) => const AdminMainLayout(),
        '/form_pengajuan': (context) => const FormPengajuanMagang(),
        '/tracking': (context) => const TrackingPengajuanScreen(),
        '/login': (context) => const LoginScreen(),
      },
    );
  }
}
