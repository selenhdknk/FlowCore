import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/stream_providers.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/utils/validators.dart';
import '../../../../models/task_model.dart';
import '../../../../repositories/providers.dart';


class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy', 'tr_TR').format(date);
  }

  void _showAddEditTaskDialog([TaskModel? task]) {
    final isEdit = task != null;
    final titleController = TextEditingController(text: task?.title);
    final descController = TextEditingController(text: task?.description);
    String selectedPriority = task?.priority ?? 'Medium';
    String selectedStatus = task?.status ?? 'Todo';
    String? selectedProjectId = task?.projectId;
    DateTime selectedDueDate = task?.dueDate ?? DateTime.now().add(const Duration(days: 7));
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final theme = Theme.of(context);
        return Consumer(
          builder: (context, ref, child) {
            final projectsAsync = ref.watch(projectsStreamProvider);
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isEdit ? 'Görevi Düzenle' : 'Yeni Görev Ekle',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: titleController,
                        labelText: 'Görev Başlığı',
                        prefixIcon: Icons.title_rounded,
                        validator: (v) => Validators.required(v, 'Görev Başlığı'),
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: descController,
                        labelText: 'Açıklama',
                        maxLines: 3,
                        prefixIcon: Icons.description_outlined,
                      ),
                      const SizedBox(height: 12),

                      // Project Selector Dropdown
                      projectsAsync.when(
                        data: (projects) {
                          if (projects.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8.0),
                              child: Text(
                                'Görev eklemek için önce bir proje oluşturmalısınız!',
                                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                              ),
                            );
                          }

                          if (selectedProjectId == null || !projects.any((p) => p.id == selectedProjectId)) {
                            selectedProjectId = projects.first.id;
                          }

                          return DropdownButtonFormField<String>(
                            value: selectedProjectId,
                            decoration: InputDecoration(
                              labelText: 'İlişkili Proje',
                              prefixIcon: Icon(Icons.assignment_outlined, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                            ),
                            items: projects.map((p) {
                              return DropdownMenuItem(
                                value: p.id,
                                child: Text(p.name),
                              );
                            }).toList(),
                            onChanged: (val) {
                              selectedProjectId = val;
                            },
                          );
                        },
                        loading: () => const LinearProgressIndicator(),
                        error: (_, __) => const Text('Projeler yüklenemedi.'),
                      ),
                      const SizedBox(height: 12),

                      // Priority Selection
                      DropdownButtonFormField<String>(
                        value: selectedPriority,
                        decoration: InputDecoration(
                          labelText: 'Öncelik Derecesi',
                          prefixIcon: Icon(Icons.priority_high_rounded, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Low', child: Text('Düşük')),
                          DropdownMenuItem(value: 'Medium', child: Text('Orta')),
                          DropdownMenuItem(value: 'High', child: Text('Yüksek')),
                        ],
                        onChanged: (val) {
                          if (val != null) selectedPriority = val;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Status Selection
                      DropdownButtonFormField<String>(
                        value: selectedStatus,
                        decoration: InputDecoration(
                          labelText: 'İlerleme Durumu',
                          prefixIcon: Icon(Icons.star_half_rounded, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Todo', child: Text('Yapılacak')),
                          DropdownMenuItem(value: 'In Progress', child: Text('Devam Ediyor')),
                          DropdownMenuItem(value: 'Completed', child: Text('Tamamlandı')),
                        ],
                        onChanged: (val) {
                          if (val != null) selectedStatus = val;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Due Date Selection
                      StatefulBuilder(
                        builder: (context, setPickerState) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withOpacity(0.08),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.calendar_today_rounded, color: theme.colorScheme.primary),
                            ),
                            title: const Text('Bitiş Tarihi'),
                            subtitle: Text(_formatDate(selectedDueDate)),
                            trailing: OutlinedButton(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDueDate,
                                  firstDate: DateTime.now().subtract(const Duration(days: 90)),
                                  lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                                );
                                if (picked != null) {
                                  setPickerState(() {
                                    selectedDueDate = picked;
                                  });
                                }
                              },
                              child: const Text('Tarih Seç'),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () async {
                          if (formKey.currentState!.validate() && selectedProjectId != null) {
                            final projects = projectsAsync.value ?? [];
                            final selectedProj = projects.firstWhere((p) => p.id == selectedProjectId);

                            final newTask = TaskModel(
                              id: task?.id ?? '',
                              title: titleController.text.trim(),
                              description: descController.text.trim(),
                              priority: selectedPriority,
                              status: selectedStatus,
                              dueDate: selectedDueDate,
                              projectId: selectedProjectId!,
                              projectName: selectedProj.name,
                            );

                            final repo = ref.read(taskRepositoryProvider);
                            try {
                              if (isEdit) {
                                await repo.updateTask(newTask);
                              } else {
                                await repo.addTask(newTask);
                              }
                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEdit ? 'Görev güncellendi.' : 'Görev başarıyla eklendi.'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Hata: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          }
                        },
                        child: Text(isEdit ? 'Kaydet' : 'Ekle'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _updateTaskStatus(TaskModel task, String newStatus) async {
    final updated = task.copyWith(status: newStatus);
    try {
      await ref.read(taskRepositoryProvider).updateTask(updated);
    } catch (_) {}
  }

  void _deleteTask(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Görevi Sil'),
        content: const Text('Bu görevi silmek istediğinizden emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await ref.read(taskRepositoryProvider).deleteTask(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksStreamProvider);
    final width = MediaQuery.of(context).size.width;
    final isTabletBoard = width > 800;

    return Scaffold(
      appBar: isTabletBoard
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: TabBar(
                controller: _tabController,
                labelColor: Theme.of(context).colorScheme.primary,
                unselectedLabelColor: Colors.grey,
                tabs: const [
                  Tab(text: 'Yapılacak'),
                  Tab(text: 'Devam Eden'),
                  Tab(text: 'Tamamlandı'),
                ],
              ),
            ),
      body: tasksAsync.when(
        data: (tasks) {
          if (tasks.isEmpty) {
            return EmptyState(
              icon: Icons.view_kanban_outlined,
              title: 'Görev Bulunmuyor',
              subtitle: 'Yapılacak işleri takip etmek için ilk görevi ekleyin.',
              buttonText: 'Görev Ekle',
              onButtonPressed: _showAddEditTaskDialog,
            );
          }

          if (isTabletBoard) {
            // Show side-by-side Kanban board
            final todoTasks = tasks.where((t) => t.status == 'Todo').toList();
            final inProgressTasks = tasks.where((t) => t.status == 'In Progress').toList();
            final completedTasks = tasks.where((t) => t.status == 'Completed').toList();

            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildKanbanColumn('Yapılacaklar', todoTasks, 'Todo')),
                  const SizedBox(width: 16),
                  Expanded(child: _buildKanbanColumn('Devam Edenler', inProgressTasks, 'In Progress')),
                  const SizedBox(width: 16),
                  Expanded(child: _buildKanbanColumn('Tamamlananlar', completedTasks, 'Completed')),
                ],
              ),
            );
          }

          // Mobile View: Switch columns via TabView
          return TabBarView(
            controller: _tabController,
            children: [
              _buildMobileTaskList(tasks.where((t) => t.status == 'Todo').toList(), 'Todo'),
              _buildMobileTaskList(tasks.where((t) => t.status == 'In Progress').toList(), 'In Progress'),
              _buildMobileTaskList(tasks.where((t) => t.status == 'Completed').toList(), 'Completed'),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hata: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddEditTaskDialog,
        tooltip: 'Görev Ekle',
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  // Mobile column view list
  Widget _buildMobileTaskList(List<TaskModel> colTasks, String status) {
    if (colTasks.isEmpty) {
      return Center(
        child: Text(
          'Bu sütun boş.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16.0),
      itemCount: colTasks.length,
      separatorBuilder: (c, i) => const SizedBox(height: 10),
      itemBuilder: (context, idx) => _buildTaskCard(colTasks[idx], false),
    );
  }

  // Tablet Kanban Column (supports drag-and-drop targets!)
  Widget _buildKanbanColumn(String title, List<TaskModel> colTasks, String columnStatus) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return DragTarget<TaskModel>(
      onWillAccept: (data) => data?.status != columnStatus,
      onAccept: (task) {
        _updateTaskStatus(task, columnStatus);
      },
      builder: (context, candidateData, rejectedData) {
        return Container(
          decoration: BoxDecoration(
            color: candidateData.isNotEmpty
                ? theme.colorScheme.primary.withOpacity(0.08)
                : (isDark ? theme.colorScheme.surface : Colors.grey.shade100),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: candidateData.isNotEmpty ? theme.colorScheme.primary : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        colTasks.length.toString(),
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: colTasks.isEmpty
                    ? Center(
                        child: Text(
                          'Sürükleyip bırakın',
                          style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: colTasks.length,
                        separatorBuilder: (c, i) => const SizedBox(height: 8),
                        itemBuilder: (context, idx) {
                          final task = colTasks[idx];
                          // Wrap card inside Draggable!
                          return Draggable<TaskModel>(
                            data: task,
                            feedback: SizedBox(
                              width: 250,
                              child: Material(
                                elevation: 8,
                                borderRadius: BorderRadius.circular(12),
                                child: _buildTaskCard(task, true),
                              ),
                            ),
                            childWhenDragging: Opacity(
                              opacity: 0.35,
                              child: _buildTaskCard(task, false),
                            ),
                            child: _buildTaskCard(task, false),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTaskCard(TaskModel task, bool isFeedback) {
    final theme = Theme.of(context);
    final dateColor = task.dueDate.isBefore(DateTime.now()) && task.status != 'Completed'
        ? Colors.red
        : theme.textTheme.bodySmall?.color;

    return Card(
      margin: EdgeInsets.zero,
      elevation: isFeedback ? 4 : 0,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.folder_open_outlined, size: 12, color: Colors.grey),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              task.projectName,
                              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontWeight: FontWeight.w500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!isFeedback)
                  PopupMenuButton<String>(
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showAddEditTaskDialog(task);
                      } else if (val == 'delete') {
                        _deleteTask(task.id);
                      } else if (val == 'move_todo') {
                        _updateTaskStatus(task, 'Todo');
                      } else if (val == 'move_ip') {
                        _updateTaskStatus(task, 'In Progress');
                      } else if (val == 'move_comp') {
                        _updateTaskStatus(task, 'Completed');
                      }
                    },
                    itemBuilder: (context) => [
                      if (task.status != 'Todo')
                        const PopupMenuItem(value: 'move_todo', child: Text('Yapılacaklar\'a Taşı')),
                      if (task.status != 'In Progress')
                        const PopupMenuItem(value: 'move_ip', child: Text('Devam Edenler\'e Taşı')),
                      if (task.status != 'Completed')
                        const PopupMenuItem(value: 'move_comp', child: Text('Tamamlananlar\'a Taşı')),
                      const PopupMenuDivider(),
                      const PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Sil', style: TextStyle(color: theme.colorScheme.error)),
                      ),
                    ],
                  ),
              ],
            ),
            if (task.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                task.description,
                style: theme.textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.access_time_rounded, size: 14, color: dateColor),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(task.dueDate),
                      style: theme.textTheme.bodySmall?.copyWith(color: dateColor, fontSize: 11),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getPriorityColor(task.priority).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _getPriorityLabel(task.priority),
                    style: TextStyle(
                      color: _getPriorityColor(task.priority),
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'Low':
        return Colors.green;
      case 'Medium':
        return Colors.orange;
      case 'High':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getPriorityLabel(String priority) {
    switch (priority) {
      case 'Low':
        return 'Düşük';
      case 'Medium':
        return 'Orta';
      case 'High':
        return 'Yüksek';
      default:
        return priority;
    }
  }
}
