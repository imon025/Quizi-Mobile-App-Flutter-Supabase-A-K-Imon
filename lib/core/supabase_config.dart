import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String url = 'https://swuetkurczornhcuxxvt.supabase.co';
  static const String anonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InN3dWV0a3VyY3pvcm5oY3V4eHZ0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjgwMjMyODgsImV4cCI6MjA4MzU5OTI4OH0.id10Zg4LNWVzGpT3c-mJUOk9PLXTb4VyzbXDJtytn2g';

  static Future<void> init() async {
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
