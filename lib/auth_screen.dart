import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'location_service.dart';
import 'profile_photo.dart';
import 'validators.dart';

class AuthScreen extends StatefulWidget {
  final AuthService authService;
  final LocationProvider locationProvider;

  const AuthScreen({
    super.key,
    required this.authService,
    required this.locationProvider,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const _green = Color(0xFF2E4F3E);
  static const _muted = Color(0xFF6E7771);

  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _cityController = TextEditingController();

  // Shranimo si ga, da sporočilo deluje tudi, ko se zaslon že zamenja
  late ScaffoldMessengerState _messenger;

  String? _photoBase64;
  bool _isLogin = true;
  bool _isLoading = false;

  // Privolitev za uporabo lokacije (obvezna za registracijo)
  bool _locationConsent = false;
  bool _isLocating = false;
  double? _latitude;
  double? _longitude;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    _messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickPhoto() async {
    try {
      final photo = await pickProfilePhoto();
      if (photo != null && mounted) setState(() => _photoBase64 = photo);
    } catch (_) {
      _showMessage('Slike ni bilo mogoče naložiti. Izberi manjšo sliko.');
    }
  }

  /// Ko uporabnik obkljuka privolitev, sistem vpraša za dovoljenje
  /// in samodejno izpolnimo kraj.
  Future<void> _onConsentChanged(bool? value) async {
    final consent = value ?? false;
    setState(() {
      _locationConsent = consent;
      if (!consent) {
        _latitude = null;
        _longitude = null;
      }
    });
    if (consent) await _detectLocation();
  }

  Future<void> _detectLocation() async {
    setState(() => _isLocating = true);
    final result = await widget.locationProvider.getCurrentLocation();
    if (!mounted) return;
    setState(() {
      _isLocating = false;
      if (result.isOk) {
        _latitude = result.latitude;
        _longitude = result.longitude;
        if (result.city.isNotEmpty) _cityController.text = result.city;
      }
    });
    if (!result.isOk) _showMessage(result.message);
  }

  Future<void> _submit() async {
    final username = normalizeUsername(_usernameController.text);
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final city = _cityController.text.trim();

    final error = validateAuthForm(
      isLogin: _isLogin,
      email: email,
      password: password,
      username: username,
      locationConsent: _locationConsent,
      city: city,
    );
    if (error != null) {
      _showMessage(error);
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        await widget.authService.login(email: email, password: password);
      } else {
        await widget.authService.register(
          email: email,
          password: password,
          username: username,
          locationConsent: _locationConsent,
          city: city,
          latitude: _latitude,
          longitude: _longitude,
          photoBase64: _photoBase64,
        );
      }
    } on UsernameTakenException {
      _showMessage('To uporabniško ime je že zasedeno. Izberi drugo.');
    } on LocationConsentRequiredException {
      _showMessage('Za registracijo se moraš strinjati z uporabo lokacije.');
    } on FirebaseAuthException catch (e) {
      _showMessage(_authErrorMessage(e.code));
    } on FirebaseException catch (e) {
      _showMessage('Napaka baze (${e.code}). Poskusi znova.');
    } catch (_) {
      _showMessage('Prišlo je do nepričakovane napake. Poskusi znova.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _decoration(String label, {IconData? icon}) =>
      InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
        prefixIcon: icon == null ? null : Icon(icon),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F4),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Icon(Icons.checkroom, size: 65, color: _green),
              const SizedBox(height: 12),
              const Text(
                'ReWorn',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: _green,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isLogin ? 'Dobrodošla nazaj!' : 'Ustvari svoj ReWorn račun',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 32),
              if (!_isLogin) ...[
                GestureDetector(
                  onTap: _isLoading ? null : _pickPhoto,
                  child: ProfileAvatar(photoBase64: _photoBase64, radius: 44),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Profilna slika (neobvezno)',
                  style: TextStyle(fontSize: 12, color: _muted),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('usernameField'),
                  controller: _usernameController,
                  autocorrect: false,
                  decoration: _decoration('Uporabniško ime'),
                ),
                const SizedBox(height: 16),
              ],
              TextField(
                key: const Key('emailField'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _decoration('E-poštni naslov'),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('passwordField'),
                controller: _passwordController,
                obscureText: true,
                decoration: _decoration('Geslo'),
              ),
              if (!_isLogin) ...[
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Geslo: vsaj 8 znakov, velika in mala črka ter številka.',
                    style: TextStyle(fontSize: 12, color: _muted),
                  ),
                ),
                const SizedBox(height: 16),
                _buildLocationConsent(),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('cityField'),
                  controller: _cityController,
                  enabled: _locationConsent,
                  decoration: _decoration(
                    'Kraj',
                    icon: Icons.location_on_outlined,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  key: const Key('submitButton'),
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(_isLogin ? 'Prijava' : 'Registracija'),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                child: Text(
                  _isLogin
                      ? 'Še nimaš računa? Registriraj se'
                      : 'Že imaš račun? Prijavi se',
                  style: const TextStyle(color: _green),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationConsent() {
    // Material (ne Container), da so učinki dotika na ListTile vidni
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xFFE2E0D8)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: CheckboxListTile(
        key: const Key('locationConsent'),
        value: _locationConsent,
        onChanged: _isLoading ? null : _onConsentChanged,
        activeColor: _green,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text(
          'Strinjam se z uporabo moje lokacije',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          _isLocating
              ? 'Iščem lokacijo ...'
              : 'Lokacijo uporabimo za prikaz oblačil v tvoji bližini. '
                    'Shranimo le kraj in približne koordinate (≈ 1 km).',
          style: const TextStyle(fontSize: 12, color: _muted),
        ),
      ),
    );
  }
}

String _authErrorMessage(String code) => switch (code) {
  'email-already-in-use' =>
    'Ta e-poštni naslov je že registriran. Poskusi se prijaviti.',
  'invalid-email' => 'Vnesi veljaven e-poštni naslov.',
  'weak-password' => 'Geslo je prešibko. Izberi močnejše geslo.',
  'user-not-found' ||
  'wrong-password' ||
  'invalid-credential' => 'Napačen e-poštni naslov ali geslo.',
  'too-many-requests' => 'Preveč poskusov. Poskusi znova nekoliko pozneje.',
  'network-request-failed' => 'Preveri internetno povezavo in poskusi znova.',
  _ => 'Nekaj je šlo narobe. Poskusi znova.',
};
