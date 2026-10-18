class CheckUsernameResponse {
  final String username;
  final bool available;
  final String message;

  const CheckUsernameResponse({
    required this.username,
    required this.available,
    required this.message,
  });

  factory CheckUsernameResponse.fromJson(Map<String, dynamic> json) {
    return CheckUsernameResponse(
      username: json['username'] as String? ?? '',
      available: json['available'] as bool? ?? false,
      message: json['message'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'username': username,
        'available': available,
        'message': message,
      };
}

class LoginResponse {
  final String accessToken;
  final String? token;
  final String tokenType;
  final String message;
  final int expiresIn;

  const LoginResponse({
    required this.accessToken,
    this.token,
    required this.tokenType,
    required this.message,
    required this.expiresIn,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      accessToken: (json['access_token'] ?? json['token'] ?? '') as String,
      token: json['token'] as String?,
      tokenType: json['token_type'] as String? ?? 'bearer',
      message: json['message'] as String? ?? '',
      expiresIn: json['expires_in'] as int? ?? 0,
    );
  }
}

class RegisterResponse {
  final String message;
  final String? token;
  final String? accessToken;
  final String? userId;

  const RegisterResponse({
    required this.message,
    this.token,
    this.accessToken,
    this.userId,
  });

  factory RegisterResponse.fromJson(Map<String, dynamic> json) {
    return RegisterResponse(
      message: json['message'] as String? ?? '',
      token: json['token'] as String?,
      accessToken: json['access_token'] as String?,
      userId: json['user_id']?.toString(),
    );
  }
}

class IdentityResponse {
  final String userId;
  final String username;
  final String territoryColor;
  final String avatarUrl;
  final String message;

  const IdentityResponse({
    required this.userId,
    required this.username,
    required this.territoryColor,
    required this.avatarUrl,
    required this.message,
  });

  factory IdentityResponse.fromJson(Map<String, dynamic> json) {
    return IdentityResponse(
      userId: json['user_id']?.toString() ?? '',
      username: json['username'] as String? ?? '',
      territoryColor: json['territory_color'] as String? ?? '#00E5FF',
      avatarUrl: json['avatar_url'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

class ColorPaletteItemModel {
  final String name;
  final String hex;

  const ColorPaletteItemModel({
    required this.name,
    required this.hex,
  });

  factory ColorPaletteItemModel.fromJson(Map<String, dynamic> json) {
    return ColorPaletteItemModel(
      name: json['name'] as String? ?? '',
      hex: json['hex'] as String? ?? '#00E5FF',
    );
  }
}

class UserProfileModel {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String? lastName;
  final String avatarUrl;
  final String city;
  final String territoryColor;
  final int totalTerritories;
  final double totalKm;
  final int totalRuns;
  final int? clubId;
  final String? clubName;

  const UserProfileModel({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    this.lastName,
    required this.avatarUrl,
    required this.city,
    required this.territoryColor,
    required this.totalTerritories,
    required this.totalKm,
    required this.totalRuns,
    this.clubId,
    this.clubName,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String?,
      avatarUrl: json['avatar_url'] as String? ?? '',
      city: json['city'] as String? ?? '',
      territoryColor: json['territory_color'] as String? ?? '#00E5FF',
      totalTerritories: json['total_territories'] as int? ?? 0,
      totalKm: (json['total_km'] as num?)?.toDouble() ?? 0.0,
      totalRuns: json['total_runs'] as int? ?? 0,
      clubId: json['club_id'] as int?,
      clubName: json['club_name'] as String?,
    );
  }
}
