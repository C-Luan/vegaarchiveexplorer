import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/api_client.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/login_page.dart';
import 'features/fs/fs_provider.dart';
import 'features/fs/file_manager_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Interceptor será configurado quando o token for setado.
  ApiClient(); 
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => FsProvider()),
      ],
      child: const FileManagerApp(),
    ),
  );
}

class FileManagerApp extends StatelessWidget {
  const FileManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Área do Colaborador',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: false,
        primaryColor: const Color(0xFF1a4a80),
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
      ),
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          return auth.isAuthenticated
              ? const FileManagerPage()
              : const LoginPage();
        },
      ),
    );
  }
}
