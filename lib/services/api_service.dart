import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class ApiService extends ChangeNotifier {
  static const String baseUrl = 'http://localhost:3000/api';
  
  late SharedPreferences _prefs;
  String? _token;
  
  String? get token => _token;
  
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _token = _prefs.getString('token');
    notifyListeners();
  }
  
  void _saveToken(String token) {
    _token = token;
    _prefs.setString('token', token);
    notifyListeners();
  }
  
  void clearToken() {
    _token = null;
    _prefs.remove('token');
    notifyListeners();
  }
  
  Map<String, String> get _headers {
    if (_token != null) {
      return {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      };
    }
    return {
      'Content-Type': 'application/json',
    };
  }
  
  String _extractId(dynamic idValue) {
    if (idValue == null) return '';
    
    if (idValue is String) {
      return idValue;
    } else if (idValue is Map<String, dynamic>) {
      return idValue['\$oid']?.toString() ?? 
             idValue['_id']?.toString() ?? 
             idValue['id']?.toString() ?? 
             '';
    } else {
      return idValue.toString();
    }
  }
  
  Map<String, dynamic> _handleResponse(http.Response response) {
    print('API жауабы: ${response.statusCode}');
    
    try {
      final data = json.decode(response.body);
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'error': data['error'] ?? data['message'] ?? 'Қате орын алды',
          'errors': data['errors']
        };
      }
    } catch (e) {
      print('JSON өңдеу қатесі: $e');
      return {'success': false, 'error': 'Жауапты өңдеу қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> register(
    String name, String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: _headers,
        body: json.encode({
          'name': name,
          'email': email,
          'password': password,
        }),
      ).timeout(Duration(seconds: 10));
      
      final result = _handleResponse(response);
      
      if (result['success']) {
        _saveToken(result['data']['token']);
      }
      
      return result;
    } catch (e) {
      print('Тіркелу қатесі: $e');
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: _headers,
        body: json.encode({
          'email': email,
          'password': password,
        }),
      ).timeout(Duration(seconds: 10));
      
      final result = _handleResponse(response);
      
      if (result['success']) {
        _saveToken(result['data']['token']);
      }
      
      return result;
    } catch (e) {
      print('Кіру қатесі: $e');
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }

  Future<Map<String, dynamic>> getUser() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/user'),
        headers: _headers,
      ).timeout(Duration(seconds: 10));
      
      return _handleResponse(response);
    } catch (e) {
      print('Пайдаланушы алу қатесі: $e');
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> getReminders({String? date}) async {
    try {
      String url = '$baseUrl/reminders';
      if (date != null) {
        url += '?date=$date';
      }
      
      print('Еске салулар URL: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: _headers,
      ).timeout(Duration(seconds: 10));
      
      final result = _handleResponse(response);
      
      if (result['success']) {
        final remindersData = result['data']['reminders'] as List? ?? [];
        print('Еске салулар деректері саны: ${remindersData.length}');

        final reminders = remindersData.map<Reminder>((item) {
          if (item is Map<String, dynamic>) {
            return Reminder(
              id: _extractId(item['_id']),
              userId: _extractId(item['userId']),
              title: item['title']?.toString() ?? '',
              description: item['description']?.toString() ?? '',
              date: DateTime.parse(item['date'].toString()),
              time: item['time']?.toString() ?? '',
              completed: item['completed'] ?? false,
              createdAt: item['createdAt'] != null
                  ? DateTime.parse(item['createdAt'].toString())
                  : DateTime.now(),
            );
          }
          return Reminder(
            id: '',
            userId: '',
            title: 'Қате дерек',
            description: '',
            date: DateTime.now(),
            time: '',
            completed: false,
            createdAt: DateTime.now(),
          );
        }).toList();
        
        return {'success': true, 'data': reminders};
      }
      
      return result;
    } catch (e) {
      print('Еске салулар алу қатесі: $e');
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> getTodos() async {
    try {
      print('Тапсырмаларды алу...');
      
      final response = await http.get(
        Uri.parse('$baseUrl/todos'),
        headers: _headers,
      ).timeout(Duration(seconds: 10));
      
      print('Тапсырмалар жауабы: ${response.statusCode}');
      
      final result = _handleResponse(response);
      
      if (result['success']) {
        final todosData = result['data']['todos'] as List? ?? [];
        print('Тапсырмалар саны: ${todosData.length}');
        
        final todos = todosData.map<TodoItem>((item) {
          if (item is Map<String, dynamic>) {
            return TodoItem(
              id: _extractId(item['_id']),
              userId: _extractId(item['userId']),
              task: item['task']?.toString() ?? '',
              completed: item['completed'] ?? false,
              createdAt: item['createdAt'] != null
                  ? DateTime.parse(item['createdAt'].toString())
                  : DateTime.now(),
            );
          }
          return TodoItem(
            id: '',
            userId: '',
            task: 'Қате дерек',
            completed: false,
            createdAt: DateTime.now(),
          );
        }).toList();
        
        return {'success': true, 'data': todos};
      }
      
      return result;
    } catch (e) {
      print('Тапсырмалар алу қатесі: $e');
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> getNotes() async {
    try {
      print('Заметкаларды алу...');
      
      final response = await http.get(
        Uri.parse('$baseUrl/notes'),
        headers: _headers,
      ).timeout(Duration(seconds: 10));
      
      print('Заметкалар жауабы: ${response.statusCode}');
      
      final result = _handleResponse(response);
      
      if (result['success']) {
        final notesData = result['data']['notes'] as List? ?? [];
        print('Заметкалар саны: ${notesData.length}');
        
        final notes = notesData.map<Note>((item) {
          if (item is Map<String, dynamic>) {
            return Note(
              id: _extractId(item['_id']),
              userId: _extractId(item['userId']),
              title: item['title']?.toString() ?? '',
              content: item['content']?.toString() ?? '',
              createdAt: DateTime.parse(item['createdAt'].toString()),
              updatedAt: DateTime.parse(item['updatedAt'].toString()),
            );
          }
          return Note(
            id: '',
            userId: '',
            title: 'Қате дерек',
            content: '',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
        }).toList();
        
        return {'success': true, 'data': notes};
      }
      
      return result;
    } catch (e) {
      print('Заметкалар алу қатесі: $e');
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }

  Future<Map<String, dynamic>> addReminder(
    String title, String description, String date, String time) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/reminders'),
        headers: _headers,
        body: json.encode({
          'title': title,
          'description': description,
          'date': date,
          'time': time,
        }),
      ).timeout(Duration(seconds: 10));
      
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> updateReminder(
    String id, String title, String description, String date, String time, bool completed) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/reminders/$id'),
        headers: _headers,
        body: json.encode({
          'title': title,
          'description': description,
          'date': date,
          'time': time,
          'completed': completed,
        }),
      ).timeout(Duration(seconds: 10));
      
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> deleteReminder(String id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/reminders/$id'),
        headers: _headers,
      ).timeout(Duration(seconds: 10));
      
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
Future<Map<String, dynamic>> addTodo(String task) async {
  try {
    print('Тапсырма қосу: $task');
    
    final response = await http.post(
      Uri.parse('$baseUrl/todos'),
      headers: _headers,
      body: json.encode({'task': task}),
    ).timeout(Duration(seconds: 10));

    print('Тапсырма қосу жауабы: ${response.statusCode}');
    print('Тапсырма қосу body: ${response.body}');
    
    final result = _handleResponse(response);
    
    if (result['success']) {
      print('Тапсырма сәтті қосылды: ${result['data']}');
    } else {
      print('Тапсырма қосу қатесі: ${result['error']}');
    }
    
    return result;
  } catch (e) {
    print('Тапсырма қосу желі қатесі: $e');
    return {'success': false, 'error': 'Желі қатесі: $e'};
  }
}

Future<Map<String, dynamic>> forgotPassword(String email) async {
  try {
    final response = await http.post(
      Uri.parse('$baseUrl/forgot-password'),
      headers: _headers,
      body: json.encode({'email': email}),
    ).timeout(Duration(seconds: 10));
    
    return _handleResponse(response);
  } catch (e) {
    return {'success': false, 'error': 'Желі қатесі: $e'};
  }
}

Future<Map<String, dynamic>> verifyResetCode(String email, String code) async {
  try {
    final response = await http.post(
      Uri.parse('$baseUrl/verify-reset-code'),
      headers: _headers,
      body: json.encode({
        'email': email,
        'code': code,
      }),
    ).timeout(Duration(seconds: 10));
    
    return _handleResponse(response);
  } catch (e) {
    return {'success': false, 'error': 'Желі қатесі: $e'};
  }
}

Future<Map<String, dynamic>> resetPassword(
  String verificationToken, String newPassword) async {
  try {
    final response = await http.post(
      Uri.parse('$baseUrl/reset-password'),
      headers: _headers,
      body: json.encode({
        'verificationToken': verificationToken,
        'newPassword': newPassword,
      }),
    ).timeout(Duration(seconds: 10));
    
    return _handleResponse(response);
  } catch (e) {
    return {'success': false, 'error': 'Желі қатесі: $e'};
  }
}

  Future<Map<String, dynamic>> updateTodo(String id, String task, bool completed) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/todos/$id'),
        headers: _headers,
        body: json.encode({
          'task': task,
          'completed': completed,
        }),
      ).timeout(Duration(seconds: 10));
      
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> deleteTodo(String id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/todos/$id'),
        headers: _headers,
      ).timeout(Duration(seconds: 10));
      
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> addNote(String title, String content) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/notes'),
        headers: _headers,
        body: json.encode({
          'title': title,
          'content': content,
        }),
      ).timeout(Duration(seconds: 10));
      
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> updateUser(String name, String? profileImage) async {
    try {
      print('Пайдаланушы жаңарту: $name');

      final response = await http.put(
        Uri.parse('$baseUrl/user'),
        headers: _headers,
        body: json.encode({
          'name': name,
        }),
      ).timeout(Duration(seconds: 10));
      
      print('Пайдаланушы жаңарту жауабы: ${response.statusCode}');
      
      final result = _handleResponse(response);
      
      if (result['success']) {
        print('Пайдаланушы сәтті жаңартылды');
      } else {
        print('Пайдаланушы жаңарту қатесі: ${result['error']}');
      }
      
      return result;
    } catch (e) {
      print('Пайдаланушы жаңарту қатесі: $e');
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }

  Future<Map<String, dynamic>> updateNote(String id, String title, String content) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/notes/$id'),
        headers: _headers,
        body: json.encode({
          'title': title,
          'content': content,
        }),
      ).timeout(Duration(seconds: 10));
      
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> deleteNote(String id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/notes/$id'),
        headers: _headers,
      ).timeout(Duration(seconds: 10));
      
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
  
  Future<Map<String, dynamic>> checkHealth() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/health'),
        headers: _headers,
      ).timeout(Duration(seconds: 5));
      
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Желі қатесі: $e'};
    }
  }
}