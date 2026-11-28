class AppConfigResponse {
  final String appName;
  final String tagline;
  final String version;
  final String activeSeason;
  final String welcomeQuote;
  final String? minVersion;
  final bool maintenanceMode;

  const AppConfigResponse({
    this.appName = 'BASER',
    this.tagline = 'YOUR RUN. YOUR TERRITORY. A BIGGER WORLD.',
    this.version = '1.0.0',
    this.activeSeason = 'Season 1: Coastal Turf Wars',
    this.welcomeQuote = 'Run. Explore. Claim. Belong.',
    this.minVersion,
    this.maintenanceMode = false,
  });

  factory AppConfigResponse.fromJson(Map<String, dynamic> json) {
    return AppConfigResponse(
      appName: json['app_name'] as String? ?? 'BASER',
      tagline: json['tagline'] as String? ??
          'YOUR RUN. YOUR TERRITORY. A BIGGER WORLD.',
      version: json['version'] as String? ?? '1.0.0',
      // `current_season` is canonical; `active_season` is the legacy alias.
      activeSeason: json['current_season'] as String? ??
          json['active_season'] as String? ??
          'Season 1: Coastal Turf Wars',
      welcomeQuote:
          json['welcome_quote'] as String? ?? 'Run. Explore. Claim. Belong.',
      minVersion: json['min_version'] as String?,
      maintenanceMode: json['maintenance_mode'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'app_name': appName,
        'tagline': tagline,
        'version': version,
        'active_season': activeSeason,
        'welcome_quote': welcomeQuote,
        if (minVersion != null) 'min_version': minVersion,
        'maintenance_mode': maintenanceMode,
      };

  AppConfigResponse copyWith({
    String? appName,
    String? tagline,
    String? version,
    String? activeSeason,
    String? welcomeQuote,
    String? minVersion,
    bool? maintenanceMode,
  }) {
    return AppConfigResponse(
      appName: appName ?? this.appName,
      tagline: tagline ?? this.tagline,
      version: version ?? this.version,
      activeSeason: activeSeason ?? this.activeSeason,
      welcomeQuote: welcomeQuote ?? this.welcomeQuote,
      minVersion: minVersion ?? this.minVersion,
      maintenanceMode: maintenanceMode ?? this.maintenanceMode,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppConfigResponse &&
          runtimeType == other.runtimeType &&
          appName == other.appName &&
          tagline == other.tagline &&
          version == other.version &&
          activeSeason == other.activeSeason &&
          welcomeQuote == other.welcomeQuote &&
          minVersion == other.minVersion &&
          maintenanceMode == other.maintenanceMode;

  @override
  int get hashCode =>
      appName.hashCode ^
      tagline.hashCode ^
      version.hashCode ^
      activeSeason.hashCode ^
      welcomeQuote.hashCode ^
      minVersion.hashCode ^
      maintenanceMode.hashCode;
}
