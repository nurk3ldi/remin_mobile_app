import 'package:flutter/foundation.dart';

class User {
  final String id;
  final String name;
  final String email;
  final String? profileImage;
  final DateTime createdAt;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.profileImage,
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {

    String id = '';
    if (json['id'] != null) {
      id = json['id'].toString();
    } else if (json['_id'] != null) {
      if (json['_id'] is String) {
        id = json['_id'];
      } else if (json['_id'] is Map<String, dynamic>) {
        id = json['_id']['\$oid']?.toString() ?? json['_id']['_id']?.toString() ?? '';
      }
    }

    return User(
      id: id,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      profileImage: json['profileImage']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'].toString())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'profileImage': profileImage,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class Reminder {
  final String id;
  final String userId;
  final String title;
  final String description;
  final DateTime date;
  final String time;
  final bool completed;
  final DateTime createdAt;

  Reminder({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.date,
    required this.time,
    required this.completed,
    required this.createdAt,
  });

  factory Reminder.fromJson(Map<String, dynamic> json) {
    String id = '';
    if (json['id'] != null) {
      id = json['id'].toString();
    } else if (json['_id'] != null) {
      if (json['_id'] is String) {
        id = json['_id'];
      } else if (json['_id'] is Map<String, dynamic>) {
        id = json['_id']['\$oid']?.toString() ?? json['_id']['_id']?.toString() ?? '';
      }
    }

    String userId = '';
    if (json['userId'] != null) {
      if (json['userId'] is String) {
        userId = json['userId'];
      } else if (json['userId'] is Map<String, dynamic>) {
        userId = json['userId']['\$oid']?.toString() ?? json['userId']['_id']?.toString() ?? '';
      }
    }

    return Reminder(
      id: id,
      userId: userId,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      date: DateTime.parse(json['date'].toString()),
      time: json['time']?.toString() ?? '',
      completed: json['completed'] ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'].toString())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'date': date.toIso8601String(),
      'time': time,
      'completed': completed,
    };
  }
}

class TodoItem {
  final String id;
  final String userId;
  final String task;
  final bool completed;
  final DateTime createdAt;

  TodoItem({
    required this.id,
    required this.userId,
    required this.task,
    required this.completed,
    required this.createdAt,
  });

factory TodoItem.fromJson(Map<String, dynamic> json) {
  String id = '';
  if (json['id'] != null) {
    id = json['id'].toString();
  } else if (json['_id'] != null) {
    if (json['_id'] is String) {
      id = json['_id'];
    } else if (json['_id'] is Map<String, dynamic>) {
      id = json['_id']['\$oid']?.toString() ?? json['_id']['_id']?.toString() ?? '';
    } else {
      id = json['_id'].toString();
    }
  }

  String userId = '';
  if (json['userId'] != null) {
    if (json['userId'] is String) {
      userId = json['userId'];
    } else if (json['userId'] is Map<String, dynamic>) {
      userId = json['userId']['\$oid']?.toString() ?? json['userId']['_id']?.toString() ?? '';
    } else {
      userId = json['userId'].toString();
    }
  }

  return TodoItem(
    id: id,
    userId: userId,
    task: json['task']?.toString() ?? '',
    completed: json['completed'] ?? false,
    createdAt: json['createdAt'] != null
        ? DateTime.parse(json['createdAt'].toString())
        : DateTime.now(),
  );
}

  Map<String, dynamic> toJson() {
    return {
      'task': task,
      'completed': completed,
    };
  }
}

class Note {
  final String id;
  final String userId;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;

  Note({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    String id = '';
    if (json['id'] != null) {
      id = json['id'].toString();
    } else if (json['_id'] != null) {
      if (json['_id'] is String) {
        id = json['_id'];
      } else if (json['_id'] is Map<String, dynamic>) {
        id = json['_id']['\$oid']?.toString() ?? json['_id']['_id']?.toString() ?? '';
      }
    }

    String userId = '';
    if (json['userId'] != null) {
      if (json['userId'] is String) {
        userId = json['userId'];
      } else if (json['userId'] is Map<String, dynamic>) {
        userId = json['userId']['\$oid']?.toString() ?? json['userId']['_id']?.toString() ?? '';
      }
    }

    return Note(
      id: id,
      userId: userId,
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      createdAt: DateTime.parse(json['createdAt'].toString()),
      updatedAt: DateTime.parse(json['updatedAt'].toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'content': content,
    };
  }
}

class UserModel extends ChangeNotifier {
  User? _user;
  String? _token;
  List<Reminder> _reminders = [];
  List<TodoItem> _todos = [];
  List<Note> _notes = [];

  User? get user => _user;
  String? get token => _token;
  List<Reminder> get reminders => List.from(_reminders);
  List<TodoItem> get todos => List.from(_todos);
  List<Note> get notes => List.from(_notes);
  
  bool get isLoggedIn => _token != null && _user != null;

  void setUser(User user, String token) {
    _user = user;
    _token = token;
    notifyListeners();
  }

  void updateUser(User user) {
    _user = user;
    notifyListeners();
  }

  void setToken(String token) {
    _token = token;
    notifyListeners();
  }

  void setReminders(List<Reminder> reminders) {
    _reminders = List.from(reminders);
    notifyListeners();
  }

  void addReminder(Reminder reminder) {
    _reminders.add(reminder);
    notifyListeners();
  }

  void updateReminder(String id, Reminder updatedReminder) {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index != -1) {
      _reminders[index] = updatedReminder;
      notifyListeners();
    }
  }

  void deleteReminder(String id) {
    _reminders.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  void setTodos(List<TodoItem> todos) {
    _todos = List.from(todos);
    notifyListeners();
  }

  void addTodo(TodoItem todo) {
    _todos.add(todo);
    notifyListeners();
  }

  void updateTodo(String id, TodoItem updatedTodo) {
    final index = _todos.indexWhere((t) => t.id == id);
    if (index != -1) {
      _todos[index] = updatedTodo;
      notifyListeners();
    }
  }

  void deleteTodo(String id) {
    _todos.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  void setNotes(List<Note> notes) {
    _notes = List.from(notes);
    notifyListeners();
  }

  void addNote(Note note) {
    _notes.add(note);
    notifyListeners();
  }

  void updateNote(String id, Note updatedNote) {
    final index = _notes.indexWhere((n) => n.id == id);
    if (index != -1) {
      _notes[index] = updatedNote;
      notifyListeners();
    }
  }

  void deleteNote(String id) {
    _notes.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  void clear() {
    _user = null;
    _token = null;
    _reminders.clear();
    _todos.clear();
    _notes.clear();
    notifyListeners();
  }
}