import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:super_admin_web/core/theme/super_admin_theme.dart';
import 'package:super_admin_web/ui/super_admin_shell.dart';
import '../firebase_options.dart'; // We will copy this from admin_web

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SuperAdminApp());
}

class SuperAdminApp extends StatelessWidget {
  const SuperAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OrangeCrush Super Admin',
      debugShowCheckedModeBanner: false,
      theme: SuperAdminTheme.darkTheme,
      home: const SuperAdminShell(),
    );
  }
}
