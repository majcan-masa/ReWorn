import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'auth_service.dart';
import 'models.dart';
import 'profile_photo.dart';
import 'user_profile.dart';

// --- 5. ZASLON: PROFIL (podatki iz Firestore + Moje objave) ---
class ProfileScreen extends StatelessWidget {
  final UserProfile profile;
  final List<ClothingItem> myItems;
  final AuthService authService;
  final Function(String id) onDeleteItem;

  const ProfileScreen({
    super.key,
    required this.profile,
    required this.myItems,
    required this.authService,
    required this.onDeleteItem,
  });

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: AppColors.primaryGreen),
    );
  }

  Future<void> _changePhoto(BuildContext context) async {
    try {
      final photo = await pickProfilePhoto();
      if (photo != null) await authService.updatePhoto(profile.uid, photo);
    } catch (_) {
      if (context.mounted) _snack(context, 'Slike ni bilo mogoče shraniti.');
    }
  }

  void _showEditProfileDialog(BuildContext context) {
    final nameCtrl = TextEditingController(text: profile.name);
    final locCtrl = TextEditingController(text: profile.location);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Uredi profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('editName'),
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Ime in priimek'),
            ),
            TextField(
              key: const Key('editLocation'),
              controller: locCtrl,
              decoration: const InputDecoration(labelText: 'Kraj'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Prekliči'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await authService.updateProfile(
                  profile.uid,
                  name: nameCtrl.text,
                  location: locCtrl.text,
                );
                if (context.mounted) _snack(context, 'Profil je shranjen.');
              } catch (_) {
                if (context.mounted) {
                  _snack(context, 'Profila ni bilo mogoče shraniti.');
                }
              }
            },
            child: const Text('Shrani'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Zgornji del profila (avatar + ime + Uredi profil)
          Row(
            children: [
              GestureDetector(
                onTap: () => _changePhoto(context),
                child: ProfileAvatar(photoBase64: profile.photoBase64),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton(
                      onPressed: () => _showEditProfileDialog(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textDark,
                        side: const BorderSide(color: AppColors.borderLight),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 32),
                      ),
                      child: const Text(
                        'Uredi profil',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _infoRow(
            Icons.location_on_outlined,
            profile.location.isEmpty ? 'Kraj ni vpisan' : profile.location,
          ),
          _infoRow(Icons.alternate_email, profile.username),
          _infoRow(
            Icons.my_location,
            profile.locationConsent
                ? 'Uporaba lokacije je dovoljena'
                : 'Uporaba lokacije ni dovoljena',
          ),
          const SizedBox(height: 24),
          // Moje objave + števec oblačil
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Moje objave',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              Text(
                '${myItems.length} oblačil',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 3-stolpčna mreža objav (kot v Figmi)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 12,
              childAspectRatio: 0.78,
            ),
            itemCount: myItems.length,
            itemBuilder: (context, index) {
              final item = myItems[index];
              return GestureDetector(
                onLongPress: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text('Izbrišem "${item.title}"?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Ne'),
                        ),
                        TextButton(
                          onPressed: () {
                            onDeleteItem(item.id);
                            Navigator.pop(ctx);
                          },
                          child: const Text(
                            'Izbriši',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: item.placeholderColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          item.icon,
                          color: AppColors.primaryGreen,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => authService.logout(),
              icon: const Icon(Icons.logout),
              label: const Text('Odjava'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
