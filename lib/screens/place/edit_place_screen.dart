import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:geocoding/geocoding.dart';
import '../../models/place.dart';
import '../../services/place_services.dart';
import '../../services/location_service.dart';
import '../../services/photo_services.dart';

class EditPlaceScreen extends StatefulWidget {
  final Place place;

  const EditPlaceScreen({super.key, required this.place});

  @override
  State<EditPlaceScreen> createState() => _EditPlaceScreenState();
}

class _EditPlaceScreenState extends State<EditPlaceScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _addressController;
  late TextEditingController _latitudeController;
  late TextEditingController _longitudeController;
  String? _selectedCategory;

  bool _isSaving = false;
  bool _photosLoading = true;
  List<Map<String, dynamic>> _photos = [];
  final picker = ImagePicker();

  final List<String> _categories = [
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
    final p = widget.place;
    _titleController = TextEditingController(text: p.title);
    _descriptionController = TextEditingController(text: p.description);
    _addressController = TextEditingController(text: p.address);
    _latitudeController = TextEditingController(text: p.latitude.toString());
    _longitudeController = TextEditingController(text: p.longitude.toString());
    _selectedCategory = p.category;

    _addressController.addListener(_updateCoordinatesFromAddress);
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    setState(() => _photosLoading = true);
    try {
      final items =
      await context.read<PhotoService>().getPhotos(widget.place.id);
      setState(() => _photos = items);
    } catch (_) {}
    setState(() => _photosLoading = false);
  }

  Future<void> _updateCoordinatesFromAddress() async {
    final address = _addressController.text.trim();
    if (address.isEmpty) return;

    try {
      final locations = await locationFromAddress(address);
      if (locations.isNotEmpty) {
        final loc = locations.first;
        setState(() {
          _latitudeController.text = loc.latitude.toStringAsFixed(6);
          _longitudeController.text = loc.longitude.toStringAsFixed(6);
        });
      }
    } catch (_) {}
  }

  Future<void> _useCurrentLocation() async {
    try {
      final pos = await context.read<LocationService>().getCurrentLocation();
      setState(() {
        _latitudeController.text = pos.latitude.toStringAsFixed(6);
        _longitudeController.text = pos.longitude.toStringAsFixed(6);
      });
      final pm = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (pm.isNotEmpty) {
        _addressController.text =
        '${pm[0].street}, ${pm[0].locality}, ${pm[0].country}';
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка геолокации: $e')),
      );
    }
  }

  Future<void> _addPhoto() async {
    final XFile? x = await picker.pickImage(source: ImageSource.gallery);
    if (x == null) return;

    final file = File(x.path);
    final photoService = context.read<PhotoService>();

    final url = await photoService.uploadPhoto(file, widget.place.id);
    await photoService.savePhoto(widget.place.id, url, 'Фото');

    await _loadPhotos();
  }

  Future<void> _deletePhoto(int photoId, String fileName) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Удалить фото?'),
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
    if (ok != true) return;

    await context.read<PhotoService>().deletePhoto(photoId, fileName);
    await _loadPhotos();
  }

  Future<void> _updateCaption(int photoId, String caption) async {
    await context.read<PhotoService>().updatePhotoCaption(photoId, caption);
    await _loadPhotos();
  }

  Future<void> _savePlace() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final updated = widget.place.copyWith(
        title: _titleController.text,
        description: _descriptionController.text,
        address: _addressController.text,
        category: _selectedCategory,
        latitude: double.tryParse(_latitudeController.text) ?? 0,
        longitude: double.tryParse(_longitudeController.text) ?? 0,
      );

      await context.read<PlaceService>().updatePlace(updated);
      Navigator.pop(context, true);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _addressController.removeListener(_updateCoordinatesFromAddress);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Редактирование'),
        backgroundColor: Color(0xFF626E43),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.photo_library),
            onPressed: _addPhoto,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF9FA677), // Светло-болотный фон
        ),
        child: _isSaving
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Галерея фотографий
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      _photosLoading
                          ? const Center(
                          child: CircularProgressIndicator())
                          : _photos.isNotEmpty
                          ? SizedBox(
                        height: 200,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _photos.length,
                          itemBuilder: (_, i) {
                            final ph = _photos[i];
                            final captionController =
                            TextEditingController(
                                text: ph['caption']);
                            return Container(
                              margin:
                              const EdgeInsets.only(right: 12),
                              width: 160,
                              child: Card(
                                elevation: 2,
                                child: Stack(
                                  children: [
                                    Column(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                          const BorderRadius
                                              .vertical(
                                              top: Radius
                                                  .circular(8)),
                                          child:
                                          CachedNetworkImage(
                                            imageUrl: ph['url'],
                                            width: 160,
                                            height: 120,
                                            fit: BoxFit.cover,
                                            placeholder:
                                                (context, url) =>
                                                Container(
                                                  color: Colors.grey[200],
                                                  height: 120,
                                                  child: const Center(
                                                      child:
                                                      CircularProgressIndicator()),
                                                ),
                                          ),
                                        ),
                                        Padding(
                                          padding:
                                          const EdgeInsets.all(8.0),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child:
                                                TextField(
                                                  controller:
                                                  captionController,
                                                  decoration:
                                                  const InputDecoration(
                                                    hintText:
                                                    'Подпись',
                                                    isDense: true,
                                                    border:
                                                    InputBorder
                                                        .none,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                icon:
                                                const Icon(
                                                  Icons.check,
                                                  color: Colors
                                                      .green,
                                                  size: 20,
                                                ),
                                                onPressed: () =>
                                                    _updateCaption(
                                                        ph['id'],
                                                        captionController
                                                            .text),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    Positioned(
                                      right: 4,
                                      top: 4,
                                      child: InkWell(
                                        onTap: () => _deletePhoto(
                                            ph['id'],
                                            ph['file_name']),
                                        child: Container(
                                          padding:
                                          const EdgeInsets.all(
                                              4),
                                          decoration:
                                          const BoxDecoration(
                                            shape:
                                            BoxShape.circle,
                                            color: Colors.black54,
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            size: 18,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      )
                          : Container(
                        height: 120,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius:
                          BorderRadius.circular(8),
                        ),
                        child: const Center(
                            child: Text('Нет фотографий')),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _addPhoto,
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Добавить фото'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Color(0xFF626E43),
                          side: const BorderSide(color: Color(0xFFC8C79A)),
                          minimumSize: const Size(double.infinity, 48),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Форма редактирования
              Form(
                key: _formKey,
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Название',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.place),
                          ),
                          validator: (v) =>
                          v!.isEmpty ? 'Введите название' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Описание',
                            border: OutlineInputBorder(),
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _addressController,
                          decoration: const InputDecoration(
                            labelText: 'Адрес',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.location_on),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Координаты
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _latitudeController,
                                decoration: const InputDecoration(
                                  labelText: 'Широта',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _longitudeController,
                                decoration: const InputDecoration(
                                  labelText: 'Долгота',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.my_location),
                              onPressed: _useCurrentLocation,
                            )
                          ],
                        ),

                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _selectedCategory,
                          items: _categories
                              .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c),
                          ))
                              .toList(),
                          decoration: const InputDecoration(
                            labelText: 'Категория',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.category),
                          ),
                          onChanged: (v) =>
                              setState(() => _selectedCategory = v),
                          validator: (v) =>
                          v == null ? 'Выберите категорию' : null,
                        ),

                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _savePlace,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF626E43),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 56),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Сохранить изменения',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}