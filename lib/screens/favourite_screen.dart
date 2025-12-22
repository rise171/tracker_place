import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/place.dart';
import '../services/place_services.dart';
import '../screens/place/place_details_screen.dart';
import '../bottom_nav_bar_widget.dart';
import '../services/photo_services.dart';

class FavouriteScreen extends StatefulWidget {
  const FavouriteScreen({super.key});

  @override
  State<FavouriteScreen> createState() => _FavouriteScreenState();
}

class _FavouriteScreenState extends State<FavouriteScreen> {
  List<Place> _favorites = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _sortType = 'none';
  String? _selectedCategory;

  final List<String> _categories = [
    'Все',
    'Кафе/Ресторан',
    'Музей',
    'Парк',
    'Магазин',
    'Театр',
    'Кинотеатр',
    'Спорт',
    'Достопримечательность',
    'Другое'
  ];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() => _isLoading = true);
    try {
      _favorites = await context.read<PlaceService>().getFavoritePlaces();
      _applyFilters();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка загрузки избранного: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    List<Place> filtered = _favorites.where((place) {
      final matchesSearch =
      place.title.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory = _selectedCategory == null ||
          _selectedCategory == 'Все' ||
          place.category == _selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();

    switch (_sortType) {
      case 'az':
        filtered.sort((a, b) => a.title.compareTo(b.title));
        break;
      case 'za':
        filtered.sort((a, b) => b.title.compareTo(a.title));
        break;
      case 'category':
        filtered.sort((a, b) => a.category.compareTo(b.category));
        break;
    }

    setState(() => _favorites = filtered);
  }

  Future<String?> _getFirstPhotoUrl(int placeId) async {
    try {
      final photos = await context.read<PhotoService>().getPhotos(placeId);
      if (photos.isNotEmpty) return photos.first['url'] as String;
    } catch (_) {}
    return null;
  }

  void _removeFromFavorites(Place place) async {
    try {
      await context.read<PlaceService>().toggleFavorite(place.id, false);
      setState(() => _favorites.removeWhere((p) => p.id == place.id));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  void _onSearchChanged(String query) {
    _searchQuery = query;
    _applyFilters();
  }

  void _onSortSelected(String value) {
    _sortType = value;
    _applyFilters();
  }

  void _onCategorySelected(String? value) {
    _selectedCategory = value;
    _applyFilters();
  }

  void _onNavBarTap(int index) {
    switch (index) {
      case 0:
        Navigator.pushReplacementNamed(context, '/home');
        break;
      case 1:
        break;
      case 2:
        Navigator.pushReplacementNamed(context, '/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _favorites;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Избранное'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort, color: Colors.white),
            onSelected: _onSortSelected,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'none', child: Text('Без сортировки')),
              PopupMenuItem(value: 'az', child: Text('Название A-Z')),
              PopupMenuItem(value: 'za', child: Text('Название Z-A')),
              PopupMenuItem(value: 'category', child: Text('По категориям')),
            ],
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/fon1.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
          children: [
            Padding(
              padding: EdgeInsets.only(
                top: kToolbarHeight + MediaQuery.of(context).padding.top,
                left: 8,
                right: 8,
                bottom: 8,
              ),
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Поиск по названию...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20)),
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(
                            color: Color(0xFF5F6B45), width: 2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(
                            color: Color(0xFF5F6B45), width: 2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onChanged: _onSearchChanged,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedCategory ?? 'Все',
                    items: _categories
                        .map((cat) => DropdownMenuItem(
                      value: cat,
                      child: Text(cat),
                    ))
                        .toList(),
                    onChanged: _onCategorySelected,
                    decoration: InputDecoration(
                      labelText: 'Фильтр по категории',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      enabledBorder: const OutlineInputBorder(
                        borderSide:
                        BorderSide(color: Color(0xFF5F6B45), width: 2),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderSide:
                        BorderSide(color: Color(0xFF5F6B45), width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadFavorites,
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final place = list[index];
                    return Dismissible(
                      key: ValueKey(place.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding:
                        const EdgeInsets.symmetric(horizontal: 20),
                        child: const Icon(Icons.heart_broken,
                            color: Colors.red),
                      ),
                      onDismissed: (_) => _removeFromFavorites(place),
                      child: FutureBuilder<String?>(
                        future: _getFirstPhotoUrl(place.id),
                        builder: (context, snapshot) {
                          final imageUrl = snapshot.data;
                          return Card(
                            margin: const EdgeInsets.symmetric(
                                vertical: 4, horizontal: 8),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                              children: [
                                if (imageUrl != null)
                                  ClipRRect(
                                    borderRadius:
                                    const BorderRadius.vertical(
                                        top: Radius.circular(8)),
                                    child: CachedNetworkImage(
                                      imageUrl: imageUrl,
                                      height: 150,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                else
                                  Container(
                                    height: 150,
                                    decoration: BoxDecoration(
                                      color: Colors.grey[200],
                                      borderRadius:
                                      const BorderRadius.vertical(
                                          top: Radius.circular(8)),
                                    ),
                                    child: const Center(
                                      child: Icon(Icons.photo,
                                          size: 50, color: Colors.grey),
                                    ),
                                  ),
                                ListTile(
                                  title: Text(place.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  subtitle: Text(place.category),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          PlaceDetailsScreen(place: place),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBarWidget(
        currentIndex: 1,
        onTap: _onNavBarTap,
      ),
    );
  }
}
