import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/run_history_item.dart';

class RunHistoryResponse {
  final String userId;
  final int totalRuns;
  final List<RunHistoryItem> runs;

  const RunHistoryResponse({
    required this.userId,
    required this.totalRuns,
    this.runs = const [],
  });

  factory RunHistoryResponse.fromJson(Map<String, dynamic> json) {
    final list = json['runs'] as List? ?? [];
    return RunHistoryResponse(
      userId: json['user_id']?.toString() ?? '',
      totalRuns: json['total_runs'] as int? ?? list.length,
      runs: list
          .map((r) => RunHistoryItem.fromJson(r as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'total_runs': totalRuns,
        'runs': runs.map((r) => r.toJson()).toList(),
      };

  RunHistoryResponse copyWith({
    String? userId,
    int? totalRuns,
    List<RunHistoryItem>? runs,
  }) {
    return RunHistoryResponse(
      userId: userId ?? this.userId,
      totalRuns: totalRuns ?? this.totalRuns,
      runs: runs ?? this.runs,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RunHistoryResponse &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          totalRuns == other.totalRuns &&
          listEquals(runs, other.runs);

  @override
  int get hashCode =>
      userId.hashCode ^ totalRuns.hashCode ^ Object.hashAll(runs);
}
