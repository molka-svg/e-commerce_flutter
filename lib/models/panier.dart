// ÉTAPE 4 : les modèles du panier et de la commande.
//
// Même idée que pour Produit : on range le JSON dans des objets simples.
// Le panier est calculé par WooCommerce (TVA, livraison, total) :
// l'app ne refait aucun calcul, elle affiche ce que le serveur répond.

import 'produit.dart';

/// Une ligne du panier : un produit et sa quantité.
class LignePanier {
  final String cle; // identifiant de la ligne, utile pour la modifier
  final String nom;
  final String option; // « Taille : Petit », vide pour un produit simple
  final int quantite;
  final int totalCentimes; // total TTC de la ligne, avant réduction
  final String? image;

  const LignePanier({
    required this.cle,
    required this.nom,
    required this.option,
    required this.quantite,
    required this.totalCentimes,
    required this.image,
  });

  factory LignePanier.fromJson(Map<String, dynamic> json) {
    final List images = json['images'] ?? [];
    final List options = json['variation'] ?? [];
    final totaux = json['totals'];

    return LignePanier(
      cle: json['key'],
      nom: texteSansHtml(json['name']),
      option: options
          .map((o) => texteSansHtml('${o['attribute']} : ${o['value']}'))
          .join(', '),
      quantite: json['quantity'],
      // Le serveur sépare le hors taxes et la TVA : on additionne pour le TTC.
      totalCentimes:
          // « subtotal » : avant le code promo, affiché sur sa propre ligne.
          int.parse(totaux['line_subtotal']) +
              int.parse(totaux['line_subtotal_tax']),
      image: images.isEmpty ? null : images.first['thumbnail'],
    );
  }
}

/// Un mode de livraison proposé par la boutique (coursier, retrait...).
class ModeLivraison {
  final int idColis; // WooCommerce peut découper une commande en plusieurs colis
  final String id;
  final String nom;
  final int prixCentimes; // prix TTC
  final bool choisi;

  const ModeLivraison({
    required this.idColis,
    required this.id,
    required this.nom,
    required this.prixCentimes,
    required this.choisi,
  });

  factory ModeLivraison.fromJson(int idColis, Map<String, dynamic> json) {
    return ModeLivraison(
      idColis: idColis,
      id: json['rate_id'],
      nom: texteSansHtml(json['name']),
      prixCentimes: int.parse(json['price']) + int.parse(json['taxes']),
      choisi: json['selected'],
    );
  }
}

/// Le panier complet.
class Panier {
  final List<LignePanier> lignes;
  final int nombreArticles;
  final List<ModeLivraison> modesLivraison;
  final int livraisonCentimes; // livraison TTC
  final List<String> codesPromo; // les codes acceptés par la boutique
  final int reductionCentimes; // réduction TTC
  final int totalCentimes; // total à payer TTC
  final List<String> moyensDePaiement;

  const Panier({
    required this.lignes,
    required this.nombreArticles,
    required this.modesLivraison,
    required this.livraisonCentimes,
    required this.codesPromo,
    required this.reductionCentimes,
    required this.totalCentimes,
    required this.moyensDePaiement,
  });

  factory Panier.fromJson(Map<String, dynamic> json) {
    final totaux = json['totals'];
    final List lignesJson = json['items'];
    final List codesJson = json['coupons'] ?? [];
    final List colisJson = json['shipping_rates'] ?? [];

    return Panier(
      // .map(...) applique la même transformation à chaque élément de la liste.
      lignes: lignesJson.map((ligne) => LignePanier.fromJson(ligne)).toList(),
      nombreArticles: json['items_count'],
      // Données imbriquées : une liste de colis, et dans chaque colis
      // une liste de modes de livraison. On les met dans une seule liste.
      modesLivraison: [
        for (final colis in colisJson)
          for (final mode in colis['shipping_rates'])
            ModeLivraison.fromJson(colis['package_id'], mode),
      ],
      // Panier vide : pas encore de livraison, le serveur répond null.
      // `?? '0'` veut dire « si c'est null, prends '0' à la place ».
      livraisonCentimes: int.parse(totaux['total_shipping'] ?? '0') +
          int.parse(totaux['total_shipping_tax'] ?? '0'),
      codesPromo: [for (final code in codesJson) code['code']],
      reductionCentimes: int.parse(totaux['total_discount'] ?? '0') +
          int.parse(totaux['total_discount_tax'] ?? '0'),
      totalCentimes: int.parse(totaux['total_price'] ?? '0'),
      moyensDePaiement: List<String>.from(json['payment_methods']),
    );
  }

  bool get estVide => lignes.isEmpty;

  // La boutique propose aussi « stripe » (carte bancaire), mais l'app ne sait
  // pas saisir une carte : on garde seulement les moyens sans carte.
  List<String> get paiementsSansCarte => moyensDePaiement
      .where((code) => ['bacs', 'cheque', 'cod'].contains(code))
      .toList();
}

/// Les coordonnées saisies dans le formulaire de commande.
class Client {
  final String prenom;
  final String nom;
  final String email;
  final String telephone;
  final String adresse;
  final String codePostal;
  final String ville;

  const Client({
    required this.prenom,
    required this.nom,
    required this.email,
    required this.telephone,
    required this.adresse,
    required this.codePostal,
    required this.ville,
  });

  // Le chemin inverse de fromJson : de l'objet Dart vers le JSON à envoyer.
  Map<String, dynamic> toJson() {
    return {
      'first_name': prenom,
      'last_name': nom,
      'email': email,
      'phone': telephone,
      'address_1': adresse,
      'postcode': codePostal,
      'city': ville,
      'country': 'FR',
    };
  }
}

/// La réponse du serveur une fois la commande enregistrée.
class Commande {
  final int numero;
  final String statut;

  const Commande({required this.numero, required this.statut});

  factory Commande.fromJson(Map<String, dynamic> json) {
    return Commande(numero: json['order_id'], statut: json['status']);
  }
}
