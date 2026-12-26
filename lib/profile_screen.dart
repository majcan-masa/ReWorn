import 'dart:convert';
import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'auth_service.dart';
import 'item_details_screen.dart';
import 'models.dart';
import 'profile_photo.dart';
import 'user_profile.dart';

class ProfileScreen extends StatelessWidget {
  final UserProfile profile;
  final List<ClothingItem> myItems;
  final AuthService authService;
  final Future<void> Function(String id) onDeleteItem;

  const ProfileScreen({
    super.key,
    required this.profile,
    required this.myItems,
    required this.authService,
    required this.onDeleteItem,
  });

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  Future<void> _changePhoto(BuildContext context) async {
    try {
      final photo = await pickProfilePhoto();

      if (photo != null) {
        await authService.updatePhoto(profile.uid, photo);
      }
    } catch (_) {
      if (context.mounted) {
        _snack(context, 'Slike ni bilo mogoče shraniti.');
      }
    }
  }

  void _showEditProfileDialog(BuildContext context) {
    // Krmilnikov ne sprostimo takoj ob zaprtju: okno se takrat še zapira in
    // polji ju še uporabljata, zato bi se aplikacija sesula.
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
              decoration: const InputDecoration(
                labelText: 'Ime in priimek',
              ),
            ),
            TextField(
              key: const Key('editLocation'),
              controller: locCtrl,
              decoration: const InputDecoration(
                labelText: 'Kraj',
              ),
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

                if (context.mounted) {
                  _snack(context, 'Profil je shranjen.');
                }
              } catch (_) {
                if (context.mounted) {
                  _snack(
                    context,
                    'Profila ni bilo mogoče shraniti.',
                  );
                }
              }
            },
            child: const Text('Shrani'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ClothingItem item,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Izbriši objavo?'),
        content: Text(
          'Ali res želiš izbrisati oblačilo »${item.title}«?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Prekliči'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Izbriši',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await onDeleteItem(item.id);
    }
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemCard(BuildContext context, ClothingItem item) {
    return GestureDetector(
      onTap: () => openItemDetails(context, item),
      onLongPress: () => _confirmDelete(context, item),
      child: Card(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: item.imageBase64 != null &&
                        item.imageBase64!.isNotEmpty
                    ? Image.memory(
                        base64Decode(item.imageBase64!),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: item.placeholderColor,
                            child: Icon(
                              item.icon,
                              size: 50,
                              color: AppColors.primaryGreen,
                            ),
                          );
                        },
                      )
                    : Container(
                        color: item.placeholderColor,
                        child: Icon(
                          item.icon,
                          size: 50,
                          color: AppColors.primaryGreen,
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('${item.size} · ${item.condition}'),
                  Text(
                    item.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _changePhoto(context),
                child: ProfileAvatar(
                  photoBase64: profile.photoBase64,
                ),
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
                      onPressed: () =>
                          _showEditProfileDialog(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textDark,
                        side: const BorderSide(
                          color: AppColors.borderLight,
                        ),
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
            profile.location.isEmpty
                ? 'Kraj ni vpisan'
                : profile.location,
          ),

          _infoRow(
            Icons.alternate_email,
            profile.username,
          ),

          _infoRow(
            Icons.my_location,
            profile.locationConsent
                ? 'Uporaba lokacije je dovoljena'
                : 'Uporaba lokacije ni dovoljena',
          ),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Moje objave',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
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

          if (myItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text('Še nimaš objavljenih oblačil.'),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 10,
              childAspectRatio: 0.62,
            ),
              itemCount: myItems.length,
              itemBuilder: (context, index) {
                return _itemCard(context, myItems[index]);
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