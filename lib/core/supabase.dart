import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseClientProvider {
  static Future<void> init() async {
    await Supabase.initialize(
      url: 'https://mordkzjrarfirbugmzcy.supabase.co',
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1vcmRrempyYXJmaXJidWdtemN5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjU4NzAwNjIsImV4cCI6MjA4MTQ0NjA2Mn0.YRuvDcH4x4c_9zm1qZRL6ghQ0ypc2Zh6DV9wzt53tc0',
    );
  }

  static SupabaseClient get client =>
      Supabase.instance.client;

  static SupabaseClient get instance => Supabase.instance.client;
}
