/// Supported application runtime flavors.
enum AppFlavor {
  dev,
  staging,
  prod;

  /// Parses a string into an [AppFlavor], defaulting to [AppFlavor.dev] when
  /// unrecognized or empty.
  static AppFlavor fromString(String value) {
    return switch (value.trim().toLowerCase()) {
      'prod' || 'production' => AppFlavor.prod,
      'staging' || 'stage' => AppFlavor.staging,
      _ => AppFlavor.dev,
    };
  }

  /// Human-readable display name used in app shells and diagnostics.
  String get displayName => switch (this) {
        AppFlavor.dev => 'CareSync Dev',
        AppFlavor.staging => 'CareSync Staging',
        AppFlavor.prod => 'CareSync',
      };

  bool get isDev => this == AppFlavor.dev;
  bool get isStaging => this == AppFlavor.staging;
  bool get isProd => this == AppFlavor.prod;
}
