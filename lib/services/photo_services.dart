import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase.dart';

class PhotoService {
  final _client = SupabaseClientProvider.client;

  /// Загрузка фото в Storage
  Future<String> uploadPhoto(File file, int placeId) async {
    final fileName = 'place_${placeId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _client.storage.from('photos').upload(fileName, file);
    return _client.storage.from('photos').getPublicUrl(fileName);
  }

  /// Сохранение ссылки на фото в базе
  Future<void> savePhoto(int placeId, String url, String caption) async {
    await _client.from('photos').insert({
      'place_id': placeId,
      'url': url,
      'caption': caption,
    });
  }

  /// Получение фото для места
  Future<List<Map<String, dynamic>>> getPhotos(int placeId) async {
    final response = await _client
        .from('photos')
        .select('id, url, caption')
        .eq('place_id', placeId);
    return (response as List).cast<Map<String, dynamic>>();
  }

  /// Удаление фото
  Future<void> deletePhoto(int photoId, String fileName) async {
    await _client.storage.from('photos').remove([fileName]);
    await _client.from('photos').delete().eq('id', photoId);
  }

  final supabase = SupabaseClientProvider.instance;

  Future<void> updatePhotoCaption(int photoId, String newCaption) async {
    try {
      await supabase
          .from('photos')
          .update({'caption': newCaption})
          .eq('id', photoId);
    } catch (e) {
      throw Exception('Failed to update photo: $e');
    }
  }
}
