import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'add_clothing_screen.dart';
import 'ai_service.dart';
import 'app_colors.dart';
import 'auth_screen.dart';
import 'auth_service.dart';
import 'categories.dart';
import 'clothing_service.dart';
import 'firebase_options.dart';
import 'item_details_screen.dart';
import 'like_service.dart';
import 'location_service.dart';
import 'models.dart';
import 'photo_picker.dart';
import 'profile_screen.dart';
import 'user_profile.dart';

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
  final LikeService? likeService;
  final AiService? aiService;
  final PhotoPicker? photoPicker;

  const ReWornApp({
    super.key,
    required this.authService,
    required this.locationProvider,
    this.clothingService,
    this.likeService,
    this.aiService,
    this.photoPicker,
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
        likeService: likeService,
        aiService: aiService,
        photoPicker: photoPicker,
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  final AuthService authService;
  final LocationProvider locationProvider;
  final ClothingService? clothingService;
  final LikeService? likeService;
  final AiService? aiService;
  final PhotoPicker? photoPicker;

  const AuthGate({
    super.key,
    required this.authService,
    required this.locationProvider,
    this.clothingService,
    this.likeService,
    this.aiService,
    this.photoPicker,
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
            likeService: likeService,
            aiService: aiService,
            photoPicker: photoPicker,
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
  final LikeService? likeService;
  final AiService? aiService;
  final PhotoPicker? photoPicker;

  const MainNavigationScreen({
    super.key,
    required this.user,
    required this.authService,
    this.clothingService,
    this.likeService,
    this.aiService,
    this.photoPicker,
  });

  @override
  State<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late final ClothingService _clothingService =
      widget.clothingService ?? ClothingService();
  late final LikeService _likeService = widget.likeService ?? LikeService();

  // En sam tok za ves čas prijave. Če bi ga ustvarili v build(), bi se
  // oblačila ob vsakem kliku v navigaciji znova prenesla iz Firestore.
  late final Stream<List<ClothingItem>> _itemsStream =
      _clothingService.getClothingItems();

  int _selectedIndex = 0;
  UserProfile? _profile;
  StreamSubscription<UserProfile?>? _profileSub;

  // null pomeni, da se všečki še nalagajo.
  Set<String>? _likedIds;
  StreamSubscription<Set<String>>? _likesSub;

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

    _likesSub = _likeService.likedItemIds(widget.user.uid).listen(
      (ids) {
        if (mounted) setState(() => _likedIds = ids);
      },
      onError: (Object e) {
        debugPrint('Napaka pri nalaganju všečkov: $e');
        if (mounted) setState(() => _likedIds ??= {});
      },
    );
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    _likesSub?.cancel();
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


  Future<void> _likeItem(ClothingItem item, Set<String> myItemIds) async {
    try {
      await _likeService.saveLike(uid: widget.user.uid, item: item);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Všečka ni bilo mogoče shraniti: $e')),
      );
      return;
    }

    try {
      final isNewMatch = await _likeService.createMatchIfMutual(
        uid: widget.user.uid,
        myName: _profile?.displayName ?? '',
        myItemIds: myItemIds,
        item: item,
      );

      if (!mounted || !isNewMatch) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Ujemanje!'),
          content: Text(
            'Z uporabnikom ${item.ownerName} sta si všečkala oblačila.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('V redu'),
            ),
          ],
        ),
      );
    } catch (e) {
      // Všeček je shranjen, spodletelo je samo preverjanje ujemanja.
      debugPrint('Napaka pri preverjanju ujemanja: $e');
    }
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

        final likedIds = _likedIds;
        final myItemIds = myItems.map((item) => item.id).toSet();

        final screens = [
          likedIds == null
              ? const Center(child: CircularProgressIndicator())
              : HomeScreen(
                  // Že všečkanih oblačil ne prikazujemo več.
                  items: otherItems
                      .where((item) => !likedIds.contains(item.id))
                      .toList(),
                  location: _profile?.location ?? '',
                  onLike: (item) => _likeItem(item, myItemIds),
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
            aiService: widget.aiService,
            photoPicker: widget.photoPicker,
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
  final ValueChanged<ClothingItem> onLike;

  const HomeScreen({
    super.key,
    required this.items,
    required this.location,
    required this.onLike,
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

  List<ClothingItem> get _filteredItems => _filter(widget.items);

  List<ClothingItem> _filter(List<ClothingItem> source) {
    return source.where((item) {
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

    // Ostanemo na istem oblačilu tudi, ko se seznam osveži. Če je trenutno
    // oblačilo izginilo (všeček), isti indeks že kaže na naslednje.
    final oldItems = _filter(oldWidget.items);
    if (oldItems.isEmpty) return;

    final currentId = oldItems[_currentIndex % oldItems.length].id;
    final newIndex =
        _filteredItems.indexWhere((item) => item.id == currentId);

    if (newIndex != -1) _currentIndex = newIndex;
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
                      // Oblačilo izgine s seznama, ko se všeček zapiše,
                      // zato _nextItem() tu ni potreben.
                      onPressed: () => widget.onLike(item),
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