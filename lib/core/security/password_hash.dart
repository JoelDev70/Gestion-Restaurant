import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Empreinte locale des mots de passe de démonstration.
/// Ce n'est pas un substitut à un annuaire distant chiffré.
String hashPassword(String password) {
  final bytes = utf8.encode('brasserie-lumiere::$password');
  return sha256.convert(bytes).toString();
}

bool passwordMatches(String password, String hash) => hashPassword(password) == hash;
