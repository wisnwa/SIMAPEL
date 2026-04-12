import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:intl/date_symbol_data_local.dart'; // 1. Import library ini

// Import Layout & Screens
import 'admin_main_layout.dart';
import 'login_screen.dart';
import 'submission.dart';
import 'tracking_pengajuan_screens.dart';
import 'landing_page.dart';

// --- TAMBAHAN IMPORT UNTUK USER ---
import 'user/user_dashboard_screen.dart'; 
import 'user/user_face_registration_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Inisialisasi data format tanggal untuk bahasa Indonesia ('id_ID')
  // Ini harus dipanggil sebelum runApp agar DateFormat tidak error
  await initializeDateFormatting('id_ID', null);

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

      // Rute Statis (Tanpa bawaan parameter)
      routes: {
        '/': (context) => const LandingPage(),
        '/form_pengajuan': (context) => const FormPengajuanMagang(),
        '/tracking': (context) => const TrackingPengajuanScreen(),
        '/login': (context) => const LoginScreen(),
      },

      // Rute Dinamis (Menerima bawaan parameter dari halaman sebelumnya)
      onGenerateRoute: (settings) {
        // --- ROUTING DASHBOARD ADMIN ---
        if (settings.name == '/admin_dashboard') {
          final email = settings.arguments as String? ?? '';
          return MaterialPageRoute(
            builder: (context) => AdminMainLayout(adminEmail: email),
          );
        }
        // --- ROUTING DASHBOARD USER ---
        else if (settings.name == '/user_dashboard') {
          final String userId = settings.arguments as String? ?? '';
          return MaterialPageRoute(builder: (context) => UserDashboardScreen(userId: userId));
        }
        // --- ROUTING REGISTRASI WAJAH AWAL USER ---
        else if (settings.name == '/user_face_registration') {
          final String userId = settings.arguments as String? ?? '';
          return MaterialPageRoute(builder: (context) => UserFaceRegistrationScreen(userId: userId));
        }
        
        // Jika rute tidak ditemukan
        return null;
      },
    );
  }
}