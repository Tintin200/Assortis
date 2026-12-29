import 'package:material_ui/material_ui.dart';

import 'accueil.dart';
import 'composants.dart';

void main() => runApp(const AssortisApp());

class AssortisApp extends StatelessWidget {
  const AssortisApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Assortis',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        scrollBehavior: const DefilementPartout(),
        home: const Accueil(),
      );
}
