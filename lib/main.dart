// ÉTAPE 5 : le point de départ de l'app.
//
// En Flutter, tout est un widget : un texte, un bouton, un écran, l'app
// elle-même. On les emboîte les uns dans les autres, comme des balises HTML.

import 'dart:ui'; // PointerDeviceKind

import 'package:flutter/material.dart';

import 'screens/produits_screen.dart';

// `main` est la première fonction exécutée. `runApp` affiche le widget donné.
void main() {
  runApp(const BoutiqueApp());
}

// StatelessWidget : un widget sans mémoire. Il décrit seulement ce qu'il
// affiche, dans sa méthode `build`.
class BoutiqueApp extends StatelessWidget {
  const BoutiqueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Maison Brume',
      debugShowCheckedModeBanner: false,
      // Sur ordinateur, la souris peut aussi tirer les listes, comme un doigt.
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      // Le thème : une couleur de départ, et Flutter en déduit toute la palette.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2F5D50)),
      ),
      // Le premier écran affiché.
      home: const ProduitsScreen(),
    );
  }
}
