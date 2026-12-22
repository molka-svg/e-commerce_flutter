// Tests sans réseau : on vérifie la transformation du JSON en objets Dart.
// Lancer avec : flutter test

import 'package:demo_iris/models/avis.dart';
import 'package:demo_iris/models/panier.dart';
import 'package:demo_iris/models/produit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formaterPrix affiche des euros', () {
    expect(formaterPrix(1690), '16,90 €');
    expect(formaterPrix(3400), '34,00 €');
    expect(formaterPrix(5), '0,05 €');
  });

  test('Produit.fromJson lit la réponse de la Store API', () {
    final produit = Produit.fromJson({
      'id': 51,
      'name': 'Mug en grès',
      'short_description': '<p>Un mug fait main.</p>',
      'prices': {'price': '1690'},
      'images': [],
      'is_in_stock': true,
      'has_options': false,
    });

    expect(produit.nom, 'Mug en grès');
    expect(produit.description, 'Un mug fait main.');
    expect(produit.prix, '16,90 €');
    expect(produit.image, isNull);
  });

  test('Panier.fromJson accepte un panier vide', () {
    final panier = Panier.fromJson({
      'items': [],
      'items_count': 0,
      'totals': {'total_price': '0'},
      'payment_methods': ['bacs'],
    });

    expect(panier.estVide, isTrue);
    expect(panier.livraisonCentimes, 0);
  });

  test('disponibilite tient compte du stock bas', () {
    Produit avec({required bool enStock, int? restant}) => Produit.fromJson({
          'id': 1,
          'name': 'Bouquet',
          'prices': {'price': '1000'},
          'is_in_stock': enStock,
          'low_stock_remaining': restant,
        });

    expect(avec(enStock: true).disponibilite, 'En stock');
    expect(avec(enStock: true, restant: 2).disponibilite, 'Plus que 2 en stock');
    expect(avec(enStock: false, restant: 0).disponibilite, 'Épuisé');
  });

  test('Avis.fromJson retire le HTML', () {
    final avis = Avis.fromJson({
      'reviewer': 'Camille',
      'rating': 4,
      'review': '<p>Très beau</p>\n',
      'formatted_date_created': 'décembre 5, 2026',
    });

    expect(avis.auteur, 'Camille');
    expect(avis.note, 4);
    expect(avis.texte, 'Très beau');
  });

  test('Panier.fromJson lit le code promo et la réduction TTC', () {
    final panier = Panier.fromJson({
      'items': [],
      'items_count': 0,
      'coupons': [
        {'code': 'bienvenue10'},
      ],
      'totals': {
        'total_price': '3060',
        'total_discount': '309',
        'total_discount_tax': '31',
      },
      'payment_methods': ['bacs'],
    });

    expect(panier.codesPromo, ['bienvenue10']);
    expect(panier.reductionCentimes, 340);
  });

  test('paiementsSansCarte écarte le paiement par carte', () {
    final panier = Panier.fromJson({
      'items': [],
      'items_count': 0,
      'totals': {'total_price': '0'},
      'payment_methods': ['stripe', 'bacs', 'cod'],
    });

    expect(panier.paiementsSansCarte, ['bacs', 'cod']);
  });

  test('Panier.fromJson lit les modes de livraison de chaque colis', () {
    final panier = Panier.fromJson({
      'items': [],
      'items_count': 0,
      'totals': {'total_price': '0'},
      'payment_methods': ['bacs'],
      'shipping_rates': [
        {
          'package_id': 0,
          'shipping_rates': [
            {
              'rate_id': 'flat_rate:1',
              'name': 'Coursier',
              'price': '809',
              'taxes': '81',
              'selected': true,
            },
          ],
        },
      ],
    });

    expect(panier.modesLivraison.single.nom, 'Coursier');
    expect(panier.modesLivraison.single.prixCentimes, 890);
    expect(panier.modesLivraison.single.choisi, isTrue);
  });
}
