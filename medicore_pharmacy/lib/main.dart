import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'core/app_theme.dart';
import 'firebase_options.dart';
import 'screens/delivery_shell.dart';
import 'screens/login_screen.dart';
import 'screens/pharmacy_shell.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const PharmacyApp());
}

class PharmacyApp extends StatelessWidget {
  const PharmacyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medi Core Ops',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PartnerSessionInfo?>(
      future: AuthService.instance.fetchCurrentSession(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final session = snapshot.data;
        if (session != null && session.isApproved) {
          if (session.isPharmacy) return const PharmacyShell();
          if (session.isDeliveryPartner) return const DeliveryShell();
        }
        return const LoginScreen();
      },
    );
  }
}
