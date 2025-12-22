import '../core/supabase.dart';
import '../models/place.dart';

class PlaceService {
  final _client = SupabaseClientProvider.client;

  /// Получить все места
  Future<List<Place>> getPlaces() async {
    final response = await _client
        .from('places')
        .select()
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => Place.fromMap(e))
        .toList();
  }

  /// Получить избранные места
  Future<List<Place>> getFavoritePlaces() async {
    final response = await _client
        .from('places')
        .select()
        .eq('is_favorite', true);

    return (response as List)
        .map((e) => Place.fromMap(e))
        .toList();
  }

  /// Добавить место
  Future<int> addPlace(Place place) async {
    final response = await _client.from('places').insert({
      'name': place.title,
      'description': place.description,
      'address': place.address,
      'category': place.category,
      'latitude': place.latitude,
      'longitude': place.longitude,
      'is_favorite': place.isFavorite,
      'visit_date': place.visitDate.toIso8601String(),
    }).select('id, created_at');


    return response[0]['id'] as int;
  }

  /// Обновить место
  Future<void> updatePlace(Place place) async {
    await _client.from('places').update({
      'name': place.title,
      'description': place.description,
      'address': place.address,
      'category': place.category,
      'latitude': place.latitude,
      'longitude': place.longitude,
      'is_favorite': place.isFavorite,
      'visit_date': place.visitDate.toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', place.id);
  }

  /// Удалить место
  Future<void> deletePlace(int id) async {
    await _client.from('places').delete().eq('id', id);
  }

  /// Добавить / убрать из избранного
  Future<void> toggleFavorite(int id, bool value) async {
    await _client
        .from('places')
        .update({'is_favorite': value})
        .eq('id', id);
  }

  /// Поиск мест
  Future<List<Place>> searchPlaces(String query) async {
    final response = await _client
        .from('places')
        .select()
        .ilike('name', '%$query%')
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => Place.fromMap(e))
        .toList();
  }

  /// Получить места по категории
  Future<List<Place>> getPlacesByCategory(String category) async {
    final response = await _client
        .from('places')
        .select()
        .eq('category', category)
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => Place.fromMap(e))
        .toList();
  }

  Future<List<Place>> getPlacesPaged(int page, int limit) async {
    final start = page * limit;
    final end = start + limit - 1;

    final response = await _client
        .from('places')
        .select()
        .range(start, end)
        .order('created_at', ascending: false);

    return (response as List).map((e) => Place.fromMap(e)).toList();
  }

}