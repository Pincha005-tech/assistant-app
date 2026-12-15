import 'package:agostinho_app/data/local/content_repository.dart';
import 'package:agostinho_app/data/local/models.dart';
import 'package:agostinho_app/data/local/records.dart';

class MemoryContentRepository implements ContentRepository {
  final List<TaskItem> tasks = [];
  final List<CalendarEvent> events = [];
  final List<MemoryNote> memories = [];
  UserPreferences preferences = UserPreferences.defaults;

  @override
  Future<List<TaskItem>> listTasks() async => [...tasks];

  @override
  Future<TaskItem> addTask({
    required String title,
    DateTime? dueAt,
    String description = '',
    bool hasTime = false,
    int? durationMinutes,
    int? reminderMinutes,
  }) async {
    final task = TaskItem(
      id: newId(),
      title: title.trim(),
      description: description.trim(),
      dueAt: dueAt,
      hasTime: dueAt != null && hasTime,
      durationMinutes: durationMinutes,
      reminderMinutes: reminderMinutes,
      done: false,
      updatedAt: DateTime.now(),
    );
    tasks.add(task);
    return task;
  }

  @override
  Future<void> updateTask(TaskItem task) async {
    final index = tasks.indexWhere((item) => item.id == task.id);
    tasks[index] = task;
  }

  @override
  Future<void> deleteTask(String id) async {
    tasks.removeWhere((task) => task.id == id);
  }

  @override
  Future<List<CalendarEvent>> listEvents() async => [...events];

  @override
  Future<CalendarEvent> addEvent({
    required String title,
    required String detail,
    required DateTime startsAt,
    required DateTime endsAt,
  }) async {
    final event = CalendarEvent(
      id: newId(),
      title: title.trim(),
      detail: detail.trim(),
      startsAt: startsAt,
      endsAt: endsAt,
    );
    events.add(event);
    return event;
  }

  @override
  Future<void> updateEvent(CalendarEvent event) async {
    final index = events.indexWhere((item) => item.id == event.id);
    events[index] = event;
  }

  @override
  Future<void> deleteEvent(String id) async {
    events.removeWhere((event) => event.id == id);
  }

  @override
  Future<List<MemoryNote>> listMemories() async => [...memories];

  @override
  Future<MemoryNote> addMemory({
    required String title,
    required String body,
    required String category,
  }) async {
    final note = MemoryNote(
      id: newId(),
      title: title.trim(),
      body: body.trim(),
      category: category.trim(),
      updatedAt: DateTime.now(),
    );
    memories.add(note);
    return note;
  }

  @override
  Future<void> deleteMemory(String id) async {
    memories.removeWhere((note) => note.id == id);
  }

  @override
  Future<UserPreferences> loadPreferences() async => preferences;

  @override
  Future<void> savePreferences(UserPreferences next) async {
    preferences = next;
  }

  @override
  Future<void> deletePersonalContent() async {
    tasks.clear();
    events.clear();
    memories.clear();
  }
}
