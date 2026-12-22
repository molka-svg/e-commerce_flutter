// ÉTAPE 3 : le service qui parle à la boutique.
//
// Toutes les requêtes HTTP sont ici, et seulement ici. Les écrans ne
// connaissent ni les adresses ni le JSON : ils appellent des fonctions
// (`chargerProduits`, `ajouterAuPanier`...) et reçoivent des objets Dart.
//
// Ce fichier n'utilise que Dart et le paquet `http`, pas Flutter :
// on peut donc l'essayer dans le terminal avec `dart run tool/essai_api.dart`.

import 'dart:convert'; // jsonDecode et jsonEncode

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/avis.dart';
import '../models/panier.dart';
import '../models/produit.dart';
import 'journal.dart';

/// Une erreur expliquée par la boutique (« plus en stock », « e-mail invalide »...).
class ErreurBoutique implements Exception {
  final String message;
  ErreurBoutique(this.message);

  @override
  String toString() => message;
}

class BoutiqueApi {
  // Le jeton du panier. Le `_` rend le champ privé à ce fichier.
  // WooCommerce le donne dans l'en-tête `Cart-Token` de ses réponses.
  // Tant qu'on le renvoie à chaque requête, on retrouve le même panier.
  String? _jeton;

  /// Appelée à chaque nouveau jeton, pour l'enregistrer (voir memoire.dart).
  /// Ce fichier ne connaît pas Flutter : il prévient, sans savoir qui écoute.
  void Function(String jeton)? surNouveauJeton;

  /// Reprend le panier d'un lancement précédent.
  /// Si le jeton a expiré, la boutique renvoie un panier vide et un nouveau
  /// jeton, que `_lirePanier` enregistre à la place de l'ancien.
  void reprendrePanier(String jeton) => _jeton = jeton;

  /// Vrai si l'app a déjà un panier.
  bool get aUnPanier => _jeton != null;

  // ---------------------------------------------------------------- Produits

  /// GET /products : la liste des produits de la boutique.
  ///
  /// `Future` : le résultat arrivera plus tard (le temps du réseau).
  /// `async` / `await` : on attend la réponse sans bloquer l'écran.
  /// Avec `recherche` ou `idCategorie`, la boutique ne renvoie que les
  /// produits qui correspondent. `idCategorie` à null : toutes les catégories.
  Future<List<Produit>> chargerProduits({
    String recherche = '',
    int? idCategorie,
  }) async {
    String chemin = 'products?per_page=50';
    if (recherche.isNotEmpty) {
      // encodeQueryComponent : protège les espaces, les accents et les « & ».
      chemin += '&search=${Uri.encodeQueryComponent(recherche)}';
    }
    if (idCategorie != null) chemin += '&category=$idCategorie';
    final reponse = await _appeler('GET', chemin);

    final List liste = jsonDecode(reponse.body);
    journal.i('${liste.length} produits reçus');
    return liste.map((json) => Produit.fromJson(json)).toList();
  }

  /// GET /products?type=variation : les options d'un produit (petit, moyen...).
  ///
  /// Pour WooCommerce, chaque option (« variation ») est un produit, avec son
  /// id, son prix et son stock : on réutilise donc la classe Produit.
  Future<List<Produit>> chargerOptions(int idProduit) async {
    final reponse = await _appeler(
      'GET',
      'products?type=variation&parent=$idProduit&per_page=50&orderby=price&order=asc',
    );

    final List liste = jsonDecode(reponse.body);
    return liste.map((json) => Produit.fromJson(json)).toList();
  }

  /// GET /products/categories : les catégories, pour filtrer la liste.
  Future<List<Categorie>> chargerCategories() async {
    final reponse = await _appeler('GET', 'products/categories');

    final List liste = jsonDecode(reponse.body);
    return liste.map((json) => Categorie.fromJson(json)).toList();
  }

  /// GET /products/reviews : les avis d'un produit.
  Future<List<Avis>> chargerAvis(int idProduit) async {
    final reponse =
        await _appeler('GET', 'products/reviews?product_id=$idProduit');

    final List liste = jsonDecode(reponse.body);
    return liste.map((json) => Avis.fromJson(json)).toList();
  }

  // ------------------------------------------------------------------ Panier

  /// GET /cart : le panier en cours.
  Future<Panier> chargerPanier() async {
    return _lirePanier(await _appeler('GET', 'cart'));
  }

  /// POST /cart/add-item : ajoute un produit au panier.
  Future<Panier> ajouterAuPanier(int idProduit, {int quantite = 1}) async {
    // Première fois : on demande d'abord un panier pour recevoir le jeton.
    if (_jeton == null) await chargerPanier();

    return _envoyer('cart/add-item', {'id': idProduit, 'quantity': quantite});
  }

  /// POST /cart/update-item : change la quantité d'une ligne.
  Future<Panier> changerQuantite(String cleLigne, int quantite) {
    return _envoyer('cart/update-item', {'key': cleLigne, 'quantity': quantite});
  }

  /// POST /cart/remove-item : retire une ligne du panier.
  Future<Panier> retirerDuPanier(String cleLigne) {
    return _envoyer('cart/remove-item', {'key': cleLigne});
  }

  /// POST /cart/select-shipping-rate : choisit un mode de livraison.
  /// La réponse contient le panier avec le nouveau total.
  Future<Panier> choisirLivraison(ModeLivraison mode) {
    return _envoyer('cart/select-shipping-rate', {
      'package_id': mode.idColis,
      'rate_id': mode.id,
    });
  }

  /// POST /cart/apply-coupon : applique un code promo.
  /// Code refusé : la boutique répond 400, avec la raison dans `message`.
  Future<Panier> appliquerCodePromo(String code) {
    return _envoyer('cart/apply-coupon', {'code': code});
  }

  /// POST /cart/remove-coupon : retire un code promo.
  Future<Panier> retirerCodePromo(String code) {
    return _envoyer('cart/remove-coupon', {'code': code});
  }

  // ---------------------------------------------------------------- Commande

  /// POST /checkout : transforme le panier en commande.
  Future<Commande> passerCommande(Client client, String moyenDePaiement) async {
    final reponse = await _appeler(
      'POST',
      'checkout',
      corps: {
        'billing_address': client.toJson(), // facturation
        'shipping_address': client.toJson(), // livraison
        'payment_method': moyenDePaiement,
      },
      // RGPD : le nom, l'e-mail et l'adresse du client ne vont pas dans les logs.
      corpsDansLeJournal: false,
    );

    final commande = Commande.fromJson(jsonDecode(reponse.body));
    journal.i('Commande n° ${commande.numero} enregistrée (${commande.statut})');
    return commande;
  }

  // ------------------------------------------------------------ Outils privés

  /// Toutes les requêtes passent par ici : c'est donc le seul endroit
  /// où l'on écrit dans le journal ce qui part et ce qui revient.
  Future<http.Response> _appeler(
    String methode,
    String chemin, {
    Map<String, dynamic>? corps,
    bool corpsDansLeJournal = true,
  }) async {
    final adresse = Uri.parse('$adresseApi/$chemin');

    // Ce qui part.
    journal.d('--> $methode /$chemin');
    if (corps != null) {
      journal.d('    corps : ${corpsDansLeJournal ? jsonEncode(corps) : '(données du client, non affichées)'}');
    }

    // Le chronomètre mesure le temps de réponse de la boutique.
    final chrono = Stopwatch()..start();
    final http.Response reponse;
    try {
      if (methode == 'GET') {
        reponse = await http.get(adresse, headers: _enTetes());
      } else {
        reponse = await http.post(
          adresse,
          headers: _enTetes(),
          body: jsonEncode(corps),
        );
      }
    } catch (erreur) {
      // Aucune réponse : boutique éteinte, mauvaise adresse, pas de réseau.
      journal.e('<-- $methode /$chemin : boutique injoignable ($erreur)');
      journal.e('    vérifier `adresseBoutique` dans config.dart : $adresseBoutique');
      rethrow; // on relance l'erreur pour que l'écran l'affiche
    }

    // Ce qui revient.
    journal.i('<-- ${reponse.statusCode} $methode /$chemin '
        '(${chrono.elapsedMilliseconds} ms, ${reponse.bodyBytes.length} octets)');

    _verifier(reponse);
    return reponse;
  }

  /// Les en-têtes envoyés avec chaque requête.
  Map<String, String> _enTetes() {
    return {
      'Content-Type': 'application/json',
      // Le `?` devant la valeur : la ligne n'est ajoutée que si on a déjà
      // un jeton (si `_jeton` vaut null, elle est simplement ignorée).
      'Cart-Token': ?_jeton,
      // Les `...` recopient ici les en-têtes de config.dart (l'en-tête Host
      // quand l'app passe par une adresse IP, rien sinon).
      ...enTetesBoutique,
    };
  }

  /// Envoie un POST qui modifie le panier et renvoie le panier à jour.
  Future<Panier> _envoyer(String chemin, Map<String, dynamic> corps) async {
    return _lirePanier(await _appeler('POST', chemin, corps: corps));
  }

  /// Mémorise le jeton et construit le Panier.
  Panier _lirePanier(http.Response reponse) {
    // Les noms d'en-têtes arrivent en minuscules dans le paquet http.
    final jetonRecu = reponse.headers['cart-token'];
    if (jetonRecu != null && jetonRecu != _jeton) {
      _jeton = jetonRecu;
      surNouveauJeton?.call(jetonRecu);
      // Un jeton est un secret : on n'en montre que le début.
      journal.d('    Cart-Token reçu : ${jetonRecu.substring(0, 12)}...');
    }

    final panier = Panier.fromJson(jsonDecode(reponse.body));
    journal.i('    panier : ${panier.nombreArticles} article(s), '
        'total ${formaterPrix(panier.totalCentimes)}');
    return panier;
  }

  /// Les codes 200 à 299 veulent dire « tout va bien ».
  /// Sinon WooCommerce explique le problème dans le champ `message`.
  void _verifier(http.Response reponse) {
    if (reponse.statusCode >= 200 && reponse.statusCode < 300) return;

    String message = 'Erreur ${reponse.statusCode}';
    try {
      message = texteSansHtml(jsonDecode(reponse.body)['message']);
    } catch (_) {
      // La réponse n'était pas du JSON : on garde le message par défaut.
    }
    journal.w('    refusé par la boutique : $message');
    throw ErreurBoutique(message);
  }
}

/// L'unique instance utilisée par toute l'app : un seul panier, un seul jeton.
final boutique = BoutiqueApi();
