// ÉTAPE 2 : le modèle Produit.
//
// L'API répond en JSON : du texte. En Dart, ce texte devient une
// Map<String, dynamic> (des clés et des valeurs de n'importe quel type).
// On le transforme tout de suite en objet Produit : ensuite l'éditeur
// connaît nos champs, propose l'autocomplétion et signale les fautes de frappe.

class Produit {
  // `final` : la valeur est donnée une fois, à la création, puis ne bouge plus.
  final int id;
  final String nom;
  final String description;
  final int prixCentimes;
  final String? image; // le `?` : ce champ peut être absent (null)
  final bool enStock;
  final bool aDesOptions; // produit à options (taille, poids...)
  final String descriptionLongue; // le texte complet, pour la fiche
  final String? grandeImage; // l'image en grand, peut être absente
  final int? stockRestant; // rempli seulement si le stock est bas, sinon null
  final String option; // « Taille: Petit », vide pour un produit simple

  // Le constructeur. `required` oblige à donner la valeur.
  const Produit({
    required this.id,
    required this.nom,
    required this.description,
    required this.prixCentimes,
    required this.image,
    required this.enStock,
    required this.aDesOptions,
    required this.descriptionLongue,
    required this.grandeImage,
    required this.stockRestant,
    required this.option,
  });

  // Un constructeur « factory » : il fabrique un Produit à partir du JSON.
  // Les clés ('name', 'prices'...) sont celles que l'on voit dans Postman.
  factory Produit.fromJson(Map<String, dynamic> json) {
    final List images = json['images'] ?? [];

    return Produit(
      id: json['id'],
      nom: texteSansHtml(json['name']),
      description: texteSansHtml(json['short_description'] ?? ''),
      // L'API donne le prix en centimes, sous forme de texte : "1690".
      prixCentimes: int.parse(json['prices']['price']),
      image: images.isEmpty ? null : images.first['thumbnail'],
      enStock: json['is_in_stock'] ?? false,
      aDesOptions: json['has_options'] ?? false,
      descriptionLongue: texteSansHtml(json['description'] ?? ''),
      grandeImage: images.isEmpty ? null : images.first['src'],
      stockRestant: json['low_stock_remaining'],
      option: texteSansHtml(json['variation'] ?? ''),
    );
  }

  // Un « getter » : une valeur calculée, qui se lit comme un champ.
  String get prix => formaterPrix(prixCentimes);

  // Le texte de disponibilité. On teste « épuisé » en premier : dans ce cas
  // WooCommerce donne aussi un stock restant, égal à 0.
  String get disponibilite {
    if (!enStock) return 'Épuisé';
    if (stockRestant != null) return 'Plus que $stockRestant en stock';
    return 'En stock';
  }
}

/// Une catégorie de la boutique (« Bouquets de saison »...).
class Categorie {
  final int id;
  final String nom;

  const Categorie({required this.id, required this.nom});

  factory Categorie.fromJson(Map<String, dynamic> json) {
    return Categorie(id: json['id'], nom: texteSansHtml(json['name']));
  }
}

/// Transforme 1690 (centimes) en « 16,90 € ».
String formaterPrix(int centimes) {
  final euros = centimes ~/ 100; // ~/ : division entière
  final reste = (centimes % 100).toString().padLeft(2, '0');
  return '$euros,$reste €';
}

/// WooCommerce renvoie parfois du HTML (« <p>Trois thés</p> »).
/// On retire les balises et on remet les caractères spéciaux courants.
String texteSansHtml(String texte) {
  return texte
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&rsquo;', '’')
      .replaceAll('&#8217;', '’')
      .replaceAll('&times;', '×')
      .trim();
}
