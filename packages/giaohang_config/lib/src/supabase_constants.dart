class SupabaseConstants {
  static const String supabaseUrl = String.fromEnvironment(
    'GIAOHANG_TEST_SUPABASE_URL',
    defaultValue: 'https://erlpzwfbpjogvaulcxni.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'GIAOHANG_TEST_SUPABASE_ANON_KEY',
    defaultValue: _defaultSupabaseAnonKey,
  );
  static const String _defaultSupabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVybHB6d2ZicGpvZ3ZhdWxjeG5pIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkzNDY5MzcsImV4cCI6MjA5NDkyMjkzN30.D4i2smi6ONr34Q8G7nFNoNwi9DbHiVKPJD-wgGRepTY';
}
