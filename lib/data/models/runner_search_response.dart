import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/runner_summary.dart';

class RunnerSearchResponse {
  final String query;
  final List<RunnerSummary> results;

  const RunnerSearchResponse({
    required this.query,
    this.results = const [],
  });

  factory RunnerSearchResponse.fromJson(Map<String, dynamic> json) {
    return RunnerSearchResponse(
      query: json['query'] as String? ?? '',
      results: (json['results'] as List?)
              ?.map((e) => RunnerSummary.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'query': query,
        'results': results.map((e) => e.toJson()).toList(),
      };

  RunnerSearchResponse copyWith({
    String? query,
    List<RunnerSummary>? results,
  }) {
    return RunnerSearchResponse(
      query: query ?? this.query,
      results: results ?? this.results,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RunnerSearchResponse &&
          runtimeType == other.runtimeType &&
          query == other.query &&
          listEquals(results, other.results);

  @override
  int get hashCode => query.hashCode ^ Object.hashAll(results);
}
