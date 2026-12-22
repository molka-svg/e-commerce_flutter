// Le modèle d'un avis client.

import 'produit.dart'; // pour texteSansHtml

class Avis {
  final String auteur;
  final int note; // de 1 à 5
  final String texte;
  final String date; // déjà écrite en français par WooCommerce

  const Avis({
    required this.auteur,
    required this.note,
    required this.texte,
    required this.date,
  });

  factory Avis.fromJson(Map<String, dynamic> json) {
    return Avis(
      auteur: texteSansHtml(json['reviewer'] ?? ''),
      note: json['rating'] ?? 0,
      texte: texteSansHtml(json['review'] ?? ''),
      date: json['formatted_date_created'] ?? '',
    );
  }
}
