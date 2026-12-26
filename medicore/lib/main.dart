import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'app_shell.dart';
import 'firebase_options.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MediCoreApp());
}

/// Root Medi Core customer application widget.
class MediCoreApp extends StatefulWidget {
  const MediCoreApp({super.key, this.initialState});

  final AppState? initialState;

  @override
  State<MediCoreApp> createState() => _MediCoreAppState();
}

class _MediCoreAppState extends State<MediCoreApp> {
  late final AppState _state;

  @override
  void initState() {
    super.initState();
    _state = widget.initialState ?? AppState();
  }

  @override
  void dispose() {
    if (widget.initialState == null) {
      _state.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      state: _state,
      child: MaterialApp(
        title: 'Medi Core — Your Health, Delivered.',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const AppShell(),
      ),
    );
  }
}
