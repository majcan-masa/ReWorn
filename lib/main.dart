import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_screen.dart';
import 'auth_service.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const ReWornApp());
}


// --- BARVNA PALETA (po Figmi) ---
class AppColors {
  static const Color primaryGreen = Color(0xFF2E4F3E);
  static const Color lightGreen = Color(0xFFE8EFEA);
  static const Color background = Color(0xFFF8F7F4);
  static const Color cardSurface = Colors.white;
  static const Color textDark = Color(0xFF1E2420);
  static const Color textMuted = Color(0xFF6E7771);
  static const Color borderLight = Color(0xFFE2E0D8);
}

// --- PODATKOVNI MODELI (pripravljeni za kasnejši prenos na Firebase/PostgreSQL) ---
class ClothingItem {
  final String id;
  final String title;
  final String category; // Majice, Hlače, Jakne, Obleke, Dodatki
  final String size; // XS, S, M, L, XL
  final String condition; // Kot novo, Zelo dobro, Dobro, Zadovoljivo
  final String location;
  final String distance;
  final String description;
  final String ownerName;
  final Color placeholderColor;
  final IconData icon;
  final bool isMine;

  ClothingItem({
    required this.id,
    required this.title,
    required this.category,
    required this.size,
    required this.condition,
    required this.location,
    this.distance = '1 km',
    required this.description,
    required this.ownerName,
    required this.placeholderColor,
    required this.icon,
    this.isMine = false,
  });
}

class ChatThread {
  final String userName;
  final String itemTitle;
  final List<ChatMessage> messages;

  ChatThread({
    required this.userName,
    required this.itemTitle,
    required this.messages,
  });
}

class ChatMessage {
  final String text;
  final bool isMe;
  final String time;

  ChatMessage({required this.text, required this.isMe, required this.time});
}

// --- GLAVNA APLIKACIJA ---
class ReWornApp extends StatelessWidget {
  const ReWornApp({super.key});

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
          primary: AppColors.primaryGreen,
          surface: AppColors.background,
        ),
        fontFamily: 'Roboto',
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasData) {
          return const MainNavigationScreen();
        }

        return const AuthScreen();
      },
    );
  }
}

// --- GLAVNA NAVIGACIJA IN STANJE PROTOTIPA ---
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  // Podatki uporabnika (Maja Novak iz Figme)
  String _userName = 'Maja Novak';
  final String _userHandle = '@maja.novak';
  String _userLocation = 'Ljubljana';

  // Začetna oblačila drugih uporabnikov za swipanje
  final List<ClothingItem> _feedItems = [
    ClothingItem(
      id: '1',
      title: 'Pleten pulover',
      category: 'Majice',
      size: 'M',
      condition: 'Zelo dobro',
      location: 'Ljubljana',
      distance: '2 km',
      description: 'Topel bež pleten pulover, nošen samo dvakrat. 100% bombaž.',
      ownerName: 'Ana K.',
      placeholderColor: const Color(0xFFDCD3C6),
      icon: Icons.checkroom,
    ),
    ClothingItem(
      id: '2',
      title: 'Vintage jeans jakna',
      category: 'Jakne',
      size: 'L',
      condition: 'Kot novo',
      location: 'Ljubljana',
      distance: '1.5 km',
      description: 'Oversized svetlo modra jeans jakna, brez sledi uporabe.',
      ownerName: 'Luka M.',
      placeholderColor: const Color(0xFFC5D1D9),
      icon: Icons.dry_cleaning,
    ),
    ClothingItem(
      id: '3',
      title: 'Lanena poletna obleka',
      category: 'Obleke',
      size: 'S',
      condition: 'Zelo dobro',
      location: 'Ljubljana',
      distance: '3 km',
      description: 'Zračna olivno zelena obleka, idealna za toplejše dni.',
      ownerName: 'Sara P.',
      placeholderColor: const Color(0xFFC8D3C5),
      icon: Icons.woman,
    ),
    ClothingItem(
      id: '4',
      title: 'Široke črne hlače',
      category: 'Hlače',
      size: 'M',
      condition: 'Dobro',
      location: 'Ljubljana',
      distance: '800 m',
      description: 'Udobne hlače z visokim pasom, lepo padejo.',
      ownerName: 'Nina T.',
      placeholderColor: const Color(0xFFC9C9C9),
      icon: Icons.straighten,
    ),
  ];

  // Majine objave (iz Figme)
  final List<ClothingItem> _myItems = [
    ClothingItem(
      id: 'm1',
      title: 'Pleten pulover',
      category: 'Majice',
      size: 'M',
      condition: 'Zelo dobro',
      location: 'Ljubljana',
      description: 'Moj najljubši pulover, iščem zamenjavo za jakno.',
      ownerName: 'Maja Novak',
      placeholderColor: const Color(0xFFDAD5CE),
      icon: Icons.checkroom,
      isMine: true,
    ),
    ClothingItem(
      id: 'm2',
      title: 'Jeans jakna',
      category: 'Jakne',
      size: 'M',
      condition: 'Kot novo',
      location: 'Ljubljana',
      description: 'Klasična jeans jakna.',
      ownerName: 'Maja Novak',
      placeholderColor: const Color(0xFFCED6CE),
      icon: Icons.dry_cleaning,
      isMine: true,
    ),
    ClothingItem(
      id: 'm3',
      title: 'Lanena obleka',
      category: 'Obleke',
      size: 'S',
      condition: 'Zelo dobro',
      location: 'Ljubljana',
      description: 'Bež lanena obleka.',
      ownerName: 'Maja Novak',
      placeholderColor: const Color(0xFFDED9CE),
      icon: Icons.woman,
      isMine: true,
    ),
    ClothingItem(
      id: 'm4',
      title: 'Športna majica',
      category: 'Majice',
      size: 'S',
      condition: 'Dobro',
      location: 'Ljubljana',
      description: 'Lahka majica za tek.',
      ownerName: 'Maja Novak',
      placeholderColor: const Color(0xFFD5D7D2),
      icon: Icons.fitness_center,
      isMine: true,
    ),
    ClothingItem(
      id: 'm5',
      title: 'Volnen šal',
      category: 'Dodatki',
      size: 'M',
      condition: 'Kot novo',
      location: 'Ljubljana',
      description: 'Mehak zimski šal.',
      ownerName: 'Maja Novak',
      placeholderColor: const Color(0xFFD6CEC2),
     icon: Icons.checkroom,
      isMine: true,
    ),
    ClothingItem(
      id: 'm6',
      title: 'Črne hlače',
      category: 'Hlače',
      size: 'M',
      condition: 'Zelo dobro',
      location: 'Ljubljana',
      description: 'Klasične črne hlače.',
      ownerName: 'Maja Novak',
      placeholderColor: const Color(0xFFC8C9C7),
      icon: Icons.straighten,
      isMine: true,
    ),
  ];

  // Aktivni pogovori (Matchi)
  final List<ChatThread> _chats = [
    ChatThread(
      userName: 'Ana K.',
      itemTitle: 'Bež jopica',
      messages: [
        ChatMessage(
          text: 'Živjo! Všeč mi je tvoja jeans jakna. Bi zamenjali?',
          isMe: false,
          time: '14:20',
        ),
      ],
    ),
  ];

  void _addNewItem(ClothingItem newItem) {
    setState(() {
      _myItems.insert(0, newItem);
      _selectedIndex = 4; // Preusmeri na profil, da se vidi nova objava
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Oblačilo uspešno objavljeno!'),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  void _handleMatch(ClothingItem likedItem, ClothingItem offeredMyItem) {
    setState(() {
      _chats.insert(
        0,
        ChatThread(
          userName: likedItem.ownerName,
          itemTitle: '${likedItem.title} ↔ ${offeredMyItem.title}',
          messages: [
            ChatMessage(
              text:
                  'Živjo! Predlagam zamenjavo: moj kos "${offeredMyItem.title}" za tvoj "${likedItem.title}".',
              isMe: true,
              time: 'Zdaj',
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeScreen(
        items: _feedItems,
        myItems: _myItems,
        location: _userLocation,
        onMatchConfirmed: _handleMatch,
      ),
      ExploreScreen(allItems: _feedItems),
      AddClothingScreen(
        defaultLocation: _userLocation,
        ownerName: _userName,
        onPublish: _addNewItem,
      ),
      MessagesScreen(chats: _chats),
      ProfileScreen(
        name: _userName,
        handle: _userHandle,
        location: _userLocation,
        myItems: _myItems,
        onUpdateProfile: (newName, newLocation) {
          setState(() {
            _userName = newName;
            _userLocation = newLocation;
          });
        },
        onDeleteItem: (id) {
          setState(() {
            _myItems.removeWhere((item) => item.id == id);
          });
        },
      ),
    ];

    return Scaffold(
      body: SafeArea(child: screens[_selectedIndex]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.borderLight)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.home_outlined, Icons.home, 'Domov'),
            _buildNavItem(1, Icons.search, Icons.search, 'Razišči'),
            _buildCenterAddButton(),
            _buildNavItem(
                3, Icons.chat_bubble_outline, Icons.chat_bubble, 'Sporočila'),
            _buildNavItem(4, Icons.person_outline, Icons.person, 'Profil'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
      int index, IconData icon, IconData activeIcon, String label) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSelected ? activeIcon : icon,
            color: isSelected ? AppColors.primaryGreen : AppColors.textMuted,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: isSelected ? AppColors.primaryGreen : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCenterAddButton() {
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.primaryGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 4),
          const Text(
            'Dodaj',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryGreen,
            ),
          ),
        ],
      ),
    );
  }
}

// --- SKUPNA GLAVA (ReWorn + lokacija + iskalnik) ---
class ReWornHeader extends StatelessWidget {
  final String location;
  final ValueChanged<String>? onSearchChanged;

  const ReWornHeader({
    super.key,
    required this.location,
    this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ReWorn',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 14, color: AppColors.textMuted),
                      const SizedBox(width: 2),
                      Text(
                        '$location in okolica',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ni novih obvestil.')),
                  );
                },
                icon: const Icon(Icons.notifications_none,
                    color: AppColors.textDark),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const Icon(Icons.search, color: AppColors.textMuted, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    onChanged: onSearchChanged,
                    decoration: const InputDecoration(
                      hintText: 'Poišči oblačilo, znamko ...',
                      hintStyle:
                          TextStyle(color: AppColors.textMuted, fontSize: 14),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                const Icon(Icons.tune, color: AppColors.textMuted, size: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- 1. ZASLON: DOMOV (Swipanje kartic) ---
class HomeScreen extends StatefulWidget {
  final List<ClothingItem> items;
  final List<ClothingItem> myItems;
  final String location;
  final Function(ClothingItem liked, ClothingItem offered) onMatchConfirmed;

  const HomeScreen({
    super.key,
    required this.items,
    required this.myItems,
    required this.location,
    required this.onMatchConfirmed,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCategory = 'Vse';
  String _searchQuery = '';
  int _currentIndex = 0;

  final List<String> _categories = ['Vse', 'Majice', 'Hlače', 'Jakne', 'Obleke'];

  List<ClothingItem> get _filteredItems {
    return widget.items.where((item) {
      final matchesCat =
          _selectedCategory == 'Vse' || item.category == _selectedCategory;
      final matchesSearch =
          item.title.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCat && matchesSearch;
    }).toList();
  }

  void _swipeLeft() {
    setState(() {
      _currentIndex++;
    });
  }

  void _swipeRight(ClothingItem item) {
    // Prikaže okno za izbiro lastnega kosa za zamenjavo (kot v uporabniškem scenariju)
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Predlagaj izmenjavo!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'Izberi svoj kos, ki ga ponujaš za "${item.title}":',
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 130,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.myItems.length,
                  itemBuilder: (context, idx) {
                    final myItem = widget.myItems[idx];
                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(ctx);
                        widget.onMatchConfirmed(item, myItem);
                        setState(() => _currentIndex++);
                        _showMatchDialog(item, myItem);
                      },
                      child: Container(
                        width: 110,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: myItem.placeholderColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.primaryGreen),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(myItem.icon,
                                size: 36, color: AppColors.primaryGreen),
                            const SizedBox(height: 8),
                            Text(
                              myItem.title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMatchDialog(ClothingItem liked, ClothingItem offered) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Ujemanje! 🎉', textAlign: TextAlign.center),
        content: Text(
          'Predlog za zamenjavo (${offered.title} ↔ ${liked.title}) je bil poslan uporabniku ${liked.ownerName}. Pogovor najdeš v zavihku Sporočila.',
          textAlign: TextAlign.center,
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Super!'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleList = _filteredItems;
    final hasCards = _currentIndex < visibleList.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReWornHeader(
          location: widget.location,
          onSearchChanged: (val) => setState(() {
            _searchQuery = val;
            _currentIndex = 0;
          }),
        ),
        // Kategorije (Vse, Majice, Hlače, Jakne, Obleke)
        SizedBox(
          height: 38,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final cat = _categories[index];
              final isSelected = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategory = cat;
                      _currentIndex = 0;
                    });
                  },
                  selectedColor: AppColors.primaryGreen,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : AppColors.textDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.primaryGreen
                          : AppColors.borderLight,
                    ),
                  ),
                  showCheckmark: false,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'Oblačila zate',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              Text(
                'Podrsaj levo ali desno',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Glavna kartica za swipanje
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: hasCards
                ? Dismissible(
                    key: ValueKey(visibleList[_currentIndex].id),
                    onDismissed: (direction) {
                      final item = visibleList[_currentIndex];
                      if (direction == DismissDirection.startToEnd) {
                        _swipeRight(item);
                      } else {
                        _swipeLeft();
                      }
                    },
                    child: _buildClothingCard(visibleList[_currentIndex]),
                  )
                : Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle_outline,
                            size: 54, color: AppColors.primaryGreen),
                        const SizedBox(height: 12),
                        const Text(
                          'Pregledal/a si vsa oblačila!',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => setState(() => _currentIndex = 0),
                          child: const Text('Prikaži ponovno'),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        // Spodnja gumba X in Srček (iz Figme)
        if (hasCards)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Column(
                  children: [
                    GestureDetector(
                      onTap: _swipeLeft,
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: const Icon(Icons.close,
                            color: AppColors.textMuted, size: 26),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('← Preskoči',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
                const SizedBox(width: 36),
                Column(
                  children: [
                    GestureDetector(
                      onTap: () => _swipeRight(visibleList[_currentIndex]),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryGreen,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.favorite,
                            color: Colors.white, size: 26),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('Všeč mi je →',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.primaryGreen)),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildClothingCard(ClothingItem item) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Slika oblačila + značka "Za izmenjavo"
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: item.placeholderColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(19)),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(item.icon,
                        size: 90, color: AppColors.primaryGreen.withAlpha(180)),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(230),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.swap_horiz,
                              size: 14, color: AppColors.primaryGreen),
                          SizedBox(width: 4),
                          Text(
                            'Za izmenjavo',
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Podatki o oblačilu
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.lightGreen,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.size,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          item.condition,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 14, color: AppColors.textMuted),
                        const SizedBox(width: 2),
                        Text(
                          '${item.location} · ${item.distance}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.white,
                      builder: (_) => Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title,
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text('Lastnik: ${item.ownerName}'),
                            Text(
                                'Velikost: ${item.size} | Stanje: ${item.condition}'),
                            const SizedBox(height: 12),
                            Text(item.description),
                          ],
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.info_outline,
                      color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- 2. ZASLON: RAZIŠČI (Mreža vseh kosov) ---
class ExploreScreen extends StatelessWidget {
  final List<ClothingItem> allItems;

  const ExploreScreen({super.key, required this.allItems});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Razišči vsa oblačila',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pregled vseh kosov v tvoji bližini',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.78,
              ),
              itemCount: allItems.length,
              itemBuilder: (context, index) {
                final item = allItems[index];
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: item.placeholderColor,
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(15)),
                          ),
                          child: Icon(item.icon,
                              size: 48, color: AppColors.primaryGreen),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 14)),
                            const SizedBox(height: 2),
                            Text('${item.size} · ${item.condition}',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// --- 3. ZASLON: DODAJ OBLEKO (natančno po Figmi) ---
class AddClothingScreen extends StatefulWidget {
  final String defaultLocation;
  final String ownerName;
  final ValueChanged<ClothingItem> onPublish;

  const AddClothingScreen({
    super.key,
    required this.defaultLocation,
    required this.ownerName,
    required this.onPublish,
  });

  @override
  State<AddClothingScreen> createState() => _AddClothingScreenState();
}

class _AddClothingScreenState extends State<AddClothingScreen> {
  final _titleController = TextEditingController();
  late final _locationController =
      TextEditingController(text: widget.defaultLocation);
  final _descController = TextEditingController();

  String _selectedSize = 'M';
  String _selectedCondition = 'Zelo dobro';
  String _selectedCategory = 'Majice';
  int _photoCount = 0;

  final List<String> _sizes = ['XS', 'S', 'M', 'L', 'XL'];
  final List<String> _conditions = [
    'Kot novo',
    'Zelo dobro',
    'Dobro',
    'Zadovoljivo'
  ];
  final List<String> _categories = [
    'Majice',
    'Hlače',
    'Jakne',
    'Obleke',
    'Dodatki'
  ];

  void _submit() {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vnesi ime oblačila.')),
      );
      return;
    }

    final newItem = ClothingItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      category: _selectedCategory,
      size: _selectedSize,
      condition: _selectedCondition,
      location: _locationController.text.trim(),
      description: _descController.text.trim().isEmpty
          ? 'Brez dodatnega opisa.'
          : _descController.text.trim(),
      ownerName: widget.ownerName,
      placeholderColor: const Color(0xFFD5DDD6),
      icon: Icons.checkroom,
      isMine: true,
    );

    widget.onPublish(newItem);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dodaj obleko',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text('Fotografije',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          // 3 polja za nalaganje slik (simulacija v prototipu)
          Row(
            children: List.generate(3, (index) {
              final hasPhoto = index < _photoCount;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      if (_photoCount < 3) _photoCount++;
                    });
                  },
                  child: Container(
                    height: 90,
                    margin: EdgeInsets.only(right: index < 2 ? 10 : 0),
                    decoration: BoxDecoration(
                      color: hasPhoto ? AppColors.lightGreen : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: hasPhoto
                            ? AppColors.primaryGreen
                            : AppColors.borderLight,
                      ),
                    ),
                    child: Center(
                      child: hasPhoto
                          ? const Icon(Icons.checkroom,
                              color: AppColors.primaryGreen, size: 32)
                          : (index == _photoCount
                              ? const Icon(Icons.add,
                                  color: AppColors.textMuted, size: 28)
                              : const SizedBox.shrink()),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          const Text('Ime oblačila',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 6),
          _buildTextField(_titleController, 'npr. Pleten pulover'),
          const SizedBox(height: 14),
          const Text('Kategorija',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: _categories.map((cat) {
              final selected = _selectedCategory == cat;
              return ChoiceChip(
                label: Text(cat),
                selected: selected,
                onSelected: (_) => setState(() => _selectedCategory = cat),
                selectedColor: AppColors.primaryGreen,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.textDark,
                  fontSize: 12,
                ),
                showCheckmark: false,
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          const Text('Velikost',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _sizes.map((size) {
              final selected = _selectedSize == size;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedSize = size),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primaryGreen : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? AppColors.primaryGreen
                            : AppColors.borderLight,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        size,
                        style: TextStyle(
                          color: selected ? Colors.white : AppColors.textDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          const Text('Stanje',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _conditions.map((cond) {
              final selected = _selectedCondition == cond;
              return GestureDetector(
                onTap: () => setState(() => _selectedCondition = cond),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primaryGreen : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected
                          ? AppColors.primaryGreen
                          : AppColors.borderLight,
                    ),
                  ),
                  child: Text(
                    cond,
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.textDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          const Text('Lokacija',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 6),
          _buildTextField(_locationController, 'Ljubljana',
              prefixIcon: Icons.location_on_outlined),
          const SizedBox(height: 14),
          const Text('Opis',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 6),
          _buildTextField(
              _descController, 'Material, znamka, kako je bil nošen ...',
              maxLines: 3),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Objavi oblačilo',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint,
      {int maxLines = 1, IconData? prefixIcon}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          border: InputBorder.none,
          prefixIcon: prefixIcon != null
              ? Icon(prefixIcon, size: 18, color: AppColors.textMuted)
              : null,
        ),
      ),
    );
  }
}

// --- 4. ZASLON: SPOROČILA (Pogovori po matchu) ---
class MessagesScreen extends StatefulWidget {
  final List<ChatThread> chats;

  const MessagesScreen({super.key, required this.chats});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  ChatThread? _activeChat;
  final _msgController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    if (_activeChat != null) {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => setState(() => _activeChat = null),
                ),
                const CircleAvatar(
                  backgroundColor: AppColors.lightGreen,
                  child: Icon(Icons.person, color: AppColors.primaryGreen),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_activeChat!.userName,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(_activeChat!.itemTitle,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.primaryGreen)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _activeChat!.messages.length,
              itemBuilder: (context, index) {
                final msg = _activeChat!.messages[index];
                return Align(
                  alignment:
                      msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: msg.isMe ? AppColors.primaryGreen : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: msg.isMe
                          ? null
                          : Border.all(color: AppColors.borderLight),
                    ),
                    child: Text(
                      msg.text,
                      style: TextStyle(
                        color: msg.isMe ? Colors.white : AppColors.textDark,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgController,
                    decoration: const InputDecoration(
                      hintText: 'Napiši sporočilo za prevzem ...',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: AppColors.primaryGreen),
                  onPressed: () {
                    if (_msgController.text.trim().isEmpty) return;
                    setState(() {
                      _activeChat!.messages.add(ChatMessage(
                        text: _msgController.text.trim(),
                        isMe: true,
                        time: 'Zdaj',
                      ));
                      _msgController.clear();
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sporočila',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: widget.chats.length,
              itemBuilder: (context, index) {
                final chat = widget.chats[index];
                return Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.borderLight),
                  ),
                  child: ListTile(
                    onTap: () => setState(() => _activeChat = chat),
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.lightGreen,
                      child: Icon(Icons.person, color: AppColors.primaryGreen),
                    ),
                    title: Text(chat.userName,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(chat.messages.last.text,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// --- 5. ZASLON: PROFIL (Maja Novak + Moje objave) ---
class ProfileScreen extends StatelessWidget {
  final String name;
  final String handle;
  final String location;
  final List<ClothingItem> myItems;
  final Function(String newName, String newLocation) onUpdateProfile;
  final Function(String id) onDeleteItem;

  const ProfileScreen({
    super.key,
    required this.name,
    required this.handle,
    required this.location,
    required this.myItems,
    required this.onUpdateProfile,
    required this.onDeleteItem,
  });

  void _showEditProfileDialog(BuildContext context) {
    final nameCtrl = TextEditingController(text: name);
    final locCtrl = TextEditingController(text: location);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Uredi profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Ime in priimek'),
            ),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(labelText: 'Mesto'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Prekliči')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              onUpdateProfile(nameCtrl.text.trim(), locCtrl.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('Shrani'),
          ),
        ],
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
          // Zgornji del profila (avatar + Maja Novak + Uredi profil)
          Row(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: const Icon(Icons.person,
                    size: 40, color: AppColors.primaryGreen),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold),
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
                          horizontal: 18, vertical: 4),
                      minimumSize: const Size(0, 32),
                    ),
                    child: const Text('Uredi profil',
                        style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 16, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Text(location,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.alternate_email,
                  size: 16, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Text(handle,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textMuted)),
            ],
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
                style:
                    const TextStyle(fontSize: 13, color: AppColors.textMuted),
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
                            child: const Text('Ne')),
                        TextButton(
                          onPressed: () {
                            onDeleteItem(item.id);
                            Navigator.pop(ctx);
                          },
                          child: const Text('Izbriši',
                              style: TextStyle(color: Colors.red)),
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
                        child: Icon(item.icon,
                            color: AppColors.primaryGreen, size: 32),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w500),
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
              onPressed: () async {
                await AuthService().logout();
              },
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