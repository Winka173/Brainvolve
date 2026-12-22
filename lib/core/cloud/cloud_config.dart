/// Compile-time Supabase configuration, following the Miyori pattern:
/// release builds pass `--dart-define` values; empty means there is no cloud
/// feature in the build.
const brainvolveSupabaseUrl = String.fromEnvironment('BRAINVOLVE_SUPABASE_URL');
const brainvolveSupabaseKey = String.fromEnvironment(
  'BRAINVOLVE_SUPABASE_PUBLISHABLE_KEY',
);

/// A constant on purpose: every entry point tests it with a plain `if`, so the
/// compiler removes the account screen and the client from builds without the
/// two defines. App Review does not allow features that are compiled in but
/// unreachable.
const brainvolveCloudConfigured =
    brainvolveSupabaseUrl != '' && brainvolveSupabaseKey != '';
