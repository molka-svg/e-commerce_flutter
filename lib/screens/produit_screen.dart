// La fiche d'un produit : on y arrive en touchant une carte de la liste.
//
// StatelessWidget : la fiche n'a rien à retenir, elle affiche seulement
// le produit qu'on lui donne. Aucune nouvelle requête n'est nécessaire.

import 'package:flutter/material.dart';

import '../models/produit.dart';
import 'produits_screen.dart'; // pour réutiliser ImageProduit

class ProduitScreen extends StatelessWidget {
  final Produit produit;

  const ProduitScreen({super.key, required this.produit});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(produit.nom)),
      // ListView et pas Column : une longue description peut défiler.
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Center : sinon ListView étire l'image sur toute la largeur.
          Center(
            // Même tag que dans la liste : l'image glisse depuis la carte.
            child: Hero(
              tag: 'produit-${produit.id}',
              child: ImageProduit(adresse: produit.grandeImage, taille: 300),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            produit.nom,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            produit.aDesOptions ? 'À partir de ${produit.prix}' : produit.prix,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(produit.disponibilite),
          const SizedBox(height: 16),
          Text(produit.descriptionLongue),
        ],
      ),
    );
  }
}
