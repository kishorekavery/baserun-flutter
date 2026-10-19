import 'package:flutter/foundation.dart';

class DbHealthResponse {
  final Map<String, dynamic> sqlite;
  final Map<String, dynamic>? externalDb;
  final Map<String, dynamic>? config;

  const DbHealthResponse({
    required this.sqlite,
    this.externalDb,
    this.config,
  });

  factory DbHealthResponse.fromJson(Map<String, dynamic> json) {
    return DbHealthResponse(
      sqlite: (json['sqlite'] as Map<String, dynamic>?) ?? {},
      externalDb: json['external_db'] as Map<String, dynamic>?,
      config: json['config'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() => {
        'sqlite': sqlite,
        if (externalDb != null) 'external_db': externalDb,
        if (config != null) 'config': config,
      };

  DbHealthResponse copyWith({
    Map<String, dynamic>? sqlite,
    Map<String, dynamic>? externalDb,
    Map<String, dynamic>? config,
  }) {
    return DbHealthResponse(
      sqlite: sqlite ?? this.sqlite,
      externalDb: externalDb ?? this.externalDb,
      config: config ?? this.config,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DbHealthResponse &&
          runtimeType == other.runtimeType &&
          mapEquals(sqlite, other.sqlite) &&
          mapEquals(externalDb, other.externalDb) &&
          mapEquals(config, other.config);

  @override
  int get hashCode =>
      Object.hashAll([sqlite.entries, externalDb?.entries, config?.entries]);
}
