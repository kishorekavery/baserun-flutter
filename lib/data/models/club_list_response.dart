import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/club_item.dart';

class ClubListResponse {
  final int total;
  final List<ClubItem> clubs;

  const ClubListResponse({
    required this.total,
    this.clubs = const [],
  });

  factory ClubListResponse.fromJson(Map<String, dynamic> json) {
    final list = json['clubs'] as List? ?? [];
    return ClubListResponse(
      total: json['total'] as int? ?? list.length,
      clubs: list
          .map((c) => ClubItem.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'total': total,
        'clubs': clubs.map((c) => c.toJson()).toList(),
      };

  ClubListResponse copyWith({
    int? total,
    List<ClubItem>? clubs,
  }) {
    return ClubListResponse(
      total: total ?? this.total,
      clubs: clubs ?? this.clubs,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClubListResponse &&
          runtimeType == other.runtimeType &&
          total == other.total &&
          listEquals(clubs, other.clubs);

  @override
  int get hashCode => total.hashCode ^ Object.hashAll(clubs);
}
