import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'todo_item_widget.dart';
import 'theme.dart';

void main() => runApp(MyApp());

class Task {
  final int id;
  String title;
  bool done;
  DateTime createdAt;
  DateTime? completedAt;

  Task({
    required this.id,
    required this.title,
    this.done = false,
    DateTime? createdAt,
    this.completedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'done': done,
    'createdAt': createdAt.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
  };

  factory Task.fromJson(Map<String, dynamic> m) => Task(
    id: (m['id'] as num).toInt(),
    title: m['title'] as String,
    done: m['done'] as bool? ?? false,
    createdAt: DateTime.parse(m['createdAt'] as String),
    completedAt: m['completedAt'] != null
        ? DateTime.parse(m['completedAt'] as String)
        : null,
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskTodo',
      theme: AppTheme.light(),
      home: const TaskHomePage(),
    );
  }
}

class TaskHomePage extends StatefulWidget {
  const TaskHomePage({super.key});

  @override
  State<TaskHomePage> createState() => _TaskHomePageState();
}

class _TaskHomePageState extends State<TaskHomePage> {
  List<Task> tasks = [];
  int _nextId = 1;
  int selectedFilter = 0; // 0: All, 1: Active, 2: Done

  List<Task> get filteredTasks {
    List<Task> list;
    if (selectedFilter == 1) {
      list = tasks.where((t) => !t.done).toList();
    } else if (selectedFilter == 2) {
      list = tasks.where((t) => t.done).toList();
    } else {
      list = tasks.toList();
    }

    // sort newest start time first
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _persistTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = tasks.map((t) => t.toJson()).toList();
      await prefs.setString('tasks', jsonEncode(list));
    } catch (_) {}
  }

  Future<void> _loadTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString('tasks');
      if (s == null) return;
      final decoded = jsonDecode(s) as List<dynamic>;
      final loaded = decoded
          .map((e) => Task.fromJson(e as Map<String, dynamic>))
          .toList();
      int maxId = 0;
      for (var t in loaded) if (t.id > maxId) maxId = t.id;
      setState(() {
        tasks = loaded;
        _nextId = maxId + 1;
      });
    } catch (_) {}
  }

  List<String> _generateTitleSuggestions(String input) {
    final q = input.trim();
    final templates = [
      'Mua sắm: ',
      'Gọi: ',
      'Hoàn thành báo cáo: ',
      'Thanh toán hóa đơn: ',
      'Hẹn gặp: ',
      'Chuẩn bị tài liệu cho ',
    ];
    if (q.isEmpty) return templates;

    final last = q.split(RegExp(r'\s+')).last;
    final suggestions = <String>[];
    for (var t in templates) {
      suggestions.add(t + q);
    }
    if (last.length >= 2) {
      suggestions.add('Gọi: $last');
      suggestions.add('Mua: $last');
    }

    final seen = <String>{};
    final out = <String>[];
    for (var s in suggestions) {
      if (seen.add(s)) out.add(s);
      if (out.length >= 6) break;
    }
    return out;
  }

  void _showTaskDialog({Task? editTask}) {
    final controller = TextEditingController(text: editTask?.title ?? '');
    final isEdit = editTask != null;
    DateTime selectedStart = editTask?.createdAt ?? DateTime.now();
    bool picked = editTask != null;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) {
          String formattedStart() {
            final d = selectedStart.toLocal();
            return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
                '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
          }

          Future<void> pickDateTime() async {
            final date = await showDatePicker(
              context: context,
              initialDate: selectedStart,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (date == null) return;
            final time = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.fromDateTime(selectedStart),
            );
            if (time == null) return;
            setState(() {
              selectedStart = DateTime(
                date.year,
                date.month,
                date.day,
                time.hour,
                time.minute,
              );
              picked = true;
            });
          }

          return Dialog(
            backgroundColor: Theme.of(context).colorScheme.surface,
            insetPadding: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEdit ? 'Chỉnh sửa công việc' : 'Tạo công việc',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Nhập nội dung công việc',
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surfaceVariant,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) {
                      if (!picked) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Vui lòng chọn ngày và giờ'),
                            backgroundColor: Color(0xFFFF6B6B),
                          ),
                        );
                        return;
                      }
                      _saveTask(controller, editTask, selectedStart);
                    },
                  ),
                  const SizedBox(height: 16),
                  // Smart suggestions (simple NLP-like heuristics)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _generateTitleSuggestions(controller.text)
                        .map(
                          (s) => ActionChip(
                            label: Text(
                              s,
                              style: const TextStyle(fontSize: 13),
                            ),
                            onPressed: () {
                              controller.text = s;
                              controller.selection = TextSelection.fromPosition(
                                TextPosition(offset: controller.text.length),
                              );
                              setState(() {});
                            },
                          ),
                        )
                        .toList(),
                  ),
                  GestureDetector(
                    onTap: pickDateTime,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: picked
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Thời gian bắt đầu',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF95A5A6),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formattedStart(),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                          Icon(
                            Icons.calendar_today_rounded,
                            color: Theme.of(context).colorScheme.primary,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Hủy',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF95A5A6),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                          onPressed: () {
                            if (!picked) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Vui lòng chọn ngày và giờ'),
                                  backgroundColor: Color(0xFFFF6B6B),
                                ),
                              );
                              return;
                            }
                            _saveTask(controller, editTask, selectedStart);
                          },
                          child: Text(
                            isEdit ? 'Cập nhật' : 'Thêm',
                            style: const TextStyle(
                              fontSize: 16,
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
          );
        },
      ),
    );
  }

  void _saveTask(
    TextEditingController controller,
    Task? editTask,
    DateTime? startTime,
  ) {
    final text = controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không để trống thông tin'),
          backgroundColor: Color(0xFFFF6B6B),
        ),
      );
      return;
    }
    final isEdit = editTask != null;

    setState(() {
      if (editTask != null) {
        final idx = tasks.indexWhere((t) => t.id == editTask.id);
        if (idx != -1) tasks[idx].title = text;
        if (idx != -1 && startTime != null) tasks[idx].createdAt = startTime;
      } else {
        tasks.add(
          Task(
            id: _nextId++,
            title: text,
            createdAt: startTime ?? DateTime.now(),
          ),
        );
      }
    });

    _persistTasks();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isEdit ? 'Cập nhật thành công' : 'Thêm thành công'),
        backgroundColor: const Color(0xFF27AE60),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    Navigator.pop(context);
  }

  void _confirmDelete(Task task) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF6B6B).withAlpha(25),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFFFF6B6B),
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Xóa công việc?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Bạn có chắc chắn muốn xóa công việc này? Hành động này không thể hoàn tác.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF95A5A6),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Hủy',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF95A5A6),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6B6B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      onPressed: () {
                        setState(
                          () => tasks.removeWhere((t) => t.id == task.id),
                        );
                        _persistTasks();
                        Navigator.pop(context);
                      },
                      child: const Text(
                        'Xóa',
                        style: TextStyle(
                          fontSize: 16,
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
  }

  Widget _buildItem(Task task) {
    return TodoItemWidget(
      title: task.title,
      done: task.done,
      createdAt: task.createdAt,
      completedAt: task.completedAt,
      onToggle: (v) {
        final newVal = v ?? false;
        setState(() {
          task.done = newVal;
          task.completedAt = newVal ? DateTime.now() : null;
        });
        _persistTasks();
      },
      onEdit: () => _showTaskDialog(editTask: task),
      onDelete: () => _confirmDelete(task),
    );
  }

  void _onFilterChanged(int index) => setState(() => selectedFilter = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.surface,
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Công việc của tôi',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${tasks.length} công việc • ${tasks.where((t) => !t.done).length} chưa xong',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Color(0xFF95A5A6),
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Filter pills
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Row(
              children: [
                _buildFilterChip('Tất cả', 0),
                const SizedBox(width: 8),
                _buildFilterChip('Chưa xong', 1),
                const SizedBox(width: 8),
                _buildFilterChip('Đã xong', 2),
              ],
            ),
          ),
          // Task list
          Expanded(
            child: filteredTasks.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: filteredTasks.length,
                    itemBuilder: (context, index) {
                      final task = filteredTasks[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Dismissible(
                          key: ValueKey(task.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF6B6B),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          onDismissed: (_) => _deleteTask(task),
                          child: _buildItem(task),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTaskDialog(),
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.add_rounded, size: 26),
        label: const Text(
          'Thêm',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildBottomStat('${tasks.length}', 'Tổng', Icons.list_rounded),
                _buildBottomStat(
                  '${tasks.where((t) => t.done).length}',
                  'Đã xong',
                  Icons.check_circle_outline,
                ),
                _buildBottomStat(
                  '${tasks.where((t) => !t.done).length}',
                  'Chưa xong',
                  Icons.radio_button_unchecked_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, int filterIndex) {
    final isSelected = selectedFilter == filterIndex;
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      onSelected: (_) => _onFilterChanged(filterIndex),
      backgroundColor: isSelected
          ? Theme.of(context).colorScheme.primary
          : Theme.of(context).colorScheme.surfaceVariant,
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.inbox_rounded,
              size: 40,
              color: Color(0xFFBDC3C7),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Chưa có công việc',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tạo công việc đầu tiên để bắt đầu',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Color(0xFF95A5A6),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _showTaskDialog(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Thêm công việc',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomStat(String number, String label, IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
        const SizedBox(height: 4),
        Text(
          number,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Color(0xFF95A5A6),
          ),
        ),
      ],
    );
  }

  void _deleteTask(Task task) {
    final originalIndex = tasks.indexWhere((t) => t.id == task.id);
    final removed = tasks.removeAt(originalIndex);

    _persistTasks();

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã xóa "${removed.title}"'),
        backgroundColor: const Color(0xFF34495E),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        action: SnackBarAction(
          label: 'Hoàn tác',
          textColor: Theme.of(context).colorScheme.primary,
          onPressed: () {
            setState(() {
              tasks.insert(originalIndex, removed);
            });
            _persistTasks();
          },
        ),
      ),
    );
    setState(() {});
  }
}
