/// One switch for the whole app.
///
/// Demo mode is on by default because the original backend and GPS hardware
/// are gone. To use real data, see configs/config.example.json and the README.
const bool demoMode = bool.fromEnvironment('DEMO_MODE', defaultValue: true);

const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

const String demoNotice =
    'Demo mode: simulated data, original hardware is no longer connected.';
