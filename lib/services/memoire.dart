// La mémoire de l'app : ce qui reste sur l'appareil quand on la ferme.
//
// Le panier lui-même est gardé par WooCommerce. L'app n'enregistre que le
// Cart-Token : avec lui, elle retrouve le même panier au lancement suivant.

import 'package:shared_preferences/shared_preferences.dart';

import 'boutique_api.dart';
import 'journal.dart';

const _cleJeton = 'cart_token';

/// À appeler une fois, avant d'afficher l'app.
Future<void> brancherMemoire(BoutiqueApi api) async {
  try {
    final memoire = await SharedPreferences.getInstance();

    final jeton = memoire.getString(_cleJeton);
    if (jeton != null) api.reprendrePanier(jeton);

    api.surNouveauJeton = (jeton) => memoire.setString(_cleJeton, jeton);
  } catch (erreur) {
    // Stockage indisponible : l'app marche, mais sans retrouver le panier.
    journal.w('Panier non gardé : $erreur');
  }
}
