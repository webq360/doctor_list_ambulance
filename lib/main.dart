import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/auth_provider.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const AmbulanceUserApp(),
    ),
  );
}

class AmbulanceUserApp extends StatelessWidget {
  const AmbulanceUserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ambulance Driver',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF6B35)),
        useMaterial3: true,
      ),
      home: const _AppRouter(),
    );
  }
}

class _AppRouter extends StatefulWidget {
  const _AppRouter();

  @override
  State<_AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<_AppRouter> {
  bool? _loggedIn;

  @override
  void initState() {
    super.initState();
    context.read<AuthProvider>().isLoggedIn().then((v) {
      if (mounted) setState(() => _loggedIn = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loggedIn == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFFF6B35),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    final auth = context.watch<AuthProvider>();

    // Detect logout
    if (_loggedIn == true && auth.user == null && !auth.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _loggedIn = false);
      });
    }

    if (_loggedIn == true) return const HomeScreen();
    return LoginScreen(onLogin: () => setState(() => _loggedIn = true));
  }
}
