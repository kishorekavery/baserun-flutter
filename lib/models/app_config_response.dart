class AppConfigResponse {
  final String appName;
  final String tagline;
  final String version;
  final String activeSeason;
  final String welcomeQuote;

  const AppConfigResponse({
    this.appName = 'Run to Claim',
    this.tagline = 'YOUR RUN. YOUR TERRITORY. A BIGGER WORLD.',
    this.version = '1.0.0',
    this.activeSeason = 'Season 1: Coastal Turf Wars',
    this.welcomeQuote = 'Run. Explore. Claim. Belong.',
  });

  factory AppConfigResponse.fromJson(Map<String, dynamic> json) {
    return AppConfigResponse(
      appName: json['app_name'] as String? ?? 'Run to Claim',
      tagline: json['tagline'] as String? ?? 'YOUR RUN. YOUR TERRITORY. A BIGGER WORLD.',
      version: json['version'] as String? ?? '1.0.0',
      activeSeason: json['active_season'] as String? ?? 'Season 1: Coastal Turf Wars',
      welcomeQuote: json['welcome_quote'] as String? ?? 'Run. Explore. Claim. Belong.',
    );
  }

  Map<String, dynamic> toJson() => {
        'app_name': appName,
        'tagline': tagline,
        'version': version,
        'active_season': activeSeason,
        'welcome_quote': welcomeQuote,
      };

  AppConfigResponse copyWith({
    String? appName,
    String? tagline,
    String? version,
    String? activeSeason,
    String? welcomeQuote,
  }) {
    return AppConfigResponse(
      appName: appName ?? this.appName,
      tagline: tagline ?? this.tagline,
      version: version ?? this.version,
      activeSeason: activeSeason ?? this.activeSeason,
      welcomeQuote: welcomeQuote ?? this.welcomeQuote,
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
          welcomeQuote == other.welcomeQuote;

  @override
  int get hashCode =>
      appName.hashCode ^
      tagline.hashCode ^
      version.hashCode ^
      activeSeason.hashCode ^
      welcomeQuote.hashCode;
}
