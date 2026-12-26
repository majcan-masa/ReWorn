import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'categories.dart';

Future<String?> showCategoryPicker(BuildContext context, {String? selected}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.background,
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.8,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          const Text(
            'Izberi kategorijo',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          for (final group in categoryGroups) ...[
            const SizedBox(height: 18),
            Text(
              group.name,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final category in group.categories)
                  ChoiceChip(
                    key: ValueKey('category-$category'),
                    label: Text(category),
                    selected: category == selected,
                    showCheckmark: false,
                    selectedColor: AppColors.primaryGreen,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: category == selected
                          ? Colors.white
                          : AppColors.textDark,
                    ),
                    side: const BorderSide(color: AppColors.borderLight),
                    onSelected: (_) => Navigator.pop(context, category),
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}
