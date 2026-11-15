import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/base_item.dart';

class BaseListResponse {
  final int total;
  final List<BaseItem> bases;

  const BaseListResponse({
    required this.total,
    this.bases = const [],
  });

  factory BaseListResponse.fromJson(Map<String, dynamic> json) {
    final list = json['bases'] as List? ?? [];
    return BaseListResponse(
      total: json['total'] as int? ?? list.length,
      bases: list
          .map((b) => BaseItem.fromJson(b as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'total': total,
        'bases': bases.map((b) => b.toJson()).toList(),
      };

  BaseListResponse copyWith({
    int? total,
    List<BaseItem>? bases,
  }) {
    return BaseListResponse(
      total: total ?? this.total,
      bases: bases ?? this.bases,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BaseListResponse &&
          runtimeType == other.runtimeType &&
          total == other.total &&
          listEquals(bases, other.bases);

  @override
  int get hashCode => total.hashCode ^ Object.hashAll(bases);
}
