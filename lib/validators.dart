library;
final _usernamePattern = RegExp(r'^[a-z][a-z0-9_.]{2,19}$');
final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');


String normalizeUsername(String input) => input.trim().toLowerCase();
String? validateEmail(String email) {
  if (email.trim().isEmpty) return 'Vnesi e-poštni naslov.';
  if (!_emailPattern.hasMatch(email.trim())) {
    return 'Vnesi veljaven e-poštni naslov.';
  }
  return null;
}

String? validateUsername(String username) {
  if (!_usernamePattern.hasMatch(username)) {
    return 'Uporabniško ime: 3–20 znakov, začne se s črko; '
        'dovoljene so črke (brez šumnikov), številke, _ in pika.';
  }
  return null;
}

String? validatePassword(String password) {
  if (password.length < 8) return 'Geslo mora vsebovati vsaj 8 znakov.';
  if (!RegExp(r'[A-Z]').hasMatch(password)) {
    return 'Geslo mora vsebovati vsaj eno veliko črko.';
  }
  if (!RegExp(r'[a-z]').hasMatch(password)) {
    return 'Geslo mora vsebovati vsaj eno malo črko.';
  }
  if (!RegExp(r'[0-9]').hasMatch(password)) {
    return 'Geslo mora vsebovati vsaj eno številko.';
  }
  return null;
}

String? validateAuthForm({
  required bool isLogin,
  required String email,
  required String password,
  String username = '',
  bool locationConsent = false,
  String city = '',
}) {
  if (email.trim().isEmpty || password.isEmpty) {
    return 'Prosim, izpolni vsa polja.';
  }
  if (isLogin) return null;

  return validateUsername(username) ??
      validateEmail(email) ??
      validatePassword(password) ??
      (locationConsent
          ? null
          : 'Za registracijo se moraš strinjati z uporabo lokacije.') ??
      (city.trim().isEmpty
          ? 'Vnesi kraj ali dovoli dostop do lokacije.'
          : null);
}
