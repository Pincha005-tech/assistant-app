enum SourceLink { off, authorizationRequired, connected }

SourceLink sourceLinkFromStorage(String? value) {
  return switch (value) {
    'authorization_required' => SourceLink.authorizationRequired,
    'connected' => SourceLink.connected,
    _ => SourceLink.off,
  };
}

String sourceLinkToStorage(SourceLink link) {
  return switch (link) {
    SourceLink.off => 'off',
    SourceLink.authorizationRequired => 'authorization_required',
    SourceLink.connected => 'connected',
  };
}

/// Allumer une source ne la marque jamais connectée.
/// Seul un vrai connecteur pourra poser l'état [SourceLink.connected].
SourceLink sourceAfterToggle({
  required bool enabled,
  required SourceLink current,
}) {
  if (!enabled) {
    return SourceLink.off;
  }
  if (current == SourceLink.connected) {
    return current;
  }
  return SourceLink.authorizationRequired;
}

class UserPreferences {
  const UserPreferences({
    required this.profileName,
    required this.autoSummaryRequested,
    required this.whatsapp,
    required this.gmail,
  });

  static const fallbackName = 'Agostinho';

  static const defaults = UserPreferences(
    profileName: fallbackName,
    autoSummaryRequested: false,
    whatsapp: SourceLink.off,
    gmail: SourceLink.off,
  );

  final String profileName;
  final bool autoSummaryRequested;
  final SourceLink whatsapp;
  final SourceLink gmail;

  UserPreferences copyWith({
    String? profileName,
    bool? autoSummaryRequested,
    SourceLink? whatsapp,
    SourceLink? gmail,
  }) {
    return UserPreferences(
      profileName: profileName ?? this.profileName,
      autoSummaryRequested: autoSummaryRequested ?? this.autoSummaryRequested,
      whatsapp: whatsapp ?? this.whatsapp,
      gmail: gmail ?? this.gmail,
    );
  }
}

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.dueAt,
    required this.done,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final DateTime? dueAt;
  final bool done;
  final DateTime updatedAt;

  TaskItem copyWith({
    String? title,
    DateTime? dueAt,
    bool clearDueAt = false,
    bool? done,
  }) {
    return TaskItem(
      id: id,
      title: title ?? this.title,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      done: done ?? this.done,
      updatedAt: DateTime.now(),
    );
  }
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.detail,
    required this.startsAt,
    required this.endsAt,
  });

  final String id;
  final String title;
  final String detail;
  final DateTime startsAt;
  final DateTime endsAt;

  CalendarEvent copyWith({
    String? title,
    String? detail,
    DateTime? startsAt,
    DateTime? endsAt,
  }) {
    return CalendarEvent(
      id: id,
      title: title ?? this.title,
      detail: detail ?? this.detail,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
    );
  }
}

class MemoryNote {
  const MemoryNote({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final DateTime updatedAt;
}

const memoryCategories = ['Personnel', 'Études', 'Travail', 'Autre'];
