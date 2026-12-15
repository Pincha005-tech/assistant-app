/// Sources de notifications que Nova sait collecter.
/// Chaque source correspond à une ou plusieurs applications Android.
enum NotificationSource {
  whatsapp('whatsapp', ['com.whatsapp', 'com.whatsapp.w4b']),
  gmail('gmail', ['com.google.android.gm']),
  sms('sms', [
    'com.google.android.apps.messaging',
    'com.android.mms',
    'com.samsung.android.messaging',
  ]);

  const NotificationSource(this.id, this.packages);

  final String id;
  final List<String> packages;

  static NotificationSource? fromId(String id) {
    for (final source in values) {
      if (source.id == id) {
        return source;
      }
    }
    return null;
  }

  static NotificationSource? fromPackage(String package) {
    for (final source in values) {
      if (source.packages.contains(package)) {
        return source;
      }
    }
    return null;
  }
}

class UserPreferences {
  const UserPreferences({
    required this.profileName,
    required this.autoSummaryRequested,
    required this.collectNotifications,
    required this.enabledSources,
  });

  static const fallbackName = 'Agostinho';

  static const defaults = UserPreferences(
    profileName: fallbackName,
    autoSummaryRequested: false,
    collectNotifications: false,
    enabledSources: {
      NotificationSource.whatsapp,
      NotificationSource.gmail,
      NotificationSource.sms,
    },
  );

  final String profileName;
  final bool autoSummaryRequested;

  /// Interrupteur général. Désactivé par défaut : rien n'est collecté tant
  /// que l'utilisateur ne l'a pas allumé ET autorisé l'accès dans Android.
  final bool collectNotifications;
  final Set<NotificationSource> enabledSources;

  UserPreferences copyWith({
    String? profileName,
    bool? autoSummaryRequested,
    bool? collectNotifications,
    Set<NotificationSource>? enabledSources,
  }) {
    return UserPreferences(
      profileName: profileName ?? this.profileName,
      autoSummaryRequested: autoSummaryRequested ?? this.autoSummaryRequested,
      collectNotifications: collectNotifications ?? this.collectNotifications,
      enabledSources: enabledSources ?? this.enabledSources,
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
    this.description = '',
    this.hasTime = false,
    this.durationMinutes,
    this.reminderMinutes,
  });

  final String id;
  final String title;
  final String description;

  /// Échéance en heure locale. Si [hasTime] est faux, seule la date compte
  /// (l'heure stockée est minuit).
  final DateTime? dueAt;
  final bool hasTime;
  final int? durationMinutes;

  /// Rappel demandé avant l'échéance, en minutes. Nul = aucun rappel.
  final int? reminderMinutes;
  final bool done;
  final DateTime updatedAt;

  /// Moment où le rappel doit sonner, ou nul s'il n'y a pas de rappel.
  DateTime? get reminderAt {
    final due = dueAt;
    final before = reminderMinutes;
    if (due == null || before == null || !hasTime) {
      return null;
    }
    return due.subtract(Duration(minutes: before));
  }

  TaskItem copyWith({
    String? title,
    String? description,
    DateTime? dueAt,
    bool clearDueAt = false,
    bool? hasTime,
    int? durationMinutes,
    bool clearDuration = false,
    int? reminderMinutes,
    bool clearReminder = false,
    bool? done,
  }) {
    return TaskItem(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      hasTime: clearDueAt ? false : (hasTime ?? this.hasTime),
      durationMinutes: clearDuration
          ? null
          : (durationMinutes ?? this.durationMinutes),
      reminderMinutes: clearReminder
          ? null
          : (reminderMinutes ?? this.reminderMinutes),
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
