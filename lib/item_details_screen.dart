import 'dart:convert';
import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'categories.dart';
import 'models.dart';

void openItemDetails(BuildContext context, ClothingItem item) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => ItemDetailsScreen(item: item),
    ),
  );
}

class ItemDetailsScreen extends StatelessWidget {
  final ClothingItem item;
  const ItemDetailsScreen({super.key, required this.item});

  String get _categoryText {
    if (item.category.isEmpty) return 'Ni podatka';
    final group = groupOf(item.category).name;
    return group == item.category ? group : '$group · ${item.category}';
  }

  String _formatDate(DateTime date) =>
      '${date.day}. ${date.month}. ${date.year}';

  @override
  Widget build(BuildContext context) {
    final createdAt = item.createdAt;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Podrobnosti'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textDark,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(height: 340, child: _image()),
            ),
            const SizedBox(height: 20),
            Text(
              item.title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 16),
            _row(Icons.category_outlined, 'Kategorija', _categoryText),
            _row(Icons.straighten, 'Velikost', item.size),
            _row(Icons.star_outline, 'Stanje', item.condition),
            _row(Icons.location_on_outlined, 'Lokacija', item.location),
            _row(Icons.person_outline, 'Objavil/a', item.ownerName),
            if (createdAt != null)
              _row(
                Icons.calendar_today_outlined,
                'Objavljeno',
                _formatDate(createdAt),
              ),
            const SizedBox(height: 12),
            const Text(
              'Opis',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              item.description.isEmpty
                  ? 'Oblačilo nima opisa.'
                  : item.description,
              style: const TextStyle(
                fontSize: 15,
                height: 1.4,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _image() {
    final image = item.imageBase64;

    if (image == null || image.isEmpty) return _placeholder();

    return ColoredBox(
      color: Colors.white,
      child: Image.memory(
        base64Decode(image),
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return ColoredBox(
      color: item.placeholderColor,
      child: Icon(item.icon, size: 90, color: AppColors.primaryGreen),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primaryGreen),
          const SizedBox(width: 10),
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Ni podatka' : value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
