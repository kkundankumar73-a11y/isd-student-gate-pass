import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/gate_pass_store.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final persistencePath =
      '${Directory.systemTemp.path}/isd_gate_pass_store.json';
  final store = GatePassStore(persistencePath: persistencePath);
  await store.loadFromDisk();
  runApp(IsdGatePassApp(store: store));
}

class IsdGatePassApp extends StatelessWidget {
  final GatePassStore store;
  const IsdGatePassApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'ISD Student Gate Pass',
          debugShowCheckedModeBanner: false,
          theme: IsdTheme.buildTheme(),
          home: store.isLoggedIn
              ? HomeShell(store: store)
              : LoginScreen(store: store),
        );
      },
    );
  }
}
