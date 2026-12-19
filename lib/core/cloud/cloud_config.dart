/// Compile-time Supabase configuration, following the Miyori pattern:
/// release builds pass `--dart-define` values; empty means the cloud is
/// disabled and the app stays fully offline.
const brainvolveSupabaseUrl = String.fromEnvironment('BRAINVOLVE_SUPABASE_URL');
const brainvolveSupabaseKey = String.fromEnvironment(
  'BRAINVOLVE_SUPABASE_PUBLISHABLE_KEY',
);

/// Sign-in methods offered, as a comma list of `email`, `google`, `apple`.
/// Empty means every configured method (local and test stacks).
const brainvolveSignInMethods = String.fromEnvironment(
  'BRAINVOLVE_SIGN_IN_METHODS',
);

bool brainvolveCloudConfigured() =>
    brainvolveSupabaseUrl.isNotEmpty && brainvolveSupabaseKey.isNotEmpty;

bool brainvolveSignInOffered(String method) =>
    brainvolveSignInMethods.isEmpty ||
    brainvolveSignInMethods
        .split(',')
        .map((part) => part.trim())
        .contains(method);
