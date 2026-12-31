import 'package:material_ui/material_ui.dart';

import 'authentification.dart';
import 'composants.dart';
import 'connexion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // requis avant d'appeler Firebase
  runApp(AssortisApp(auth: await demarrerAuthentification()));
}

class AssortisApp extends StatelessWidget {
  final Authentification? auth;
  const AssortisApp({super.key, required this.auth});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Assortis',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        scrollBehavior: const DefilementPartout(),
        home: Porte(auth: auth),
      );
}
