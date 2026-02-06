import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/user_model.dart';
import 'package:intl/intl.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  final _taskController = TextEditingController();
  bool _isLoading = false;
  final Color _primaryColor = const Color(0xFF6C63FF);
  final Color _secondaryColor = const Color(0xFF36D1DC);
  final Color _backgroundColor = const Color(0xFFF8F9FF);
  final Color _cardColor = Colors.white;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTodos();
    });
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  Future<void> _loadTodos() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final userModel = Provider.of<UserModel>(context, listen: false);

      final result = await apiService.getTodos();

      if (result['success'] == true) {
        final data = result['data'];
        if (data is List) {
          final todos = data.map<TodoItem>((item) {
            try {
              if (item is TodoItem) {
                return item;
              } else if (item is Map<String, dynamic>) {
                return TodoItem.fromJson(item);
              } else {
                return TodoItem(
                  id: '',
                  userId: '',
                  task: 'Қате',
                  completed: false,
                  createdAt: DateTime.now(),

                );
              }
            } catch (e) {
              return TodoItem(
                id: '',
                userId: '',
                task: 'Қате: $e',
                completed: false,
                createdAt: DateTime.now(),
              );
            }
          }).toList();
          userModel.setTodos(todos);
        } else {
          userModel.setTodos([]);
        }
      } else {
        userModel.setTodos([]);
        _showSnackBar(
          content: Text(result['error']?.toString() ?? 'Тапсырмаларды алу қатесі'),
          backgroundColor: Colors.red.shade600,
        );
      }
    } catch (e) {
      print('Тапсырмалар жүктеу қатесі: $e');
      final userModel = Provider.of<UserModel>(context, listen: false);
      userModel.setTodos([]);
      _showSnackBar(
        content: const Text('Жүктеу қатесі'),
        backgroundColor: Colors.red.shade600,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSnackBar({required Widget content, required Color backgroundColor}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: content,
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Future<void> _addTodo() async {
    final task = _taskController.text.trim();
    if (task.isEmpty) {
      _showSnackBar(
        content: const Text('Тапсырманы енгізіңіз'),
        backgroundColor: Colors.orange,
      );
      return;
    }

    setState(() => _isLoading = true);
    
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final userModel = Provider.of<UserModel>(context, listen: false);

      final result = await apiService.addTodo(task);

      if (result['success'] == true) {
        final todoData = result['data']?['todo'];
        if (todoData != null) {
          try {
            final newTodo = TodoItem.fromJson(todoData);
            userModel.addTodo(newTodo);
            _taskController.clear();
            
            _showSnackBar(
              content: const Text('Тапсырма қосылды'),
              backgroundColor: Colors.green,
            );
          } catch (e) {
            print('Todo түрлендіру қатесі: $e');
            _showSnackBar(
              content: const Text('Тапсырма қосылды, бірақ көрсету қатесі'),
              backgroundColor: Colors.orange,
            );
          }
        }
      } else {
        _showSnackBar(
          content: Text(result['error']?.toString() ?? 'Қосу қатесі'),
          backgroundColor: Colors.red.shade600,
        );
      }
    } catch (e) {
      print('Тапсырма қосу қатесі: $e');
      _showSnackBar(
        content: const Text('Қосу қатесі'),
        backgroundColor: Colors.red.shade600,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _toggleTodo(TodoItem todo) async {
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final userModel = Provider.of<UserModel>(context, listen: false);

      final result = await apiService.updateTodo(
        todo.id,
        todo.task,
        !todo.completed,
      );

      if (result['success'] == true) {
        final todoData = result['data']?['todo'];
        if (todoData != null) {
          userModel.updateTodo(todo.id, TodoItem.fromJson(todoData));
        }
      } else {
        _showSnackBar(
          content: Text(result['error']?.toString() ?? 'Жаңарту қатесі'),
          backgroundColor: Colors.red.shade600,
        );
      }
    } catch (e) {
      print('Тапсырма жаңарту қатесі: $e');
      _showSnackBar(
        content: const Text('Жаңарту қатесі'),
        backgroundColor: Colors.red.shade600,
      );
    }
  }

  Future<void> _editTodo(TodoItem todo) async {
    final taskController = TextEditingController(text: todo.task);
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Тапсырманы өңдеу',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: taskController,
                decoration: InputDecoration(
                  labelText: 'Тапсырма',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        'Болдырмау',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Сақтау',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true) {
      final newTask = taskController.text.trim();
      if (newTask.isNotEmpty) {
        try {
          final apiService = Provider.of<ApiService>(context, listen: false);
          final userModel = Provider.of<UserModel>(context, listen: false);

          final result = await apiService.updateTodo(
            todo.id,
            newTask,
            todo.completed,
          );

          if (result['success'] == true) {
            final todoData = result['data']?['todo'];
            if (todoData != null) {
              userModel.updateTodo(todo.id, TodoItem.fromJson(todoData));
              _showSnackBar(
                content: const Text('Тапсырма жаңартылды'),
                backgroundColor: Colors.green,
              );
            }
          } else {
            _showSnackBar(
              content: Text(result['error']?.toString() ?? 'Жаңарту қатесі'),
              backgroundColor: Colors.red.shade600,
            );
          }
        } catch (e) {
          print('Тапсырма өңдеу қатесі: $e');
          _showSnackBar(
            content: const Text('Жаңарту қатесі'),
            backgroundColor: Colors.red.shade600,
          );
        }
      }
    }
  }

  Future<void> _deleteTodo(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.red.shade600,
                  size: 30,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Тапсырманы жою',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Бұл әрекетті кері қайтара алмайсыз',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        'Болдырмау',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Жою',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true) {
      try {
        final apiService = Provider.of<ApiService>(context, listen: false);
        final userModel = Provider.of<UserModel>(context, listen: false);

        final result = await apiService.deleteTodo(id);

        if (result['success'] == true) {
          userModel.deleteTodo(id);
          _showSnackBar(
            content: const Text('Тапсырма жойылды'),
            backgroundColor: Colors.green,
          );
        } else {
          _showSnackBar(
            content: Text(result['error']?.toString() ?? 'Жою қатесі'),
            backgroundColor: Colors.red.shade600,
          );
        }
      } catch (e) {
        print('Тапсырма жою қатесі: $e');
        _showSnackBar(
          content: const Text('Жою қатесі'),
          backgroundColor: Colors.red.shade600,
        );
      }
    }
  }

  Widget _buildTodoItem(TodoItem todo, int index) {

    final displayDate = todo.createdAt;
    
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      color: _cardColor,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 4,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                  ),
                  gradient: LinearGradient(
                    colors: todo.completed
                        ? [Colors.green, Colors.green.shade400]
                        : [_primaryColor, _secondaryColor],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _toggleTodo(todo),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: todo.completed
                            ? Colors.green.withOpacity(0.1)
                            : Colors.grey.shade100,
                        border: Border.all(
                          color: todo.completed
                              ? Colors.green
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: todo.completed
                              ? Icon(
                                  Icons.check,
                                  size: 14,
                                  color: Colors.green,
                                  key: ValueKey(todo.completed),
                                )
                              : const SizedBox(key: ValueKey('empty')),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          todo.task.isNotEmpty ? todo.task : 'Тапсырмасыз',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800,
                            decoration: todo.completed
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('dd MMM yyyy, HH:mm').format(displayDate),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _editTodo(todo);
                      } else if (value == 'delete') {
                        _deleteTodo(todo.id);
                      }
                    },
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: Colors.grey.shade500,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_rounded,
                              color: _primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            const Text('Өңдеу'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_rounded,
                              color: Colors.red.shade600,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Жою',
                              style: TextStyle(color: Colors.red.shade600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userModel = Provider.of<UserModel>(context);
    final todos = userModel.todos;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Column(
        children: [
          Container(
            height: 140,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_primaryColor, _secondaryColor],
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Тапсырмалар',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Менің тапсырмаларым',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withOpacity(0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _loadTodos,
                          icon: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.refresh_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _taskController,
                    decoration: InputDecoration(
                      hintText: 'Жаңа тапсырма...',
                      hintStyle: TextStyle(color: Colors.grey.shade500),
                      prefixIcon: Icon(
                        Icons.add_task_rounded,
                        color: _primaryColor,
                      ),
                      suffixIcon: _taskController.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.clear_rounded,
                                color: Colors.grey.shade500,
                              ),
                              onPressed: () => _taskController.clear(),
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                    ),
                    style: TextStyle(
                      color: Colors.grey.shade800,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                    onSubmitted: (_) => _addTodo(),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _addTodo,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.add_rounded, size: 24),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 60,
                          height: 60,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation(_primaryColor),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Жүктелуде...',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  )
                : todos.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.checklist_rounded,
                              size: 80,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Тапсырмалар жоқ',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Жаңа тапсырма қосу үшін жоғарыдағы өріске жазыңыз',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: todos.length,
                        itemBuilder: (context, index) {
                          return _buildTodoItem(todos[index], index);
                        },
                      ),
          ),
        ],
      ),
    );
  }
}