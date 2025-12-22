import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/place.dart';
import '../services/place_services.dart';
import '../screens/place/place_details_screen.dart';
import '../screens/place/edit_place_screen.dart';
import '../bottom_nav_bar_widget.dart';
import '../services/photo_services.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Place> _places = [];
  List<Place> _filteredPlaces = [];
  bool _isLoading = true;
  String _searchQuery = '';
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
    _loadPlaces();
  }

  Future<void> _loadPlaces() async {
    setState(() => _isLoading = true);
    try {
      final places = await context.read<PlaceService>().getPlaces();
      setState(() {
        _places = places;
        _applyFilters();
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка загрузки мест: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    _filteredPlaces = _places.where((place) {
      final matchesSearch =
      place.title.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory = _selectedCategory == null ||
          _selectedCategory == 'Все' ||
          place.category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  Future<void> _deletePlace(int placeId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Удалить место?'),
        content: const Text('Вы уверены, что хотите удалить это место?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF626E43),
              foregroundColor: Colors.white,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await context.read<PlaceService>().deletePlace(placeId);
      _places.removeWhere((place) => place.id == placeId);
      _applyFilters();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Место удалено')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка удаления: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _editPlace(Place place) async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditPlaceScreen(place: place)),
    );
    if (updated == true) _loadPlaces();
  }

  Future<String?> _getFirstPhotoUrl(int placeId) async {
    try {
      final photos = await context.read<PhotoService>().getPhotos(placeId);
      if (photos.isNotEmpty) return photos.first['url'] as String;
    } catch (_) {}
    return null;
  }

  void _toggleFavorite(Place place) async {
    try {
      await context
          .read<PlaceService>()
          .toggleFavorite(place.id, !place.isFavorite);
      setState(() {
        final index = _places.indexWhere((p) => p.id == place.id);
        if (index != -1) {
          _places[index] =
              _places[index].copyWith(isFavorite: !_places[index].isFavorite);
        }
        _applyFilters();
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  void _onCategoryChanged(String? category) {
    setState(() {
      _selectedCategory = category;
      _applyFilters();
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _applyFilters();
    });
  }

  void _onNavBarTap(int index) {
    switch (index) {
      case 0:
        break;
      case 1:
        Navigator.pushReplacementNamed(context, '/favorites');
        break;
      case 2:
        Navigator.pushReplacementNamed(context, '/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Избранное',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Color(0xFF6C6D47),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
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
                    onChanged: _onCategoryChanged,
                    decoration: InputDecoration(
                      labelText: 'Фильтр по категории',
                      labelStyle: const TextStyle(
                          color: Color(0xFF5F6B45),
                          fontWeight: FontWeight.bold),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      enabledBorder: const OutlineInputBorder(
                        borderSide: BorderSide(
                            color: Color(0xFF5F6B45), width: 2),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderSide: BorderSide(
                            color: Color(0xFF5F6B45), width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadPlaces,
                child: ListView.builder(
                  itemCount: _filteredPlaces.length,
                  itemBuilder: (context, index) {
                    final place = _filteredPlaces[index];
                    return FutureBuilder<String?>(
                      future: _getFirstPhotoUrl(place.id),
                      builder: (context, snapshot) {
                        final imageUrl = snapshot.data;
                        return Dismissible(
                          key: ValueKey<int>(place.id),
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (direction) async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Удалить место?'),
                                content: const Text(
                                    'Вы уверены, что хотите удалить это место?'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Отмена'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Color(0xFF626E43),
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text('Удалить'),
                                  ),
                                ],
                              ),
                            );
                            return confirmed ?? false;
                          },
                          onDismissed: (direction) {
                            _deletePlace(place.id);
                          },
                          // Фон при свайпе - прозрачный
                          background: Container(
                            color: Colors.transparent,
                          ),
                          // Иконка при свайпе
                          secondaryBackground: Container(
                            color: Colors.transparent,
                            alignment: Alignment.centerRight,
                            padding:
                            const EdgeInsets.symmetric(horizontal: 20),
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.red.withOpacity(0.1),
                              ),
                              child: const Icon(
                                Icons.delete,
                                color: Colors.red,
                                size: 30,
                              ),
                            ),
                          ),
                          child: Card(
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
                                  title: Text(
                                    place.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(place.category),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          PlaceDetailsScreen(place: place),
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: Icon(
                                          place.isFavorite
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: place.isFavorite
                                              ? Colors.red
                                              : null,
                                        ),
                                        onPressed: () =>
                                            _toggleFavorite(place),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit,
                                            color: Colors.blue),
                                        onPressed: () =>
                                            _editPlace(place),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/add-place').then((_) => _loadPlaces());
        },
        child: const Icon(
          Icons.add_business,
          color: Colors.white,
        ),
        tooltip: 'Добавить место',
        backgroundColor: const Color(0xFF616C46),
      ),
      bottomNavigationBar: BottomNavBarWidget(
        currentIndex: 0,
        onTap: _onNavBarTap,
      ),
    );
  }
}