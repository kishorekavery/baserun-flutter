enum SocialProvider {
  google,
  apple;

  String toJson() => name;

  static SocialProvider fromJson(String value) {
    return SocialProvider.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => SocialProvider.google,
    );
  }
}
