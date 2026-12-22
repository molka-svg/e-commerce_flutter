// ÉTAPE 6 : l'écran des produits.
//
// StatefulWidget : un widget AVEC mémoire. Ses variables vivent dans la
// classe « State ». Quand on les change dans `setState`, Flutter rappelle
// `build` et l'écran se redessine avec les nouvelles valeurs.

import 'package:flutter/foundation.dart'; // SynchronousFuture
import 'package:flutter/material.dart';

import '../config.dart';
import '../models/produit.dart';
import '../services/boutique_api.dart';
import 'panier_screen.dart';
import 'produit_screen.dart';

class ProduitsScreen extends StatefulWidget {
  const ProduitsScreen({super.key});

  @override
  State<ProduitsScreen> createState() => _ProduitsScreenState();
}

class _ProduitsScreenState extends State<ProduitsScreen> {
  // La mémoire de l'écran.
  late Future<List<Produit>> _produits; // `late` : rempli juste après, dans initState
  int _nombreArticles = 0; // le chiffre sur l'icône du panier
  int? _ajoutEnCours; // id du produit en cours d'ajout, ou null
  final _recherche = TextEditingController(); // le texte du champ de recherche
  late Future<List<Categorie>> _categories;
  int? _idCategorie; // la catégorie choisie, null pour « Tout »

  // initState est appelé une seule fois, à l'arrivée sur l'écran.
  @override
  void initState() {
    super.initState();
    _produits = _charger();
    _categories = boutique.chargerCategories();
    // Un panier gardé du lancement précédent : on affiche son compteur.
    if (boutique.aUnPanier) _actualiserCompteur();
  }

  // On quitte l'écran : on libère le contrôleur du champ.
  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  // La requête qui correspond à ce qui est choisi à l'écran.
  Future<List<Produit>> _charger() {
    return boutique.chargerProduits(
      recherche: _recherche.text.trim(),
      idCategorie: _idCategorie,
    );
  }

  // Relance la requête : le FutureBuilder repasse par l'attente.
  void _actualiser() {
    setState(() {
      _produits = _charger();
    });
  }

  // `null` revient à « Tout ».
  void _choisirCategorie(int? id) {
    _idCategorie = id;
    _actualiser();
  }

  // Tirer la liste vers le bas : RefreshIndicator arrête son animation
  // quand le Future renvoyé ici est terminé, donc après la réponse du serveur.
  Future<void> _recharger() async {
    final avant = _produits;
    try {
      final produits = await _charger();
      // Une autre recherche est partie entre-temps : cette réponse est périmée.
      if (!mounted || _produits != avant) return;
      // SynchronousFuture : un Future déjà terminé. La liste est remplacée
      // d'un coup, sans repasser par le cercle d'attente.
      setState(() => _produits = SynchronousFuture(produits));
    } catch (erreur) {
      // L'ancienne liste reste affichée.
      _message('Impossible de recharger la liste.');
    }
  }

  // Le bouton « Ajouter » d'un produit.
  Future<void> _ajouter(Produit produit) async {
    setState(() => _ajoutEnCours = produit.id);

    try {
      final panier = await boutique.ajouterAuPanier(produit.id);
      setState(() => _nombreArticles = panier.nombreArticles);
      _message('${produit.nom} ajouté au panier');
    } catch (erreur) {
      // La boutique a refusé (rupture de stock...) ou le réseau est coupé.
      _message('$erreur');
    }

    setState(() => _ajoutEnCours = null);
  }

  // Ouvre l'écran du panier, puis met le compteur à jour au retour.
  Future<void> _ouvrirPanier() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PanierScreen()),
    );
    await _actualiserCompteur();
  }

  // Ouvre la fiche. `await` attend le retour sur la liste : on relit alors
  // le panier, car un produit a pu être ajouté depuis la fiche.
  Future<void> _ouvrirFiche(Produit produit) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ProduitScreen(produit: produit)),
    );
    await _actualiserCompteur();
  }

  Future<void> _actualiserCompteur() async {
    try {
      final panier = await boutique.chargerPanier();
      if (mounted) setState(() => _nombreArticles = panier.nombreArticles);
    } catch (_) {
      // Pas de réseau : on garde l'ancien chiffre.
    }
  }

  // Un message qui passe en bas de l'écran.
  void _message(String texte) {
    // `mounted` : l'écran est-il toujours affiché ?
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texte)));
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold : le squelette d'un écran (barre du haut, contenu...).
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maison Brume'),
        actions: [
          IconButton(
            tooltip: 'Voir le panier',
            onPressed: _ouvrirPanier,
            icon: Badge(
              label: Text('$_nombreArticles'),
              isLabelVisible: _nombreArticles > 0,
              child: const Icon(Icons.shopping_bag_outlined),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          _champRecherche(),
          _filtreCategories(),
          // Expanded : la liste prend toute la hauteur restante.
          Expanded(
            // FutureBuilder affiche un widget différent selon l'état du Future :
            // en attente, en erreur, ou terminé avec des données.
            child: FutureBuilder<List<Produit>>(
              future: _produits,
              builder: (context, snapshot) {
                // 1. La réponse n'est pas encore arrivée.
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }

                // 2. La requête a échoué.
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Impossible de joindre la boutique.'),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _actualiser,
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  );
                }

                // 3. Les produits sont là : on construit la liste.
                final produits = snapshot.data!;
                if (produits.isEmpty) {
                  return const Center(child: Text('Aucun produit trouvé.'));
                }
                return RefreshIndicator(
                  onRefresh: _recharger,
                  child: ListView.separated(
                    // On peut tirer même si la liste est plus courte que l'écran.
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: produits.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _carteProduit(produits[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Le champ de recherche. La requête part quand on valide au clavier,
  // pas à chaque lettre : une seule requête par recherche.
  Widget _champRecherche() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: _recherche,
        textInputAction: TextInputAction.search,
        onSubmitted: (texte) => _actualiser(),
        decoration: InputDecoration(
          hintText: 'Rechercher un produit',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: 'Effacer la recherche',
            onPressed: () {
              _recherche.clear();
              _actualiser();
            },
            icon: const Icon(Icons.close),
          ),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  // Une puce par catégorie, sur une ligne qui défile.
  Widget _filtreCategories() {
    return FutureBuilder<List<Categorie>>(
      future: _categories,
      builder: (context, snapshot) {
        // Pas encore là, ou en erreur : la liste marche quand même sans filtre.
        final categories = snapshot.data ?? [];
        if (categories.isEmpty) return const SizedBox.shrink();

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            spacing: 8,
            children: [
              _puce('Tout', null),
              for (final categorie in categories)
                _puce(categorie.nom, categorie.id),
            ],
          ),
        );
      },
    );
  }

  Widget _puce(String libelle, int? id) {
    return ChoiceChip(
      label: Text(libelle),
      selected: _idCategorie == id,
      onSelected: (choisie) => _choisirCategorie(id),
    );
  }

  // La carte d'un produit : image à gauche, textes au milieu, bouton à droite.
  Widget _carteProduit(Produit produit) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias, // l'effet du toucher suit les coins arrondis
      // InkWell : rend la carte touchable, avec un effet visuel.
      child: InkWell(
        onTap: () => _ouvrirFiche(produit),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Hero : la même image, avec le même tag, existe dans la fiche.
              // Flutter la fait glisser d'un écran à l'autre. L'id rend le tag unique.
              Hero(
                tag: 'produit-${produit.id}',
                child: ImageProduit(adresse: produit.image, taille: 84),
              ),
              const SizedBox(width: 12),
              // Expanded : prend toute la largeur restante.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produit.nom,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      produit.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      produit.aDesOptions ? 'À partir de ${produit.prix}' : produit.prix,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _boutonAjouter(produit),
            ],
          ),
        ),
      ),
    );
  }

  // Le bouton garde toujours la même taille, quel que soit son contenu :
  // rien ne bouge autour quand il passe en chargement.
  Widget _boutonAjouter(Produit produit) {
    String libelle = 'Ajouter';
    if (!produit.enStock) libelle = 'Épuisé';
    if (produit.aDesOptions) libelle = 'Options';

    final enCours = _ajoutEnCours == produit.id;

    return SizedBox(
      width: 104,
      height: 40,
      child: FilledButton(
        style: FilledButton.styleFrom(padding: EdgeInsets.zero),
        // `onPressed: null` désactive le bouton.
        // Produit à options : le bouton ouvre la fiche, où l'on choisit.
        onPressed: produit.aDesOptions
            ? () => _ouvrirFiche(produit)
            : produit.enStock && _ajoutEnCours == null
                ? () => _ajouter(produit)
                : null,
        child: enCours
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(libelle),
      ),
    );
  }
}

/// L'image d'un produit, chargée depuis la boutique.
/// Widget public : l'écran du panier le réutilise.
class ImageProduit extends StatelessWidget {
  final String? adresse;
  final double taille;

  const ImageProduit({super.key, required this.adresse, required this.taille});

  @override
  Widget build(BuildContext context) {
    final fond = Theme.of(context).colorScheme.surfaceContainerHighest;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: taille,
        height: taille,
        color: fond,
        child: adresse == null
            ? const Icon(Icons.image_outlined)
            : Image.network(
                // Même chemin que l'API : bonne adresse et bon en-tête Host
                // (voir config.dart), sinon l'image ne charge pas sur téléphone.
                adresseJoignable(adresse!),
                headers: enTetesBoutique,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) =>
                    const Icon(Icons.image_not_supported_outlined),
              ),
      ),
    );
  }
}
