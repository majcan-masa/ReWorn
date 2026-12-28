import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'ai_service.dart';
import 'app_colors.dart';
import 'categories.dart';
import 'category_picker.dart';
import 'models.dart';
import 'photo_picker.dart';

class AddClothingScreen extends StatefulWidget {
  final String ownerId;
  final String ownerName;
  final String location;
  final Future<void> Function(ClothingItem) onPublish;
  final AiService? aiService;
  final PhotoPicker? photoPicker;

  const AddClothingScreen({
    super.key,
    required this.ownerId,
    required this.ownerName,
    required this.location,
    required this.onPublish,
    this.aiService,
    this.photoPicker,
  });

  @override
  State<AddClothingScreen> createState() => _AddClothingScreenState();
}

class _AddClothingScreenState extends State<AddClothingScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  late final _locationController =
      TextEditingController(text: widget.location);

  String? _category;
  String _size = 'M';
  String _condition = 'Zelo dobro';

  bool _isSaving = false;
  bool _isPickingImage = false;
  bool _isAskingAi = false;

  Uint8List? _photo;
  Uint8List? _label;

  // Kar je nazadnje vpisal AI. Uporabničinega besedila nikoli ne prepišemo.
  String _aiTitle = '';
  String _aiDescription = '';
  String? _aiNote;

  late final AiService _ai = widget.aiService ?? AiService();
  late final PhotoPicker _photoPicker = widget.photoPicker ?? PhotoPicker();

  bool get _isBusy => _isSaving || _isPickingImage || _isAskingAi;

  // Velikosti so odvisne od kategorije: obutev ima številke, ostalo XS–XXL.
  List<String> get _sizes => _category == null
      ? clothingSizes
      : groupOf(_category!).sizes;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  /// Na telefonu ponudi kamero ali galerijo, v brskalniku odpre datoteke.
  Future<ImageSource?> _chooseSource() async {
    if (kIsWeb) return ImageSource.gallery;

    return showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Fotografiraj'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Izberi iz galerije'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPhoto({required bool isLabel}) async {
    if (_isBusy) return;

    final source = await _chooseSource();
    if (source == null || !mounted) return;

    setState(() => _isPickingImage = true);

    try {
      final bytes = await _photoPicker.pick(source);
      if (!mounted || bytes == null) return;

      setState(() {
        if (isLabel) {
          _label = bytes;
        } else {
          _photo = bytes;
        }
        _aiNote = null;
      });
    } catch (e) {
      _showMessage('Napaka pri izbiri fotografije: $e');
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  Future<void> _fillWithAi() async {
    final photo = _photo;
    if (photo == null || _isBusy) return;

    setState(() {
      _isAskingAi = true;
      _aiNote = null;
    });

    try {
      final suggestion = await _ai.describe(photo: photo, label: _label);
      if (mounted) setState(() => _apply(suggestion));
    } on AiException catch (e) {
      _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _isAskingAi = false);
    }
  }

  void _apply(ClothingSuggestion suggestion) {
    final title = suggestion.title;
    if (title != null && _canReplace(_titleController, _aiTitle)) {
      _titleController.text = _aiTitle = title;
    }

    final description = suggestion.description;
    if (description != null &&
        _canReplace(_descriptionController, _aiDescription)) {
      _descriptionController.text = _aiDescription = description;
    }

    _category = suggestion.category ?? _category;
    _condition = suggestion.condition ?? _condition;
    if (suggestion.size != null) {
      _size = suggestion.size!;
    } else if (!_sizes.contains(_size)) {
      _size = _sizes.first;
    }

    _aiNote = [
      'Izpolnjeno z AI, ki se lahko zmoti. Pred objavo preveri podatke.',
      if (suggestion.category == null) 'Kategorijo izberi ročno.',
      _sizeNote(suggestion),
    ].join(' ');
  }

  bool _canReplace(TextEditingController controller, String lastAiText) {
    final current = controller.text.trim();
    return current.isEmpty || current == lastAiText;
  }

  String _sizeNote(ClothingSuggestion suggestion) {
    if (_label == null) {
      return 'Velikost izberi ročno ali dodaj fotografijo etikete.';
    }
    if (suggestion.sizeText == null) {
      return 'Velikosti na etiketi ni bilo mogoče prebrati, izberi jo ročno.';
    }
    if (suggestion.size == null) {
      return 'Na etiketi piše »${suggestion.sizeText}«. Velikost izberi ročno.';
    }
    return 'Na etiketi piše »${suggestion.sizeText}«, '
        'zato je izbrana velikost ${suggestion.size}.';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickCategory() async {
    final category = await showCategoryPicker(context, selected: _category);

    if (category == null || !mounted) return;

    setState(() {
      _category = category;

      // Prejšnja velikost morda ne obstaja več (npr. M pri supergah).
      if (!_sizes.contains(_size)) {
        _size = _sizes.first;
      }
    });
  }

  Future<void> _submit() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vnesi ime oblačila.'),
        ),
      );
      return;
    }

    final category = _category;
    if (category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izberi kategorijo oblačila.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final item = ClothingItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      category: category,
      size: _size,
      condition: _condition,
      location: _locationController.text.trim(),
      description: _descriptionController.text.trim(),
      ownerName: widget.ownerName,
      ownerId: widget.ownerId,
      imageBase64: _photo == null ? null : base64Encode(_photo!),
      createdAt: DateTime.now(),
      placeholderColor: const Color(0xFFD5DDD6),
      icon: Icons.checkroom,
      isMine: true,
    );

    try {
      await widget.onPublish(item);

      if (!mounted) return;

      setState(() {
        _titleController.clear();
        _descriptionController.clear();
        _photo = null;
        _label = null;
        _aiNote = null;
        _isSaving = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Napaka pri shranjevanju: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dodaj oblačilo',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          // FOTOGRAFIJA
          const Text('Fotografija'),
          const SizedBox(height: 10),

          GestureDetector(
            key: const Key('photoField'),
            onTap: _isBusy ? null : () => _pickPhoto(isLabel: false),
            child: Container(
              width: double.infinity,
              height: 210,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryGreen.withValues(alpha: 0.35),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _isPickingImage
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : _photo != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(
                              _photo!,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                color: Colors.black54,
                                child: const Text(
                                  'Tapni za zamenjavo fotografije',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              size: 42,
                              color: AppColors.primaryGreen,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Dodaj fotografijo oblačila',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'AI bo iz nje izpolnil obrazec',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
            ),
          ),

          const SizedBox(height: 10),
          _buildLabelField(),
          const SizedBox(height: 12),
          _buildAiButton(),

          const SizedBox(height: 20),

          const Text('Ime oblačila'),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              hintText: 'npr. Pleten pulover',
            ),
          ),

          const SizedBox(height: 16),
          const Text('Kategorija'),
          InkWell(
            key: const Key('categoryField'),
            onTap: _isBusy ? null : _pickCategory,
            child: InputDecorator(
              isEmpty: _category == null,
              decoration: const InputDecoration(
                hintText: 'Izberi, npr. kavbojke ali pulover',
                suffixIcon: Icon(Icons.keyboard_arrow_down),
              ),
              child: _category == null ? null : Text(_category!),
            ),
          ),

          const SizedBox(height: 16),
          const Text('Velikost'),
          DropdownButtonFormField<String>(
            // Nov ključ osveži polje, ko se spremeni seznam ali izbere AI.
            key: ValueKey((_sizes, _size)),
            initialValue: _size,
            items: _sizes.map((size) {
              return DropdownMenuItem(
                value: size,
                child: Text(size),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _size = value);
              }
            },
          ),

          const SizedBox(height: 16),
          const Text('Stanje'),
          DropdownButtonFormField<String>(
            key: ValueKey(_condition),
            initialValue: _condition,
            items: clothingConditions.map((condition) {
              return DropdownMenuItem(
                value: condition,
                child: Text(condition),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _condition = value);
              }
            },
          ),

          const SizedBox(height: 16),
          const Text('Lokacija'),
          TextField(
            controller: _locationController,
            decoration: const InputDecoration(
              hintText: 'Lokacija',
            ),
          ),

          const SizedBox(height: 16),
          const Text('Opis'),
          TextField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Opiši oblačilo ...',
            ),
          ),

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isBusy ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(15),
              ),
              child: _isSaving
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : const Text('Objavi oblačilo'),
            ),
          ),
        ],
      ),
    );
  }

  /// Fotografija etikete je samo za AI in se ne objavi.
  Widget _buildLabelField() {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: const Key('labelField'),
        enabled: !_isBusy,
        leading: _label == null
            ? const Icon(Icons.sell_outlined, color: AppColors.primaryGreen)
            : ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.memory(
                  _label!,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              ),
        title: Text(
          _label == null ? 'Dodaj fotografijo etikete' : 'Etiketa je dodana',
        ),
        subtitle: const Text('Neobvezno, za velikost. Ne bo objavljena.'),
        trailing: _label == null
            ? null
            : IconButton(
                tooltip: 'Odstrani etiketo',
                icon: const Icon(Icons.close),
                onPressed: _isBusy ? null : () => setState(() => _label = null),
              ),
        onTap: () => _pickPhoto(isLabel: true),
      ),
    );
  }

  Widget _buildAiButton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          key: const Key('aiButton'),
          onPressed: _photo == null || _isBusy ? null : _fillWithAi,
          icon: _isAskingAi
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome),
          label: Text(
            _isAskingAi ? 'AI pregleduje fotografijo ...' : 'Izpolni z AI',
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _aiNote ??
              'Ob kliku se fotografiji pošljeta v obdelavo storitvi '
                  'Cloudflare AI.',
          key: const Key('aiNote'),
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
