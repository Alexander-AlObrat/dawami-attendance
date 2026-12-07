/// Compile-time application mode configuration.
///
/// Defaults to `true` (`DEMO_MODE=true`) so the public GitHub repository and
/// automated Releases always run as a safe, offline portfolio Demo with
/// synthetic sample data and isolated demo backups.
///
/// For private local builds, pass `--dart-define=DEMO_MODE=false` (or use a
/// gitignored `env.local.json` file).
class AppConfig {
  static const bool isDemoMode = bool.fromEnvironment(
    'DEMO_MODE',
    defaultValue: true,
  );
}
