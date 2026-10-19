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

enum RunStatus {
  inProgress,
  paused,
  completed,
  cancelled;

  String toJson() {
    switch (this) {
      case RunStatus.inProgress:
        return 'in_progress';
      case RunStatus.paused:
        return 'paused';
      case RunStatus.completed:
        return 'completed';
      case RunStatus.cancelled:
        return 'cancelled';
    }
  }

  static RunStatus fromJson(String value) {
    switch (value.toLowerCase()) {
      case 'in_progress':
      case 'running':
        return RunStatus.inProgress;
      case 'paused':
        return RunStatus.paused;
      case 'completed':
      case 'finished':
        return RunStatus.completed;
      case 'cancelled':
        return RunStatus.cancelled;
      default:
        return RunStatus.inProgress;
    }
  }
}

enum TerritoryStatus {
  active,
  contested,
  lost;

  String toJson() => name;

  static TerritoryStatus fromJson(String value) {
    return TerritoryStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => TerritoryStatus.active,
    );
  }
}
