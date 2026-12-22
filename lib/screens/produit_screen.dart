// La fiche d'un produit : on y arrive en touchant une carte de la liste.
//
// StatefulWidget : la fiche retient l'option choisie, et si un ajout au
// panier est en cours, pour bloquer le bouton pendant la requête.

import 'package:flutter/material.dart';

import '../models/avis.dart';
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
  late Future<List<Avis>> _avis;
  Future<List<Produit>>? _options; // null pour un produit simple
  Produit? _option; // l'option choisie, null tant qu'on n'a rien choisi

  @override
  void initState() {
    super.initState();
    _avis = boutique.chargerAvis(widget.produit.id);
    if (widget.produit.aDesOptions) {
      _options = boutique.chargerOptions(widget.produit.id);
    }
  }

  Future<void> _ajouter() async {
    setState(() => _ajoutEnCours = true);

    String message;
    try {
      // Produit à options : c'est l'id de l'option qu'il faut envoyer,
      // la boutique refuse celui du produit principal.
      final achat = _option ?? widget.produit;
      await boutique.ajouterAuPanier(achat.id);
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
    final option = _option;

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
            // Une fois l'option choisie, on connaît le prix exact.
            option != null
                ? option.prix
                : produit.aDesOptions
                    ? 'À partir de ${produit.prix}'
                    : produit.prix,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text((option ?? produit).disponibilite),
          if (produit.aDesOptions) _choixOption(),
          const SizedBox(height: 16),
          Text(produit.descriptionLongue),
          const Divider(height: 32),
          Text('Avis clients', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _listeAvis(),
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

  // Une puce par option. Une option épuisée ne peut pas être choisie.
  Widget _choixOption() {
    return FutureBuilder<List<Produit>>(
      future: _options,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return TextButton(
            onPressed: () => setState(() {
              _options = boutique.chargerOptions(widget.produit.id);
            }),
            child: const Text('Options non chargées. Réessayer'),
          );
        }

        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in snapshot.data!)
                ChoiceChip(
                  label: Text(option.option),
                  selected: _option?.id == option.id,
                  onSelected: option.enStock
                      ? (choisie) => setState(() => _option = option)
                      : null,
                ),
            ],
          ),
        );
      },
    );
  }

  // Les trois états du réseau, comme pour la liste des produits.
  Widget _listeAvis() {
    return FutureBuilder<List<Avis>>(
      future: _avis,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Text('Impossible de charger les avis.');
        }

        final avis = snapshot.data!;
        if (avis.isEmpty) return const Text('Aucun avis pour le moment.');

        return Column(
          children: [for (final unAvis in avis) _ligneAvis(unAvis)],
        );
      },
    );
  }

  Widget _ligneAvis(Avis avis) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('${avis.auteur}, ${avis.date}'),
      subtitle: Text(avis.texte),
      // '★' * 4 répète le caractère : ★★★★
      trailing: Text('★' * avis.note + '☆' * (5 - avis.note)),
    );
  }

  Widget _boutonAjouter() {
    final produit = widget.produit;

    String libelle = 'Ajouter au panier';
    final optionManquante = produit.aDesOptions && _option == null;
    if (optionManquante) libelle = 'Choisissez une option';
    if (!produit.enStock) libelle = 'Épuisé';

    final disponible = produit.enStock && !optionManquante;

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
