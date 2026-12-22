// La fiche d'un produit : on y arrive en touchant une carte de la liste.
//
// StatefulWidget : la fiche retient si un ajout au panier est en cours,
// pour bloquer le bouton pendant la requête.

import 'package:flutter/material.dart';

import '../models/produit.dart';
import '../services/boutique_api.dart';
import 'produits_screen.dart'; // pour réutiliser ImageProduit

class ProduitScreen extends StatefulWidget {
  final Produit produit;

  const ProduitScreen({super.key, required this.produit});

  @override
  State<ProduitScreen> createState() => _ProduitScreenState();
}

class _ProduitScreenState extends State<ProduitScreen> {
  bool _ajoutEnCours = false;

  Future<void> _ajouter() async {
    setState(() => _ajoutEnCours = true);

    String message;
    try {
      await boutique.ajouterAuPanier(widget.produit.id);
      message = '${widget.produit.nom} ajouté au panier';
    } catch (erreur) {
      message = '$erreur'; // l'explication de la boutique
    }

    // `mounted` : on a pu quitter la fiche pendant la requête.
    if (!mounted) return;
    setState(() => _ajoutEnCours = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final produit = widget.produit;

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
      // Le bouton reste en bas de l'écran, même quand la description défile.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(height: 48, child: _boutonAjouter()),
        ),
      ),
    );
  }

  Widget _boutonAjouter() {
    final produit = widget.produit;

    String libelle = 'Ajouter au panier';
    if (produit.aDesOptions) libelle = 'Options à choisir sur le site';
    if (!produit.enStock) libelle = 'Épuisé';

    final disponible = produit.enStock && !produit.aDesOptions;

    return FilledButton(
      // `onPressed: null` désactive le bouton.
      onPressed: disponible && !_ajoutEnCours ? _ajouter : null,
      child: _ajoutEnCours
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(libelle),
    );
  }
}
