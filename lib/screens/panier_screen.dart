// ÉTAPE 7 : l'écran du panier.
//
// Ici on gère l'état « à la main » avec trois variables et setState,
// pour bien voir ce que FutureBuilder faisait pour nous à l'étape 6.

import 'package:flutter/material.dart';

import '../models/panier.dart';
import '../models/produit.dart';
import '../services/boutique_api.dart';
import 'commande_screen.dart';
import 'produits_screen.dart';

class PanierScreen extends StatefulWidget {
  const PanierScreen({super.key});

  @override
  State<PanierScreen> createState() => _PanierScreenState();
}

class _PanierScreenState extends State<PanierScreen> {
  Panier? _panier; // null tant que le panier n'est pas chargé
  bool _occupe = false; // une requête est en cours

  @override
  void initState() {
    super.initState();
    _executer(() => boutique.chargerPanier());
  }

  // Toutes les actions du panier suivent le même schéma :
  // on lance une requête, elle renvoie le panier à jour, on redessine.
  // `action` est une fonction passée en paramètre.
  Future<void> _executer(Future<Panier> Function() action) async {
    setState(() => _occupe = true);

    try {
      final panier = await action();
      setState(() => _panier = panier);
    } catch (erreur) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$erreur')));
      }
    }

    if (mounted) setState(() => _occupe = false);
  }

  void _changerQuantite(LignePanier ligne, int quantite) {
    if (quantite == 0) {
      _executer(() => boutique.retirerDuPanier(ligne.cle));
    } else {
      _executer(() => boutique.changerQuantite(ligne.cle, quantite));
    }
  }

  void _commander() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CommandeScreen(panier: _panier!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final panier = _panier;

    return Scaffold(
      appBar: AppBar(title: const Text('Mon panier')),
      body: panier == null
          ? const Center(child: CircularProgressIndicator())
          : panier.estVide
              ? const Center(child: Text('Votre panier est vide.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // `for` dans une liste : un widget par ligne du panier.
                    for (final ligne in panier.lignes) _lignePanier(ligne),
                    const Divider(height: 32),
                    _ligneTotal('Livraison', panier.livraisonCentimes),
                    const SizedBox(height: 8),
                    _ligneTotal('Total TTC', panier.totalCentimes, gras: true),
                  ],
                ),
      // Le bouton reste en bas de l'écran, à la même place.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: panier == null || panier.estVide || _occupe
                  ? null
                  : _commander,
              child: const Text('Commander'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _lignePanier(LignePanier ligne) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          ImageProduit(adresse: ligne.image, taille: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ligne.nom, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (ligne.option.isNotEmpty)
                  Text(
                    ligne.option,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                Text(
                  formaterPrix(ligne.totalCentimes),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Retirer un exemplaire',
            onPressed: _occupe
                ? null
                : () => _changerQuantite(ligne, ligne.quantite - 1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          // Largeur fixe : le chiffre ne pousse pas les boutons.
          SizedBox(
            width: 24,
            child: Text('${ligne.quantite}', textAlign: TextAlign.center),
          ),
          IconButton(
            tooltip: 'Ajouter un exemplaire',
            onPressed: _occupe
                ? null
                : () => _changerQuantite(ligne, ligne.quantite + 1),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }

  Widget _ligneTotal(String libelle, int centimes, {bool gras = false}) {
    final style = TextStyle(
      fontSize: gras ? 18 : 14,
      fontWeight: gras ? FontWeight.w600 : FontWeight.normal,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(libelle, style: style),
        Text(formaterPrix(centimes), style: style),
      ],
    );
  }
}
