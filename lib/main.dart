import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'auth_screen.dart';
import 'auth_service.dart';
import 'categories.dart';
import 'category_picker.dart';
import 'clothing_service.dart';
import 'firebase_options.dart';
import 'item_details_screen.dart';
import 'location_service.dart';
import 'models.dart';
import 'profile_screen.dart';
import 'user_profile.dart';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ReWornApp(
      authService: AuthService(),
      locationProvider: DeviceLocationProvider(),
    ),
  );
}

class ReWornApp extends StatelessWidget {
  final AuthService authService;
  final LocationProvider locationProvider;
  final ClothingService? clothingService;

  const ReWornApp({
    super.key,
    required this.authService,
    required this.locationProvider,
    this.clothingService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReWorn',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryGreen,
        ),
      ),
      home: AuthGate(
        authService: authService,
        locationProvider: locationProvider,
        clothingService: clothingService,
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  final AuthService authService;
  final LocationProvider locationProvider;
  final ClothingService? clothingService;

  const AuthGate({
    super.key,
    required this.authService,
    required this.locationProvider,
    this.clothingService,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authService.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return MainNavigationScreen(
            user: snapshot.data!,
            authService: authService,
            clothingService: clothingService,
          );
        }

        return AuthScreen(
          authService: authService,
          locationProvider: locationProvider,
        );
      },
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  final User user;
  final AuthService authService;
  final ClothingService? clothingService;

  const MainNavigationScreen({
    super.key,
    required this.user,
    required this.authService,
    this.clothingService,
  });

  @override
  State<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late final ClothingService _clothingService =
      widget.clothingService ?? ClothingService();

  // En sam tok za ves čas prijave. Če bi ga ustvarili v build(), bi se
  // oblačila ob vsakem kliku v navigaciji znova prenesla iz Firestore.
  late final Stream<List<ClothingItem>> _itemsStream =
      _clothingService.getClothingItems();

  int _selectedIndex = 0;
  UserProfile? _profile;
  StreamSubscription<UserProfile?>? _profileSub;

  @override
  void initState() {
    super.initState();

    _profileSub = widget.authService
        .profileStream(widget.user.uid)
        .listen((profile) {
      if (mounted && profile != null) {
        setState(() => _profile = profile);
      }
    });
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    super.dispose();
  }


Future<void> _addClothing(ClothingItem item) async {
  debugPrint('Klic funkcije _addClothing');
  debugPrint('Oblačilo: ${item.title}');
  debugPrint('Uporabnik: ${item.ownerId}');

  await _clothingService.addClothing(item);

  if (!mounted) return;

  setState(() {
    _selectedIndex = 4;
  });

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Oblačilo je bilo uspešno objavljeno!'),
    ),
  );
}


  Future<void> _deleteItem(String id) async {
    try {
      await _clothingService.deleteClothing(id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Oblačilo je bilo izbrisano.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Napaka pri brisanju: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClothingItem>>(
      stream: _itemsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text(
                'Napaka pri nalaganju oblačil: ${snapshot.error}',
              ),
            ),
          );
        }

        final allItems = snapshot.data ?? [];

        // Oblačila trenutno prijavljenega uporabnika.
        final myItems = allItems
            .where((item) => item.ownerId == widget.user.uid)
            .toList();

        // Oblačila drugih uporabnikov.
        final otherItems = allItems
            .where((item) => item.ownerId != widget.user.uid)
            .toList();

        final screens = [
          HomeScreen(
          items: otherItems,
          location: _profile?.location ?? '',
        ),
          ClothingListScreen(
            title: 'Razišči vsa oblačila',
            items: allItems,
          ),
          AddClothingScreen(
            ownerId: widget.user.uid,
            ownerName: _profile?.displayName ?? '',
            location: _profile?.location ?? '',
            onPublish: _addClothing,
          ),
          const Center(
            child: Text('Sporočila'),
          ),
          _profile == null
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : ProfileScreen(
                  profile: _profile!,
                  myItems: myItems,
                  authService: widget.authService,
                  onDeleteItem: _deleteItem,
                ),
        ];

        return Scaffold(
          body: SafeArea(
            child: screens[_selectedIndex],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) {
              setState(() => _selectedIndex = index);
            },
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppColors.primaryGreen,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                label: 'Domov',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.search),
                label: 'Razišči',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.add_circle_outline),
                label: 'Dodaj',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble_outline),
                label: 'Sporočila',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                label: 'Profil',
              ),
            ],
          ),
        );
      },
    );
  }
}


class HomeScreen extends StatefulWidget {
  final List<ClothingItem> items;
  final String location;

  const HomeScreen({
    super.key,
    required this.items,
    required this.location,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String _selectedCategory = 'Vse';
  String _searchText = '';

  // Na domačem zaslonu filtriramo po skupinah: »Hlače« pokaže tudi kavbojke.
  final List<String> _categories = [
    'Vse',
    for (final group in categoryGroups) group.name,
  ];

  List<ClothingItem> get _filteredItems {
    return widget.items.where((item) {
      final matchesCategory = _selectedCategory == 'Vse' ||
          groupOf(item.category).name == _selectedCategory;

      final search = _searchText.toLowerCase();
      final matchesSearch = search.isEmpty ||
          item.title.toLowerCase().contains(search) ||
          item.category.toLowerCase().contains(search);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  void _nextItem() {
    final items = _filteredItems;

    if (items.isEmpty) return;

    setState(() {
      _currentIndex++;

      if (_currentIndex >= items.length) {
        _currentIndex = 0;
      }
    });
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.items != widget.items) {
      _currentIndex = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;

    if (items.isEmpty) {
      return Column(
        children: [
          _buildHeader(),
          _buildCategoryChips(),
          const Expanded(
            child: Center(
              child: Text(
                'Trenutno ni oblačil za prikaz.',
                style: TextStyle(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      );
    }

    final safeIndex = _currentIndex % items.length;
    final item = items[safeIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),

        _buildCategoryChips(),

        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Oblačila zate',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                '${safeIndex + 1} / ${items.length}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Card(
              color: Colors.white,
              elevation: 2,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: InkWell(
                onTap: () => openItemDetails(context, item),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SizedBox(
                        width: double.infinity,
                        child: item.imageBase64 != null &&
                                item.imageBase64!.isNotEmpty
                            ? Container(
                              color: Colors.white,
                              width: double.infinity,
                              child: Image.memory(
                                base64Decode(item.imageBase64!),
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return _imagePlaceholder(item);
                                },
                              ),
                            )
                            : _imagePlaceholder(item),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.info_outline,
                                color: AppColors.textMuted,
                                size: 22,
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Wrap(
                            spacing: 7,
                            children: [
                              _detailChip(item.size),
                              _detailChip(item.condition),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 15,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  item.location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Column(
                children: [
                  SizedBox(
                    width: 58,
                    height: 58,
                    child: OutlinedButton(
                      onPressed: _nextItem,
                      style: OutlinedButton.styleFrom(
                        shape: const CircleBorder(),
                        padding: EdgeInsets.zero,
                        side: const BorderSide(
                          color: AppColors.borderLight,
                        ),
                        backgroundColor: Colors.white,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 30,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Preskoči',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),

              const SizedBox(width: 55),

              Column(
                children: [
                  SizedBox(
                    width: 58,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: _nextItem,
                      style: ElevatedButton.styleFrom(
                        shape: const CircleBorder(),
                        padding: EdgeInsets.zero,
                        backgroundColor: AppColors.primaryGreen,
                        elevation: 0,
                      ),
                      child: const Icon(
                        Icons.favorite,
                        size: 29,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Všeč mi je',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _categories.map((category) {
            final selected = _selectedCategory == category;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(category),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _selectedCategory = category;
                    _currentIndex = 0;
                  });
                },
                selectedColor: AppColors.primaryGreen,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: selected
                      ? Colors.white
                      : AppColors.textDark,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
                side: BorderSide(
                  color: selected
                      ? AppColors.primaryGreen
                      : AppColors.borderLight,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'ReWorn',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryGreen,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.notifications_none),
                color: AppColors.primaryGreen,
              ),
            ],
          ),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                widget.location.isEmpty
                    ? 'Lokacija ni nastavljena'
                    : widget.location,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) {
              setState(() {
                _searchText = value;
                _currentIndex = 0;
              });
            },
            decoration: InputDecoration(
              hintText: 'Poišči oblačilo, znamko ...',
              hintStyle: const TextStyle(fontSize: 12),
              prefixIcon: const Icon(
                Icons.search,
                size: 20,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.borderLight,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.borderLight,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder(ClothingItem item) {
    return Container(
      color: item.placeholderColor,
      child: Icon(
        item.icon,
        size: 65,
        color: AppColors.primaryGreen,
      ),
    );
  }

  Widget _detailChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}


class ClothingListScreen extends StatelessWidget {
  final String title;
  final List<ClothingItem> items;

  const ClothingListScreen({
    super.key,
    required this.title,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: Text('Trenutno ni objavljenih oblačil.'),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.62,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];

                    return Card(
                      color: Colors.white,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => openItemDetails(context, item),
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
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.size} · ${item.condition}',
                                  ),
                                  Text(
                                    item.location,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class ProfileItemsScreen extends StatelessWidget {
  final String ownerName;
  final List<ClothingItem> items;

  const ProfileItemsScreen({
    super.key,
    required this.ownerName,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Moj profil',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(ownerName),
              const SizedBox(height: 12),
              Text('Moja oblačila (${items.length})'),
            ],
          ),
        ),
        Expanded(
          child: ClothingListScreen(
            title: '',
            items: items,
          ),
        ),
      ],
    );
  }
}

class AddClothingScreen extends StatefulWidget {
  final String ownerId;
  final String ownerName;
  final String location;
  final Future<void> Function(ClothingItem) onPublish;

  const AddClothingScreen({
    super.key,
    required this.ownerId,
    required this.ownerName,
    required this.location,
    required this.onPublish,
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

  Uint8List? _selectedImageBytes;
  String? _imageBase64;

  final ImagePicker _imagePicker = ImagePicker();

  // Velikosti so odvisne od kategorije: obutev ima številke, ostalo XS–XXL.
  List<String> get _sizes => _category == null
      ? clothingSizes
      : groupOf(_category!).sizes;

  final List<String> _conditions = [
    'Kot novo',
    'Zelo dobro',
    'Dobro',
    'Zadovoljivo',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  // Izbira fotografije iz galerije in stiskanje za Firestore.
  Future<void> _pickImage() async {
    if (_isPickingImage || _isSaving) return;

    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
      );

      if (pickedFile == null) return;

      if (mounted) {
        setState(() => _isPickingImage = true);
      }

      final originalBytes = await pickedFile.readAsBytes();

      // Najprej poskusimo z dobro kakovostjo.
      Uint8List compressedBytes =
          await FlutterImageCompress.compressWithList(
        originalBytes,
        minWidth: 1000,
        minHeight: 1000,
        quality: 65,
        format: CompressFormat.jpeg,
        keepExif: false,
      );

      // Če je slika prevelika, jo dodatno zmanjšamo.
      if (compressedBytes.length > 550 * 1024) {
        compressedBytes = await FlutterImageCompress.compressWithList(
          originalBytes,
          minWidth: 800,
          minHeight: 800,
          quality: 50,
          format: CompressFormat.jpeg,
          keepExif: false,
        );
      }

      // Zadnji poskus za zelo velike fotografije.
      if (compressedBytes.length > 550 * 1024) {
        compressedBytes = await FlutterImageCompress.compressWithList(
          originalBytes,
          minWidth: 650,
          minHeight: 650,
          quality: 40,
          format: CompressFormat.jpeg,
          keepExif: false,
        );
      }

      if (compressedBytes.isEmpty ||
          compressedBytes.length > 550 * 1024) {
        throw Exception(
          'Fotografija je prevelika. Poskusi z drugo fotografijo.',
        );
      }

      if (!mounted) return;

      setState(() {
        _selectedImageBytes = compressedBytes;
        _imageBase64 = base64Encode(compressedBytes);
        _isPickingImage = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isPickingImage = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Napaka pri izbiri fotografije: $e'),
        ),
      );
    }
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
      imageBase64: _imageBase64,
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
        _selectedImageBytes = null;
        _imageBase64 = null;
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
            onTap: _isSaving || _isPickingImage
                ? null
                : _pickImage,
            child: Container(
              width: double.infinity,
              height: 210,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryGreen.withOpacity(0.35),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _isPickingImage
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : _selectedImageBytes != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(
                              _selectedImageBytes!,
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
                              'Izberi fotografijo iz galerije',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
            ),
          ),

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
            onTap: _isSaving ? null : _pickCategory,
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
            // Nov ključ ponastavi polje, ko se zamenja seznam velikosti.
            key: ValueKey(_sizes),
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
            initialValue: _condition,
            items: _conditions.map((condition) {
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
              onPressed: _isSaving || _isPickingImage
                  ? null
                  : _submit,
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
}
