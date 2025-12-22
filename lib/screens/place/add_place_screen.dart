import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geocoding/geocoding.dart';
import '../../models/place.dart';
import '../../services/place_services.dart';
import '../../services/photo_services.dart';
import '../../services/location_service.dart';
import '../../bottom_nav_bar_widget.dart';

class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _addressController = TextEditingController();
  final _descController = TextEditingController();
  String? _selectedCategory;
  double? _latitude;
  double? _longitude;
  bool _isLoading = false;

  final List<Map<String, dynamic>> _images = []; // {file?, url?, caption?}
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

  Future<void> _useCurrentLocation() async {
    setState(() => _isLoading = true);
    try {
      final pos = await LocationService().getCurrentLocation();
      setState(() {
        _latitude = pos.latitude;
        _longitude = pos.longitude;
      });

      final placemarks = await placemarkFromCoordinates(_latitude!, _longitude!);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        _addressController.text =
        '${p.street ?? ''}, ${p.locality ?? ''}, ${p.country ?? ''}';
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка геолокации: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _resolveCoordinatesByAddress() async {
    final addr = _addressController.text.trim();
    if (addr.isEmpty) return;
    try {
      final locations = await locationFromAddress(addr);
      if (locations.isNotEmpty) {
        _latitude = locations.first.latitude;
        _longitude = locations.first.longitude;
      }
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Не удалось определить координаты по адресу')),
      );
    }
  }

  Future<File?> _pickImage() async {
    final picker = ImagePicker();
    final XFile? img = await picker.pickImage(source: ImageSource.gallery);
    return img != null ? File(img.path) : null;
  }

  void _addImage() async {
    final file = await _pickImage();
    if (file != null) {
      setState(() {
        _images.add({'file': file, 'caption': ''});
      });
    }
  }

  void _savePlace() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    if (_latitude == null || _longitude == null) {
      await _resolveCoordinatesByAddress();
    }

    final place = Place(
      id: 0,
      title: _titleController.text,
      address: _addressController.text,
      description: _descController.text,
      category: _selectedCategory ?? 'Другое',
      latitude: _latitude ?? 0,
      longitude: _longitude ?? 0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      visitDate: DateTime.now(),
      isFavorite: false,
    );

    try {
      final placeId = await context.read<PlaceService>().addPlace(place);
      final photoService = context.read<PhotoService>();

      for (final img in _images) {
        String url = img['url'] ?? '';
        if (img['file'] != null) {
          url = await photoService.uploadPhoto(img['file'], placeId);
        }
        await photoService.savePhoto(placeId, url, img['caption'] ?? '');
      }

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка сохранения: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Добавить место'),
        backgroundColor: Color(0xFF626E43),
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF9FA677), // Светло-болотный фон
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                Card(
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
                          controller: _addressController,
                          decoration: const InputDecoration(
                            labelText: 'Адрес',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.location_on),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descController,
                          decoration: const InputDecoration(
                            labelText: 'Описание',
                            border: OutlineInputBorder(),
                            alignLabelWithHint: true,
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Категория',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.category),
                          ),
                          items: _categories
                              .map(
                                (c) => DropdownMenuItem(
                              value: c,
                              child: Text(c),
                            ),
                          )
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedCategory = val),
                          validator: (v) =>
                          v == null ? 'Выберите категорию' : null,
                        ),
                      ],
                    ),
                  ),
                ),

                // Координаты
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        const Icon(Icons.gps_fixed, color: Color(0xFF626E43)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _latitude != null && _longitude != null
                                ? 'Широта: ${_latitude!.toStringAsFixed(5)}\nДолгота: ${_longitude!.toStringAsFixed(5)}'
                                : 'Координаты не заданы',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _useCurrentLocation,
                          icon: const Icon(Icons.my_location),
                          label: const Text('Геолокация'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFFC8C79A),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Фото
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ..._images.map((img) {
                          final file = img['file'] as File?;
                          final url = img['url'] as String?;
                          final captionCtrl = TextEditingController(
                              text: img['caption']);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (file != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(
                                    file,
                                    height: 100,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              else if (url != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    url,
                                    height: 100,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: captionCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Подпись',
                                  border: OutlineInputBorder(),
                                  contentPadding:
                                  EdgeInsets.symmetric(horizontal: 12),
                                ),
                                onChanged: (v) => img['caption'] = v,
                              ),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _images.remove(img)),
                                child: const Text('Удалить фото',
                                    style: TextStyle(color: Colors.red)),
                              ),
                              const SizedBox(height: 12),
                            ],
                          );
                        }),
                        OutlinedButton.icon(
                          onPressed: _addImage,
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

                // Кнопка сохранения
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: ElevatedButton(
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
                      'Сохранить место',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}