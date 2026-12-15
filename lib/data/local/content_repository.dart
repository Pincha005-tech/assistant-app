import 'records.dart';

abstract class ContentRepository {
  Future<List<TaskItem>> listTasks();

  Future<TaskItem> addTask({
    required String title,
    DateTime? dueAt,
    String description = '',
    bool hasTime = false,
    int? durationMinutes,
    int? reminderMinutes,
  });

  Future<void> updateTask(TaskItem task);

  Future<void> deleteTask(String id);

  Future<List<CalendarEvent>> listEvents();

  Future<CalendarEvent> addEvent({
    required String title,
    required String detail,
    required DateTime startsAt,
    required DateTime endsAt,
  });

  Future<void> updateEvent(CalendarEvent event);

  Future<void> deleteEvent(String id);

  Future<List<MemoryNote>> listMemories();

  Future<MemoryNote> addMemory({
    required String title,
    required String body,
    required String category,
  });

  Future<void> deleteMemory(String id);

  Future<UserPreferences> loadPreferences();

  Future<void> savePreferences(UserPreferences preferences);

  Future<void> deletePersonalContent();
}
