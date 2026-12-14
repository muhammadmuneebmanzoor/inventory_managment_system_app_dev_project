import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';
import 'welcome_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://qpqcpyibvkvownnuoboo.supabase.co',
    publishableKey: 'sb_publishable_GCd8VaTEOrY_4-ypBkVi-g_PigT22wy',
  );

  runApp(const MKInventoryApp());
}

class MKInventoryApp extends StatelessWidget {
  const MKInventoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'M&K Inventory Management System',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const WelcomePage(),
    );
  }
}
