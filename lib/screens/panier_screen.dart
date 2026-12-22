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
  final _codePromo = TextEditingController();
  String? _erreurCode; // la raison du refus, affichée sous le champ

  @override
  void initState() {
    super.initState();
    _executer(() => boutique.chargerPanier());
  }

  @override
  void dispose() {
    _codePromo.dispose();
    super.dispose();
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

  // À part de _executer : le refus s'affiche sous le champ, pas en bas.
  Future<void> _appliquerCode() async {
    final code = _codePromo.text.trim();
    if (code.isEmpty || _occupe) return;

    setState(() {
      _occupe = true;
      _erreurCode = null;
    });

    Panier? panier;
    String? refus;
    try {
      panier = await boutique.appliquerCodePromo(code);
    } on ErreurBoutique catch (erreur) {
      refus = erreur.message; // code inconnu, expiré, montant minimum...
    } catch (_) {
      refus = 'Impossible de joindre la boutique.';
    }

    if (!mounted) return;
    setState(() {
      _occupe = false;
      _erreurCode = refus;
      if (panier != null) {
        _panier = panier;
        _codePromo.clear();
      }
    });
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
          ? _attenteOuErreur()
          : panier.estVide
              ? const Center(child: Text('Votre panier est vide.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // `for` dans une liste : un widget par ligne du panier.
                    for (final ligne in panier.lignes) _lignePanier(ligne),
                    const Divider(height: 32),
                    for (final mode in panier.modesLivraison)
                      _choixLivraison(mode),
                    const SizedBox(height: 16),
                    _champCodePromo(panier),
                    const SizedBox(height: 16),
                    if (panier.reductionCentimes > 0) ...[
                      _ligneTotal('Réduction', -panier.reductionCentimes),
                      const SizedBox(height: 8),
                    ],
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

  // Pas encore de panier : soit la requête est en cours, soit elle a échoué.
  Widget _attenteOuErreur() {
    if (_occupe) return const Center(child: CircularProgressIndicator());

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Impossible de charger le panier.'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => _executer(() => boutique.chargerPanier()),
            child: const Text('Réessayer'),
          ),
        ],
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

  // L'app ne calcule rien : elle envoie le choix, et affiche le total que
  // la boutique renvoie. Le rond coché vient lui aussi de la réponse.
  Widget _choixLivraison(ModeLivraison mode) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: !_occupe,
      selected: mode.choisi,
      leading: Icon(
        mode.choisi ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      ),
      title: Text(mode.nom),
      trailing: Text(
        mode.prixCentimes == 0 ? 'Gratuit' : formaterPrix(mode.prixCentimes),
      ),
      onTap: mode.choisi
          ? null
          : () => _executer(() => boutique.choisirLivraison(mode)),
    );
  }

  Widget _champCodePromo(Panier panier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _codePromo,
          onSubmitted: (texte) => _appliquerCode(),
          decoration: InputDecoration(
            labelText: 'Code promo',
            errorText: _erreurCode,
            errorMaxLines: 3,
            border: const OutlineInputBorder(),
            suffixIcon: TextButton(
              onPressed: _occupe ? null : _appliquerCode,
              child: const Text('Appliquer'),
            ),
          ),
        ),
        // Les codes acceptés, avec une croix pour les retirer.
        for (final code in panier.codesPromo)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: InputChip(
              label: Text(code.toUpperCase()),
              deleteButtonTooltipMessage: 'Retirer le code',
              onDeleted: _occupe
                  ? null
                  : () => _executer(() => boutique.retirerCodePromo(code)),
            ),
          ),
      ],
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
        // Une réduction est négative : on écrit le signe à part.
        Text(
          centimes < 0 ? '-${formaterPrix(-centimes)}' : formaterPrix(centimes),
          style: style,
        ),
      ],
    );
  }
}
