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

class _TasksScreenState extends ConsumerState<TasksScreen> {
  String _selectedFilter = 'Tümü'; // 'Tümü', 'Todo', 'In Progress', 'Completed'

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy', 'tr_TR').format(date);
  }

  void _showAddEditTaskDialog([TaskModel? task]) {
    final isEdit = task != null;
    final titleController = TextEditingController(text: task?.title ?? '');
    final descController = TextEditingController(text: task?.description ?? '');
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
      builder: (sheetContext) {
        return Consumer(
          builder: (consumerCtx, ref, child) {
            final projectsAsync = ref.watch(projectsStreamProvider);
            final projects = projectsAsync.value ?? [];

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(consumerCtx).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: StatefulBuilder(
                builder: (sbContext, setModalState) {
                  if (projects.isNotEmpty &&
                      (selectedProjectId == null ||
                          !projects.any((p) => p.id == selectedProjectId))) {
                    selectedProjectId = projects.first.id;
                  }

                  return SingleChildScrollView(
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
                                style: Theme.of(sbContext).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => Navigator.pop(sbContext),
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

                          if (projects.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: projectsAsync.isLoading
                                  ? const Center(child: CircularProgressIndicator())
                                  : const Text(
                                      'Görev eklemek için önce bir proje oluşturmalısınız!',
                                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                                    ),
                            )
                          else
                            DropdownButtonFormField<String>(
                              value: selectedProjectId,
                              decoration: const InputDecoration(
                                labelText: 'İlişkili Proje',
                                prefixIcon: Icon(Icons.assignment_outlined),
                              ),
                              items: projects.map((p) {
                                return DropdownMenuItem(
                                  value: p.id,
                                  child: Text(p.name),
                                );
                              }).toList(),
                              onChanged: (val) {
                                setModalState(() {
                                  selectedProjectId = val;
                                });
                              },
                            ),
                          const SizedBox(height: 12),

                          DropdownButtonFormField<String>(
                            value: selectedPriority,
                            decoration: const InputDecoration(
                              labelText: 'Öncelik Derecesi',
                              prefixIcon: Icon(Icons.priority_high_rounded),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'Low', child: Text('Düşük')),
                              DropdownMenuItem(value: 'Medium', child: Text('Orta')),
                              DropdownMenuItem(value: 'High', child: Text('Yüksek')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() {
                                  selectedPriority = val;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 12),

                          DropdownButtonFormField<String>(
                            value: selectedStatus,
                            decoration: const InputDecoration(
                              labelText: 'İlerleme Durumu',
                              prefixIcon: Icon(Icons.star_half_rounded),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'Todo', child: Text('Yapılacak')),
                              DropdownMenuItem(value: 'In Progress', child: Text('Devam Ediyor')),
                              DropdownMenuItem(value: 'Completed', child: Text('Tamamlandı')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() {
                                  selectedStatus = val;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 12),

                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: sbContext,
                                initialDate: selectedDueDate,
                                firstDate: DateTime.now().subtract(const Duration(days: 90)),
                                lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                              );
                              if (picked != null) {
                                setModalState(() {
                                  selectedDueDate = picked;
                                });
                              }
                            },
                            icon: const Icon(Icons.calendar_today_rounded),
                            label: Text('Bitiş Tarihi: ${_formatDate(selectedDueDate)}'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              alignment: Alignment.centerLeft,
                            ),
                          ),
                          const SizedBox(height: 24),

                          ElevatedButton(
                            onPressed: () async {
                              if (formKey.currentState!.validate() && selectedProjectId != null) {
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
                                  if (sbContext.mounted) {
                                    Navigator.pop(sbContext);
                                    ScaffoldMessenger.of(sbContext).showSnackBar(
                                      SnackBar(
                                        content: Text(isEdit ? 'Görev güncellendi.' : 'Görev başarıyla eklendi.'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (sbContext.mounted) {
                                    ScaffoldMessenger.of(sbContext).showSnackBar(
                                      SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red),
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
                  );
                },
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
      body: Column(
        children: [
          if (!isTabletBoard) ...[
            // Filter Chips Section for Mobile
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0),
              child: Row(
                children: [
                  _buildFilterChip('Tümü'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Todo', label: 'Yapılacak'),
                  const SizedBox(width: 8),
                  _buildFilterChip('In Progress', label: 'Devam Eden'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Completed', label: 'Tamamlandı'),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          
          Expanded(
            child: tasksAsync.when(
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

                // Mobile View: Filtered list
                List<TaskModel> filtered = tasks;
                if (_selectedFilter != 'Tümü') {
                  filtered = tasks.where((t) => t.status == _selectedFilter).toList();
                }

                if (filtered.isEmpty) {
                  return const Center(child: Text('Bu duruma ait görev bulunamadı.'));
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: filtered.length,
                  separatorBuilder: (c, i) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) => _buildTaskCard(filtered[idx], false),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Hata: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddEditTaskDialog,
        tooltip: 'Görev Ekle',
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildFilterChip(String value, {String? label}) {
    final isSelected = _selectedFilter == value;
    final theme = Theme.of(context);
    
    return ChoiceChip(
      label: Text(label ?? value),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedFilter = value;
          });
        }
      },
      selectedColor: theme.colorScheme.primary.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        color: isSelected ? theme.colorScheme.primary : theme.textTheme.bodyMedium?.color,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildKanbanColumn(String title, List<TaskModel> colTasks, String columnStatus) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return DragTarget<TaskModel>(
      onWillAcceptWithDetails: (details) => details.data.status != columnStatus,
      onAcceptWithDetails: (details) {
        _updateTaskStatus(details.data, columnStatus);
      },
      builder: (context, candidateData, rejectedData) {
        return Container(
          decoration: BoxDecoration(
            color: candidateData.isNotEmpty
                ? theme.colorScheme.primary.withValues(alpha: 0.08)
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
                        color: theme.colorScheme.primary.withValues(alpha: 0.12),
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
                        child: Text('Sil', style: TextStyle(color: Colors.red)),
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
                    color: _getPriorityColor(task.priority).withValues(alpha: 0.12),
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
