// ÉTAPE 8 : le formulaire de commande et l'écran de confirmation.
//
// Un formulaire Flutter = un widget Form + des TextFormField.
// Chaque champ a un contrôleur (pour lire ce qui est saisi)
// et un validateur (pour refuser une saisie incorrecte).

import 'package:flutter/material.dart';

import '../models/panier.dart';
import '../models/produit.dart';
import '../services/boutique_api.dart';
import 'produits_screen.dart';

class CommandeScreen extends StatefulWidget {
  // L'écran reçoit le panier en paramètre, pour afficher le total.
  final Panier panier;

  const CommandeScreen({super.key, required this.panier});

  @override
  State<CommandeScreen> createState() => _CommandeScreenState();
}

class _CommandeScreenState extends State<CommandeScreen> {
  // La clé du formulaire sert à lancer la validation de tous les champs.
  final _formulaire = GlobalKey<FormState>();

  // Un contrôleur par champ.
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _telephone = TextEditingController();
  final _adresse = TextEditingController();
  final _codePostal = TextEditingController();
  final _ville = TextEditingController();

  bool _envoi = false;
  String? _paiement; // le moyen de paiement choisi, null si aucun n'est possible

  @override
  void initState() {
    super.initState();
    // Le premier moyen possible est coché d'avance.
    _paiement = widget.panier.paiementsSansCarte.firstOrNull;
  }

  // dispose est appelé quand on quitte l'écran : on libère les contrôleurs.
  @override
  void dispose() {
    for (final champ in [
      _prenom, _nom, _email, _telephone, _adresse, _codePostal, _ville,
    ]) {
      champ.dispose();
    }
    super.dispose();
  }

  Future<void> _valider() async {
    // validate() appelle le validateur de chaque champ.
    if (!_formulaire.currentState!.validate()) return;

    final paiement = _paiement;
    if (paiement == null) return;

    setState(() => _envoi = true);

    final client = Client(
      prenom: _prenom.text.trim(),
      nom: _nom.text.trim(),
      email: _email.text.trim(),
      telephone: _telephone.text.trim(),
      adresse: _adresse.text.trim(),
      codePostal: _codePostal.text.trim(),
      ville: _ville.text.trim(),
    );

    try {
      final commande = await boutique.passerCommande(
        client,
        paiement,
      );
      if (!mounted) return;

      // On remplace toute la pile d'écrans par la confirmation :
      // le bouton retour ne ramènera pas au formulaire.
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => ConfirmationScreen(
            commande: commande,
            totalCentimes: widget.panier.totalCentimes,
          ),
        ),
        (route) => false,
      );
    } catch (erreur) {
      if (!mounted) return;
      setState(() => _envoi = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$erreur')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final panier = widget.panier;

    return Scaffold(
      appBar: AppBar(title: const Text('Vos coordonnées')),
      body: Form(
        key: _formulaire,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _champ(_prenom, 'Prénom'),
            _champ(_nom, 'Nom'),
            _champ(
              _email,
              'Adresse e-mail',
              clavier: TextInputType.emailAddress,
              validateur: (valeur) =>
                  valeur.contains('@') ? null : 'Adresse e-mail incomplète',
            ),
            _champ(_telephone, 'Téléphone', clavier: TextInputType.phone),
            _champ(_adresse, 'Adresse'),
            _champ(
              _codePostal,
              'Code postal',
              clavier: TextInputType.number,
              validateur: (valeur) =>
                  valeur.length == 5 ? null : 'Cinq chiffres attendus',
            ),
            _champ(_ville, 'Ville'),
            const SizedBox(height: 8),
            Text('Paiement', style: Theme.of(context).textTheme.titleMedium),
            if (_paiement == null)
              const Text('Aucun moyen de paiement disponible dans l’app.'),
            for (final code in panier.paiementsSansCarte) _choixPaiement(code),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _envoi || _paiement == null ? null : _valider,
              child: _envoi
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('Valider et payer ${formaterPrix(panier.totalCentimes)}'),
            ),
          ),
        ),
      ),
    );
  }

  // Un moyen de paiement, avec un rond coché s'il est choisi.
  Widget _choixPaiement(String code) {
    final choisi = _paiement == code;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: !_envoi,
      selected: choisi,
      leading: Icon(
        choisi ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      ),
      title: Text(nomDuPaiement(code)),
      onTap: () => setState(() => _paiement = code),
    );
  }

  // Un champ du formulaire. La place du message d'erreur est réservée
  // (helperText: ' ') pour que rien ne bouge quand une erreur apparaît.
  Widget _champ(
    TextEditingController controleur,
    String libelle, {
    TextInputType? clavier,
    String? Function(String valeur)? validateur,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: TextFormField(
        controller: controleur,
        keyboardType: clavier,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: libelle,
          helperText: ' ',
          border: const OutlineInputBorder(),
        ),
        validator: (valeur) {
          final texte = (valeur ?? '').trim();
          if (texte.isEmpty) return 'Champ à remplir';
          if (validateur != null) return validateur(texte);
          return null; // null = aucune erreur
        },
      ),
    );
  }
}

/// Traduit le code d'un moyen de paiement WooCommerce.
String nomDuPaiement(String code) {
  // `switch` version expression : renvoie directement une valeur.
  return switch (code) {
    'bacs' => 'Virement bancaire',
    'cheque' => 'Chèque',
    'cod' => 'Paiement à la livraison',
    _ => code, // `_` : tous les autres cas
  };
}

/// L'écran affiché une fois la commande enregistrée par WooCommerce.
class ConfirmationScreen extends StatelessWidget {
  final Commande commande;
  final int totalCentimes;

  const ConfirmationScreen({
    super.key,
    required this.commande,
    required this.totalCentimes,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Merci, votre commande est enregistrée',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Commande n° ${commande.numero}, ${formaterPrix(totalCentimes)} TTC.\n'
                'Elle apparaît dès maintenant dans WooCommerce.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProduitsScreen(),
                    ),
                    (route) => false,
                  ),
                  child: const Text('Retour à la boutique'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
