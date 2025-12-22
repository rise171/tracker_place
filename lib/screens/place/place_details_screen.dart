import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/place.dart';
import '../../services/place_services.dart';
import '../../services/photo_services.dart';
import '../place/edit_place_screen.dart';

class PlaceDetailsScreen extends StatefulWidget {
  final Place place;

  const PlaceDetailsScreen({super.key, required this.place});

  @override
  State<PlaceDetailsScreen> createState() => _PlaceDetailsScreenState();
}

class _PlaceDetailsScreenState extends State<PlaceDetailsScreen> {
  late Place _place;
  List<Map<String, dynamic>> _photos = [];
  bool _isLoading = false;
  bool _loadingPhotos = true;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _place = widget.place;
    _loadPhotos();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeMap();
    });
  }

  void _initializeMap() {
    _mapController.move(
      LatLng(
        (_place.latitude ?? 0).toDouble(),
        (_place.longitude ?? 0).toDouble(),
      ),
      15.0,
    );
  }

  Future<void> _loadPhotos() async {
    setState(() => _loadingPhotos = true);
    try {
      final result =
      await context.read<PhotoService>().getPhotos(widget.place.id);
      setState(() => _photos = result);
    } catch (_) {}
    setState(() => _loadingPhotos = false);
  }

  Future<void> _toggleFavorite() async {
    setState(() => _isLoading = true);
    try {
      await context
          .read<PlaceService>()
          .toggleFavorite(_place.id, !_place.isFavorite);
      setState(() {
        _place = _place.copyWith(isFavorite: !_place.isFavorite);
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera);

    if (picked == null) return;
    final file = File(picked.path);

    setState(() => _isLoading = true);

    try {
      final photoService = context.read<PhotoService>();
      final url = await photoService.uploadPhoto(file, widget.place.id);

      await photoService.savePhoto(
        widget.place.id,
        url,
        'Мое фото',
      );

      await _loadPhotos();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка загрузки фото: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deletePhoto(Map<String, dynamic> photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Удалить фото?'),
        content: const Text('Вы уверены, что хотите удалить это фото?'),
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
      final fileName = photo['url'].split('/').last;
      await context.read<PhotoService>().deletePhoto(photo['id'], fileName);
      await _loadPhotos();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка удаления фото: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deletePlace() async {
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
      await context.read<PlaceService>().deletePlace(_place.id);
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка удаления: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _editPlace() async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditPlaceScreen(place: _place),
      ),
    );

    if (updated == true) {
      final refreshed = await context.read<PlaceService>().getPlaces();
      setState(() {
        _place = refreshed.firstWhere((p) => p.id == _place.id);
      });
      await _loadPhotos();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _place.title,
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Color(0xFF626E43),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt),
            onPressed: _pickPhoto,
            tooltip: 'Добавить фото',
          ),
          IconButton(
            icon: Icon(
              _place.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _place.isFavorite ? Colors.red : Colors.white,
            ),
            onPressed: _toggleFavorite,
            tooltip: 'В избранное',
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _editPlace,
            tooltip: 'Редактировать',
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deletePlace,
            tooltip: 'Удалить место',
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF9FA677), // Светло-болотный фон
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Галерея фото
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      _loadingPhotos
                          ? const Center(
                          child: CircularProgressIndicator())
                          : _photos.isNotEmpty
                          ? SizedBox(
                        height: 220,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _photos.length,
                          itemBuilder: (context, index) {
                            final photo = _photos[index];
                            return Container(
                              margin:
                              const EdgeInsets.only(right: 12),
                              width: 180,
                              child: Card(
                                elevation: 2,
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius:
                                      BorderRadius.circular(8),
                                      child: CachedNetworkImage(
                                        imageUrl: photo['url'],
                                        width: 180,
                                        height: 150,
                                        fit: BoxFit.cover,
                                        placeholder:
                                            (context, url) =>
                                            Container(
                                              color: Colors.grey[200],
                                              height: 150,
                                              child: const Center(
                                                child:
                                                CircularProgressIndicator(),
                                              ),
                                            ),
                                        errorWidget:
                                            (context, url, error) =>
                                            Container(
                                              color: Colors.grey[200],
                                              height: 150,
                                              child: const Icon(
                                                Icons.error,
                                                color: Colors.grey,
                                                size: 40,
                                              ),
                                            ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 4,
                                      top: 4,
                                      child: InkWell(
                                        onTap: () =>
                                            _deletePhoto(photo),
                                        child: Container(
                                          padding:
                                          const EdgeInsets.all(
                                              6),
                                          decoration:
                                          const BoxDecoration(
                                            shape:
                                            BoxShape.circle,
                                            color: Colors.black54,
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            size: 20,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (photo['caption'] !=
                                        null &&
                                        photo['caption']
                                            .isNotEmpty)
                                      Positioned(
                                        bottom: 0,
                                        left: 0,
                                        right: 0,
                                        child: Container(
                                          decoration:
                                          const BoxDecoration(
                                            color:
                                            Colors.black54,
                                            borderRadius:
                                            BorderRadius.only(
                                              bottomLeft:
                                              Radius.circular(
                                                  8),
                                              bottomRight:
                                              Radius.circular(
                                                  8),
                                            ),
                                          ),
                                          padding:
                                          const EdgeInsets
                                              .symmetric(
                                              horizontal: 8,
                                              vertical: 4),
                                          child: Text(
                                            photo['caption'],
                                            style:
                                            const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                            maxLines: 2,
                                            overflow:
                                            TextOverflow
                                                .ellipsis,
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
                        height: 150,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius:
                          BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: Column(
                            mainAxisAlignment:
                            MainAxisAlignment.center,
                            children: [
                              Icon(Icons.photo,
                                  size: 50, color: Colors.grey),
                              SizedBox(height: 8),
                              Text('Нет фотографий'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _pickPhoto,
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Добавить фото с камеры'),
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

              // Информация о месте
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _place.title,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF626E43),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Chip(
                        label: Text(_place.category),
                        backgroundColor: Color(0xFFC8C79A),
                        labelStyle: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Описание:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _place.description,
                        style: const TextStyle(fontSize: 15),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Адрес:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on,
                              size: 18, color: Colors.grey),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _place.address,
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Координаты:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _place.latitude != null && _place.longitude != null
                            ? 'Широта: ${_place.latitude!.toStringAsFixed(6)}\nДолгота: ${_place.longitude!.toStringAsFixed(6)}'
                            : 'Координаты не заданы',
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Дата посещения:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              size: 18, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            _place.visitDate.toString().split(' ')[0],
                            style: const TextStyle(fontSize: 15),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Карта
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Карта:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: FlutterMap(
                            mapController: _mapController,
                            options: MapOptions(
                              initialCenter: LatLng(
                                (_place.latitude ?? 0).toDouble(),
                                (_place.longitude ?? 0).toDouble(),
                              ),
                              initialZoom: 15.0,
                              interactionOptions:
                              const InteractionOptions(
                                flags: InteractiveFlag.all,
                              ),
                            ),
                            children: [
                              TileLayer(
                                urlTemplate:
                                'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                                subdomains: const ['a', 'b', 'c'],
                                userAgentPackageName:
                                'com.example.project_visiting_place3s',
                              ),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    width: 40,
                                    height: 40,
                                    point: LatLng(
                                      (_place.latitude ?? 0).toDouble(),
                                      (_place.longitude ?? 0).toDouble(),
                                    ),
                                    child: const Icon(
                                      Icons.location_pin,
                                      color: Color(0xFF626E43),
                                      size: 40,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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