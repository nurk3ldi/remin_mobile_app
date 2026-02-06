import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../services/api_service.dart';
import '../models/user_model.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'dart:async';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _focusedDay;
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;
  bool _isLoading = false;
  bool _isDateFormatInitialized = false;
  final Color _primaryColor = const Color(0xFF6C63FF);
  final Color _secondaryColor = const Color(0xFF36D1DC);
  final Color _accentColor = const Color(0xFFFF6B8B);
  final Color _backgroundColor = const Color(0xFFF8F9FF);
  final Color _cardColor = Colors.white;
  
  Timer? _reminderCheckTimer;
  List<String> _shownRemindersToday = [];

  @override
  void initState() {
    super.initState();
    _focusedDay = DateTime.now();
    _selectedDay = DateTime.now();
    _loadReminders();
    _initializeDateFormatting();
    
    // 30 секунд сайын еске салуларды тексеру
    _reminderCheckTimer = Timer.periodic(
      const Duration(seconds: 30),
      (timer) => _checkRemindersForNow(),
    );
  }

  @override
  void dispose() {
    _reminderCheckTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeDateFormatting() async {
      try {
        await initializeDateFormatting('kk', null);
        setState(() {
          _isDateFormatInitialized = true;
        });
        _loadReminders();
      } catch (e) {
        print('DateFormatting initialization error: $e');
        setState(() {
          _isDateFormatInitialized = true;
        });
        _loadReminders();
      }
    }

  void _checkRemindersForNow() {
    final userModel = Provider.of<UserModel>(context, listen: false);
    final now = DateTime.now();
    
    // Бүгінгі күн
    final today = DateTime(now.year, now.month, now.day);
    
    // Күннің басын анықтау
    final todayStart = today;
    if (todayStart.day != now.day) {
      // Егер күн өзгерсе, көрсетілген еске салулар тізімін тазалау
      _shownRemindersToday.clear();
    }
    
    final nowReminders = userModel.reminders.where((reminder) {
      final reminderDate = DateTime(
        reminder.date.year,
        reminder.date.month,
        reminder.date.day,
      );
      
      // Тек бүгінгі күн үшін
      if (!isSameDay(reminderDate, today)) return false;
      
      // Аяқталмаған және уақыты бар еске салулар
      if (reminder.completed || reminder.time.isEmpty) return false;
      
      // Бұрын көрсетілген еске салуларды есепке алмау
      if (_shownRemindersToday.contains(reminder.id)) return false;
      
      return true;
    }).toList();

    for (final reminder in nowReminders) {
      final reminderTimeParts = reminder.time.split(':');
      if (reminderTimeParts.length == 2) {
        final hour = int.parse(reminderTimeParts[0]);
        final minute = int.parse(reminderTimeParts[1]);
        
        final reminderDateTime = DateTime(
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );

        // Ағымдағы уақыт пен еске салу уақыты арасындағы айырмашылық
        final difference = reminderDateTime.difference(now);
        
        // Егер еске салу уақыты қазір болса (±1 минут)
        if (difference.inMinutes.abs() <= 1) {
          // Уведомление көрсету
          _showReminderNotification(reminder);
          
          // Көрсетілгендер тізіміне қосу
          _shownRemindersToday.add(reminder.id);
        }
      }
    }
  }

  void _showReminderNotification(Reminder reminder) {
    // Сайт ішінде уведомление көрсету (AlertDialog)
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _buildReminderAlert(reminder),
    );
  }

  Widget _buildReminderAlert(Reminder reminder) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: Row(
        children: [
          Icon(
            Icons.notifications_active,
            color: _primaryColor,
            size: 28,
          ),
          const SizedBox(width: 12),
          Text(
            'Еске салу уақыты!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _primaryColor.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _primaryColor.withOpacity(0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: _primaryColor,
                  ),
                ),
                if (reminder.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      reminder.description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 16,
                      color: _primaryColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      reminder.time,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: _primaryColor,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: _primaryColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('dd.MM.yyyy').format(reminder.date),
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Еске салу орындалды ма?',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            // Кейінірек еске салу
            _showLaterReminder(reminder);
          },
          child: Text(
            'Кейінірек',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            // Еске салуды аяқтау
            _completeReminder(reminder);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Аяқталды',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }

  void _showLaterReminder(Reminder reminder) {
    // 5 минуттан кейін қайта көрсету
    Future.delayed(const Duration(minutes: 5), () {
      if (mounted) {
        _showReminderNotification(reminder);
      }
    });
  }

  void _completeReminder(Reminder reminder) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final userModel = Provider.of<UserModel>(context, listen: false);

    final result = await apiService.updateReminder(
      reminder.id,
      reminder.title,
      reminder.description,
      reminder.date.toIso8601String(),
      reminder.time,
      true, // completed = true
    );

    if (result['success']) {
      userModel.updateReminder(
        reminder.id,
        Reminder.fromJson(result['data']['reminder']),
      );
      
      _showSnackBar(
        content: const Text('Еске салу аяқталды'),
        backgroundColor: Colors.green,
      );
    }
  }

  Future<void> _loadReminders() async {
    if (_selectedDay == null) return;

    setState(() => _isLoading = true);
    
    final apiService = Provider.of<ApiService>(context, listen: false);
    final userModel = Provider.of<UserModel>(context, listen: false);

    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDay!);
    final result = await apiService.getReminders(date: dateStr);

    if (result['success']) {
      final remindersData = result['data'];
      
      if (remindersData is List<Reminder>) {
        userModel.setReminders(remindersData);
      } else if (remindersData is List) {
        final reminders = remindersData.map<Reminder>((item) {
          if (item is Reminder) {
            return item;
          } else if (item is Map<String, dynamic>) {
            return Reminder.fromJson(item);
          } else {
            return Reminder(
              id: '',
              userId: '',
              title: 'Қате',
              description: '',
              date: DateTime.now(),
              time: '',
              completed: false,
              createdAt: DateTime.now(),
            );
          }
        }).toList();
        userModel.setReminders(reminders);
      }
      
      // Еске салуларды тексеру
      _checkRemindersForNow();
      
    } else {
      _showSnackBar(
        content: Text(result['error'] ?? 'Еске салуларды алу қатесі'),
        backgroundColor: Colors.red.shade600,
      );
    }

    setState(() => _isLoading = false);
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

  Future<void> _addReminder() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ReminderDialog(
        selectedDay: _selectedDay!,
      ),
    );

    if (result != null && result['success'] == true) {
      await _loadReminders();
    }
  }

  Future<void> _editReminder(Reminder reminder) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ReminderDialog(
        selectedDay: _selectedDay!,
        reminder: reminder,
      ),
    );

    if (result != null && result['success'] == true) {
      await _loadReminders();
    }
  }

  Future<void> _deleteReminder(String id) async {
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
                  Icons.delete_outline,
                  color: Colors.red.shade600,
                  size: 30,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Еске салуды жою',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Бұл әрекетті кері қайтара алмайсыз',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade600,
                ),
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
      final apiService = Provider.of<ApiService>(context, listen: false);
      final userModel = Provider.of<UserModel>(context, listen: false);

      final result = await apiService.deleteReminder(id);

      if (result['success']) {
        userModel.deleteReminder(id);
        _showSnackBar(
          content: const Text('Еске салу жойылды'),
          backgroundColor: Colors.green,
        );
      } else {
        _showSnackBar(
          content: Text(result['error'] ?? 'Жою қатесі'),
          backgroundColor: Colors.red.shade600,
        );
      }
    }
  }

  Widget _buildReminderItem(Reminder reminder, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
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
                    colors: [
                      reminder.completed ? Colors.green : _accentColor,
                      reminder.completed ? Colors.green.shade400 : _primaryColor,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () async {
                      final apiService = Provider.of<ApiService>(context, listen: false);
                      final userModel = Provider.of<UserModel>(context, listen: false);

                      final result = await apiService.updateReminder(
                        reminder.id,
                        reminder.title,
                        reminder.description,
                        reminder.date.toIso8601String(),
                        reminder.time,
                        !reminder.completed,
                      );

                      if (result['success']) {
                        userModel.updateReminder(
                          reminder.id,
                          Reminder.fromJson(result['data']['reminder']),
                        );
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: reminder.completed
                            ? Colors.green.withOpacity(0.1)
                            : Colors.grey.shade100,
                        border: Border.all(
                          color: reminder.completed
                              ? Colors.green
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: reminder.completed
                              ? Icon(
                                  Icons.check,
                                  size: 14,
                                  color: Colors.green,
                                )
                              : const SizedBox(),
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
                          reminder.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800,
                            decoration: reminder.completed
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (reminder.description.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              reminder.description,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                                height: 1.4,
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 14,
                              color: _primaryColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              reminder.time.isNotEmpty
                                  ? '${DateFormat('HH:mm').format(reminder.date)} ${reminder.time}'
                                  : DateFormat('HH:mm').format(reminder.date),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: _primaryColor,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              DateFormat('MMM d').format(reminder.date),
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _editReminder(reminder);
                      } else if (value == 'delete') {
                        _deleteReminder(reminder.id);
                      } else if (value == 'test_notification') {
                        _showReminderNotification(reminder);
                      }
                    },
                    icon: Icon(
                      Icons.more_vert,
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
                              Icons.edit,
                              color: _primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            const Text('Өңдеу'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'test_notification',
                        child: Row(
                          children: [
                            Icon(
                              Icons.notifications,
                              color: _primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            const Text('Уведомление тесті'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete,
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
     if (!_isDateFormatInitialized) {
      return Scaffold(
        backgroundColor: _backgroundColor,
        body: Center(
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
                'Баптаулар жүктелуде...',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final userModel = Provider.of<UserModel>(context);
    final reminders = userModel.reminders;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Column(
        children: [
          Container(
            height: 200,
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
                                'Күнтізбе',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Еске салуларды басқару',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withOpacity(0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _loadReminders,
                          icon: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.refresh,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _selectedDay != null
                                ? DateFormat('dd MMMM yyyy', 'kk').format(_selectedDay!)
                                : DateFormat('dd MMMM yyyy', 'kk').format(DateTime.now()),
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white.withOpacity(0.9),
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
          Expanded(
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: TableCalendar(
                        firstDay: DateTime(2020),
                        lastDay: DateTime(2030),
                        focusedDay: _focusedDay,
                        selectedDayPredicate: (day) {
                          return isSameDay(_selectedDay, day);
                        },
                        onDaySelected: (selectedDay, focusedDay) {
                          setState(() {
                            _selectedDay = selectedDay;
                            _focusedDay = focusedDay;
                          });
                          _loadReminders();
                        },
                        onPageChanged: (focusedDay) {
                          _focusedDay = focusedDay;
                        },
                        calendarFormat: _calendarFormat,
                        onFormatChanged: (format) {
                          setState(() {
                            _calendarFormat = format;
                          });
                        },
                        calendarStyle: CalendarStyle(
                          defaultDecoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.transparent,
                          ),
                          weekendDecoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.transparent,
                          ),
                          selectedDecoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [_primaryColor, _secondaryColor],
                            ),
                            shape: BoxShape.circle,
                          ),
                          todayDecoration: BoxDecoration(
                            color: _primaryColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _primaryColor,
                              width: 1,
                            ),
                          ),
                          markersAlignment: Alignment.bottomCenter,
                          markersMaxCount: 3,
                          markersAnchor: 1,
                          canMarkersOverflow: true,
                        ),
                        headerStyle: HeaderStyle(
                          formatButtonVisible: true,
                          titleCentered: true,
                          formatButtonShowsNext: false,
                          formatButtonDecoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [_primaryColor, _secondaryColor],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: _primaryColor.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          formatButtonTextStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          titleTextStyle: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                          leftChevronIcon: Icon(
                            Icons.chevron_left,
                            color: Colors.grey.shade700,
                          ),
                          rightChevronIcon: Icon(
                            Icons.chevron_right,
                            color: Colors.grey.shade700,
                          ),
                          headerMargin: const EdgeInsets.only(bottom: 16),
                          titleTextFormatter: (date, locale) => DateFormat('MMMM yyyy', 'kk').format(date),
                        ),
                        daysOfWeekStyle: DaysOfWeekStyle(
                          weekdayStyle: TextStyle(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                          weekendStyle: TextStyle(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        daysOfWeekHeight: 40,
                        rowHeight: 50,
                        availableCalendarFormats: const {
                          CalendarFormat.month: 'Ай',
                          CalendarFormat.twoWeeks: '2 Апта',
                          CalendarFormat.week: 'Апта',
                        },
                        locale: 'kk',
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Еске салулар',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          reminders.length.toString(),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
                      : reminders.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.notifications_none,
                                    size: 80,
                                    color: Colors.grey.shade300,
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    'Еске салулар жоқ',
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Жаңа еске салу қосу үшін төмендегі\nбатырманы басыңыз',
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
                              itemCount: reminders.length,
                              itemBuilder: (context, index) {
                                return _buildReminderItem(
                                  reminders[index],
                                  index,
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addReminder,
        backgroundColor: _primaryColor,
        elevation: 0,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_primaryColor, _secondaryColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: _primaryColor.withOpacity(0.4),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            Icons.add,
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }
}

class ReminderDialog extends StatefulWidget {
  final DateTime selectedDay;
  final Reminder? reminder;

  const ReminderDialog({
    super.key,
    required this.selectedDay,
    this.reminder,
  });

  @override
  State<ReminderDialog> createState() => _ReminderDialogState();
}

class _ReminderDialogState extends State<ReminderDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _timeController = TextEditingController();
  late DateTime _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isLoading = false;
  final Color _primaryColor = const Color(0xFF6C63FF);

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.reminder?.date ?? widget.selectedDay;
    
    if (widget.reminder != null) {
      _titleController.text = widget.reminder!.title;
      _descriptionController.text = widget.reminder!.description;
      _timeController.text = widget.reminder!.time;
      
      if (widget.reminder!.time.isNotEmpty) {
        final timeParts = widget.reminder!.time.split(':');
        if (timeParts.length == 2) {
          _selectedTime = TimeOfDay(
            hour: int.parse(timeParts[0]),
            minute: int.parse(timeParts[1]),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: _primaryColor,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
      locale: const Locale('kk', 'KZ'),
      cancelText: 'Болдырмау',
      confirmText: 'Таңдау',
      helpText: 'Күнді таңдаңыз',
      fieldLabelText: 'Күн',
      fieldHintText: 'Күн/Ай/Жыл',
      errorInvalidText: 'Жарамды күн енгізіңіз',
      errorFormatText: 'Күн форматы қате',
      initialEntryMode: DatePickerEntryMode.calendar,
      selectableDayPredicate: (day) => true,
    );
    
    if (pickedDate != null) {
      setState(() => _selectedDate = pickedDate);
    }
  }

Future<void> _selectTime() async {
  final pickedTime = await showTimePicker(
    context: context,
    initialTime: _selectedTime ?? TimeOfDay.now(),
    builder: (context, child) {
      return Theme(
        data: ThemeData.light().copyWith(
          colorScheme: ColorScheme.light(
            primary: _primaryColor,
            onPrimary: Colors.white,
          ),
          timePickerTheme: TimePickerThemeData(
            backgroundColor: Colors.white,
            hourMinuteTextColor: _primaryColor,
            dayPeriodTextColor: _primaryColor,
            dialHandColor: _primaryColor,
            dialBackgroundColor: Colors.grey.shade100,
            hourMinuteColor: Colors.grey.shade100,
            dayPeriodColor: Colors.grey.shade100,
            entryModeIconColor: _primaryColor,
          ),
        ),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        ),
      );
    },
    cancelText: 'Болдырмау',
    confirmText: 'Таңдау',
    helpText: 'Уақытты таңдаңыз',
    hourLabelText: 'Сағат',
    minuteLabelText: 'Минут',
    errorInvalidText: 'Жарамды уақыт енгізіңіз',
    initialEntryMode: TimePickerEntryMode.dial,
  );
  
  if (pickedTime != null) {
    setState(() {
      _selectedTime = pickedTime;
      _timeController.text =
          '${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}';
    });
  }
}

  Future<void> _saveReminder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final apiService = Provider.of<ApiService>(context, listen: false);
    final userModel = Provider.of<UserModel>(context, listen: false);

    Map<String, dynamic> result;
    
    if (widget.reminder == null) {
      result = await apiService.addReminder(
        _titleController.text.trim(),
        _descriptionController.text.trim(),
        _selectedDate.toIso8601String(),
        _timeController.text.trim(),
      );
      
      if (result['success']) {
        userModel.addReminder(Reminder.fromJson(result['data']['reminder']));
      }
    } else {
      result = await apiService.updateReminder(
        widget.reminder!.id,
        _titleController.text.trim(),
        _descriptionController.text.trim(),
        _selectedDate.toIso8601String(),
        _timeController.text.trim(),
        widget.reminder!.completed,
      );
      
      if (result['success']) {
        userModel.updateReminder(
          widget.reminder!.id,
          Reminder.fromJson(result['data']['reminder']),
        );
      }
    }

    setState(() => _isLoading = false);

    if (result['success']) {
      Navigator.pop(context, {'success': true});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.reminder == null
              ? 'Еске салу сәтті қосылды'
              : 'Еске салу сәтті жаңартылды'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['error'] ?? 'Сақтау қатесі'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: _primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  widget.reminder == null ? Icons.add_alert : Icons.edit_note,
                  color: _primaryColor,
                  size: 30,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                widget.reminder == null
                    ? 'Жаңа еске салу'
                    : 'Еске салуды өңдеу',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Мәліметтерді толтырыңыз',
                style: TextStyle(
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Тақырып',
                  labelStyle: TextStyle(color: Colors.grey.shade600),
                  prefixIcon: Icon(
                    Icons.title,
                    color: _primaryColor,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: _primaryColor, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                style: TextStyle(
                  color: Colors.grey.shade800,
                  fontWeight: FontWeight.w500,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Тақырыпты енгізіңіз';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: 'Сипаттама (міндетті емес)',
                  labelStyle: TextStyle(color: Colors.grey.shade600),
                  prefixIcon: Icon(
                    Icons.description,
                    color: _primaryColor,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: _primaryColor, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                maxLines: 3,
                style: TextStyle(
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _selectDate,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: _primaryColor,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Күні',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat('dd MMMM yyyy', 'kk')
                                        .format(_selectedDate),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: _selectTime,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              color: _primaryColor,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Уақыт',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _timeController.text.isEmpty
                                        ? 'Таңдау'
                                        : _timeController.text,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        'Болдырмау',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveReminder,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  widget.reminder == null
                                      ? Icons.add
                                      : Icons.check,
                                  size: 20,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Сақтау',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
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
  }
}