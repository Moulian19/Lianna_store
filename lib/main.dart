import 'package:flutter/material.dart';
import 'package:invoice_store/frontend/screens/storefront_screen.dart';
import 'package:invoice_store/backend/services/supabase_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  runApp(const LiasStoreFrontApp());
}

class LiasStoreFrontApp extends StatelessWidget {
  const LiasStoreFrontApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Lianna Store — Katalog Aplikasi",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFAF6F2),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFA64468),
          primary: const Color(0xFFA64468),
        ),
        useMaterial3: true,
      ),
      home: const StorefrontScreen(),
    );
  }
}
