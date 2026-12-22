// ÉTAPE 1 : la configuration.
//
// Deux choses à régler : le nom de la boutique dans Local, et l'adresse
// par laquelle l'app joint l'ordinateur qui fait tourner Local.
// `const` veut dire que la valeur est connue dès la compilation
// et ne changera jamais pendant que l'app tourne.

/// Le nom de la boutique, affiché en haut de l'app.
const String nomBoutique = 'Atelier Pivoine';

/// Le nom de domaine du site dans Local (onglet « Overview » du site).
/// Ma boutique tourne dans Docker (projet fleuriste-atelier-pivoine) :
/// WordPress y écrit ses adresses avec localhost:8080.
const String domaineBoutique = 'localhost';

/// Adresse par laquelle l'app joint la boutique (sans barre oblique à la fin).
///
/// Elle dépend de l'appareil sur lequel tourne l'app :
/// - macOS, Windows ou simulateur iOS : 'http://boutique-iris.local'
/// - émulateur Android : 'http://10.0.2.2' (l'ordinateur vu depuis l'émulateur)
/// - vrai téléphone, sur le même Wi-Fi que l'ordinateur : son adresse IP,
///   par exemple 'http://192.168.1.20' (`ipconfig getifaddr en0` sur Mac,
///   `ipconfig` sur Windows)
///
/// Jamais de port :10013 : Local n'ouvre ce port qu'à l'ordinateur lui-même.
/// On passe par le port 80, où Local choisit le site d'après l'en-tête Host
/// (voir `enTetesBoutique` plus bas).
/// Avec Docker, on garde le port 8080 (celui de docker-compose.yml) :
/// - Windows : 'http://localhost:8080'
/// - émulateur Android : 'http://10.0.2.2:8080'
const String adresseBoutique = 'http://localhost:8080';

/// Racine de la Store API de WooCommerce.
/// C'est l'API publique de la boutique : aucune clé secrète n'est nécessaire,
/// donc on peut l'appeler depuis une app mobile sans danger.
const String adresseApi = '$adresseBoutique/wp-json/wc/store/v1';

/// Les en-têtes à joindre à chaque requête vers la boutique (API et images).
///
/// Local fait tourner plusieurs sites sur le même port 80. Pour savoir
/// lequel on veut, il lit l'en-tête `Host`. Avec l'adresse
/// http://boutique-iris.local, il est rempli tout seul. Avec une adresse IP,
/// il vaudrait l'IP et Local répondrait 404 : on l'impose donc nous-mêmes.
Map<String, String> get enTetesBoutique {
  final hote = Uri.parse(adresseBoutique).host;
  if (hote == domaineBoutique) return {};
  return {'Host': domaineBoutique};
}

/// Rend joignable une adresse renvoyée par WooCommerce (une image, par exemple).
///
/// WooCommerce écrit ses adresses avec son propre nom :
/// http://boutique-iris.local/wp-content/uploads/mug.jpg. Un téléphone ne
/// connaît pas ce nom ; on remplace donc le début par `adresseBoutique`.
String adresseJoignable(String adresse) {
  final uri = Uri.parse(adresse);
  if (uri.host != domaineBoutique) return adresse;

  final base = Uri.parse(adresseBoutique);
  return uri
      .replace(scheme: base.scheme, host: base.host, port: base.port)
      .toString();
}
