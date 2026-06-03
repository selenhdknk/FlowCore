import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/stream_providers.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/utils/validators.dart';
import '../../../../models/project_model.dart';
import '../../../../models/task_model.dart';
import '../../../../models/payment_model.dart';
import '../../../../repositories/providers.dart';

class ProjectDetailsScreen extends ConsumerStatefulWidget {
  final String projectId;

  const ProjectDetailsScreen({
    Key? key,
    required this.projectId,
  }) : super(key: key);

  @override
  ConsumerState<ProjectDetailsScreen> createState() => _ProjectDetailsScreenState();
}

class _ProjectDetailsScreenState extends ConsumerState<ProjectDetailsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatCurrency(double value) {
    final formatter = NumberFormat.currency(locale: 'tr_TR', symbol: '₺', decimalDigits: 0);
    return formatter.format(value);
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMMM yyyy', 'tr_TR').format(date);
  }

  void _showAddEditTaskDialog(ProjectModel project, [TaskModel? task]) {
    final isEdit = task != null;
    final titleController = TextEditingController(text: task?.title);
    final descController = TextEditingController(text: task?.description);
    String selectedPriority = task?.priority ?? 'Medium';
    String selectedStatus = task?.status ?? 'Todo';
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
                      if (formKey.currentState!.validate()) {
                        final newTask = TaskModel(
                          id: task?.id ?? '',
                          title: titleController.text.trim(),
                          description: descController.text.trim(),
                          priority: selectedPriority,
                          status: selectedStatus,
                          dueDate: selectedDueDate,
                          projectId: project.id,
                          projectName: project.name,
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
  }

  void _showAddEditPaymentDialog(ProjectModel project, [PaymentModel? payment]) {
    final isEdit = payment != null;
    final amountController = TextEditingController(text: payment?.amount.toString());
    DateTime selectedDueDate = payment?.dueDate ?? DateTime.now().add(const Duration(days: 15));
    DateTime? selectedPaymentDate = payment?.paymentDate;
    String selectedStatus = payment?.status ?? 'Pending';
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final theme = Theme.of(context);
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
                        isEdit ? 'Ödemeyi Düzenle' : 'Yeni Ödeme Ekle',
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
                    controller: amountController,
                    labelText: 'Ödeme Tutarı (₺)',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    prefixIcon: Icons.monetization_on_outlined,
                    validator: (v) {
                      final req = Validators.required(v, 'Tutar');
                      if (req != null) return req;
                      if (double.tryParse(v!) == null) {
                        return 'Geçerli bir para miktarı yazın.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  
                  // Status Selector
                  DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: InputDecoration(
                      labelText: 'Ödeme Durumu',
                      prefixIcon: Icon(Icons.payment_rounded, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Pending', child: Text('Bekliyor')),
                      DropdownMenuItem(value: 'Paid', child: Text('Ödendi')),
                      DropdownMenuItem(value: 'Overdue', child: Text('Gecikti')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        selectedStatus = val;
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  
                  // Due Date Selection
                  StatefulBuilder(
                    builder: (context, setPickerState) {
                      return Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withOpacity(0.08),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.calendar_today_rounded, color: theme.colorScheme.primary),
                            ),
                            title: const Text('Vade Tarihi (Son Ödeme)'),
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
                          ),
                          
                          // If Paid, pick payment date
                          if (selectedStatus == 'Paid') ...[
                            const Divider(),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.check_circle_rounded, color: Colors.green),
                              ),
                              title: const Text('Ödeme Tarihi'),
                              subtitle: Text(selectedPaymentDate != null ? _formatDate(selectedPaymentDate!) : 'Seçilmedi (Bugün)'),
                              trailing: OutlinedButton(
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: selectedPaymentDate ?? DateTime.now(),
                                    firstDate: DateTime.now().subtract(const Duration(days: 90)),
                                    lastDate: DateTime.now(),
                                  );
                                  if (picked != null) {
                                    setPickerState(() {
                                      selectedPaymentDate = picked;
                                    });
                                  }
                                },
                                child: const Text('Tarih Seç'),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () async {
                      if (formKey.currentState!.validate()) {
                        final newPayment = PaymentModel(
                          id: payment?.id ?? '',
                          clientId: project.clientId,
                          clientName: project.clientName,
                          projectId: project.id,
                          projectName: project.name,
                          amount: double.parse(amountController.text),
                          dueDate: selectedDueDate,
                          paymentDate: selectedStatus == 'Paid' ? (selectedPaymentDate ?? DateTime.now()) : null,
                          status: selectedStatus,
                        );

                        final repo = ref.read(paymentRepositoryProvider);
                        try {
                          if (isEdit) {
                            await repo.updatePayment(newPayment);
                          } else {
                            await repo.addPayment(newPayment);
                          }
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isEdit ? 'Ödeme güncellendi.' : 'Ödeme başarıyla eklendi.'),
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
  }

  void _deleteTask(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Görevi Sil'),
        content: const Text('Bu görevi kalıcı olarak silmek istiyor musunuz?'),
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

    if (confirm == true) {
      await ref.read(taskRepositoryProvider).deleteTask(id);
    }
  }

  void _deletePayment(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ödeme Kaydını Sil'),
        content: const Text('Bu ödeme takibini kalıcı olarak silmek istiyor musunuz?'),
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

    if (confirm == true) {
      await ref.read(paymentRepositoryProvider).deletePayment(id);
    }
  }

  void _updateProjectStatus(ProjectModel project, String status) async {
    final updated = project.copyWith(status: status);
    try {
      await ref.read(projectRepositoryProvider).updateProject(updated);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projectsAsync = ref.watch(projectsStreamProvider);
    final tasksAsync = ref.watch(projectTasksStreamProvider(widget.projectId));
    final paymentsAsync = ref.watch(projectPaymentsStreamProvider(widget.projectId));

    final isTablet = MediaQuery.of(context).size.width > 600;

    return projectsAsync.when(
      data: (projects) {
        final project = projects.firstWhere(
          (p) => p.id == widget.projectId,
          orElse: () => ProjectModel(
            id: '',
            name: 'Bulunamadı',
            description: '',
            clientId: '',
            clientName: '',
            budget: 0,
            deadline: DateTime.now(),
            status: 'Pending',
          ),
        );

        if (project.id.isEmpty) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Proje bulunamadı.')),
          );
        }

        final projectHeader = Card(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        project.name,
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    DropdownButton<String>(
                      value: project.status,
                      icon: const Icon(Icons.arrow_drop_down_circle_outlined, size: 20),
                      underline: Container(),
                      onChanged: (val) {
                        if (val != null) {
                          _updateProjectStatus(project, val);
                        }
                      },
                      items: const [
                        DropdownMenuItem(value: 'Pending', child: Text('Beklemede')),
                        DropdownMenuItem(value: 'Active', child: Text('Aktif')),
                        DropdownMenuItem(value: 'Completed', child: Text('Tamamlandı')),
                      ],
                    ),
                  ],
                ),
                if (project.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(project.description, style: theme.textTheme.bodyMedium),
                ],
                const Divider(height: 32),
                Row(
                  children: [
                    const Icon(Icons.person_outline_rounded, size: 18, color: Colors.indigo),
                    const SizedBox(width: 8),
                    Text('Müşteri:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => context.push('/client-details/${project.clientId}'),
                      child: Text(
                        project.clientName,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.monetization_on_outlined, size: 18, color: Colors.green),
                        const SizedBox(width: 8),
                        Text('Bütçe:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(width: 6),
                        Text(_formatCurrency(project.budget), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined, size: 18, color: Colors.orange),
                        const SizedBox(width: 8),
                        Text('Teslim:', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(width: 6),
                        Text(_formatDate(project.deadline), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        final tabsSection = Scaffold(
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: TabBar(
              controller: _tabController,
              labelColor: theme.colorScheme.primary,
              unselectedLabelColor: Colors.grey,
              tabs: const [
                Tab(icon: Icon(Icons.checklist_rounded, size: 18), text: 'Görevler'),
                Tab(icon: Icon(Icons.payments_outlined, size: 18), text: 'Ödemeler'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              // Tasks tab
              tasksAsync.when(
                data: (tasks) {
                  if (tasks.isEmpty) {
                    return EmptyState(
                      icon: Icons.checklist_rounded,
                      title: 'Görev Bulunmuyor',
                      subtitle: 'Bu projede yapılması gereken işleri ekleyin.',
                      buttonText: 'Görev Ekle',
                      onButtonPressed: () => _showAddEditTaskDialog(project),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: tasks.length,
                    separatorBuilder: (c, i) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      return Card(
                        child: ListTile(
                          title: Text(task.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            'Bitiş: ${_formatDate(task.dueDate)} • Öncelik: ${_getPriorityLabel(task.priority)}',
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _getPriorityColor(task.priority).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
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
                              const SizedBox(width: 6),
                              PopupMenuButton<String>(
                                onSelected: (val) {
                                  if (val == 'edit') {
                                    _showAddEditTaskDialog(project, task);
                                  } else if (val == 'delete') {
                                    _deleteTask(task.id);
                                  }
                                },
                                itemBuilder: (c) => [
                                  const PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                                  const PopupMenuItem(value: 'delete', child: Text('Sil', style: TextStyle(color: Colors.red))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Hata: $e'),
              ),

              // Payments tab
              paymentsAsync.when(
                data: (payments) {
                  if (payments.isEmpty) {
                    return EmptyState(
                      icon: Icons.payments_outlined,
                      title: 'Ödeme Planı Yok',
                      subtitle: 'Hakedişleri veya avans ödemelerini buraya planlayın.',
                      buttonText: 'Ödeme Ekle',
                      onButtonPressed: () => _showAddEditPaymentDialog(project),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: payments.length,
                    separatorBuilder: (c, i) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final payment = payments[index];
                      return Card(
                        child: ListTile(
                          title: Text(_formatCurrency(payment.amount), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            payment.status == 'Paid' && payment.paymentDate != null
                                ? 'Ödeme Tarihi: ${_formatDate(payment.paymentDate!)}'
                                : 'Vade Tarihi: ${_formatDate(payment.dueDate)}',
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _getPaymentStatusColor(payment.status).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _getPaymentStatusLabel(payment.status),
                                  style: TextStyle(
                                    color: _getPaymentStatusColor(payment.status),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              PopupMenuButton<String>(
                                onSelected: (val) {
                                  if (val == 'edit') {
                                    _showAddEditPaymentDialog(project, payment);
                                  } else if (val == 'delete') {
                                    _deletePayment(payment.id);
                                  }
                                },
                                itemBuilder: (c) => [
                                  const PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                                  const PopupMenuItem(value: 'delete', child: Text('Sil', style: TextStyle(color: Colors.red))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Hata: $e'),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.small(
            onPressed: () {
              if (_tabController.index == 0) {
                _showAddEditTaskDialog(project);
              } else {
                _showAddEditPaymentDialog(project);
              }
            },
            child: const Icon(Icons.add),
          ),
        );

        return Scaffold(
          appBar: AppBar(
            title: const Text('Proje Detayları'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => context.pop(),
            ),
          ),
          body: isTablet
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: SingleChildScrollView(child: projectHeader),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: tabsSection,
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: projectHeader,
                    ),
                    Expanded(
                      child: tabsSection,
                    ),
                  ],
                ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Yükleme hatası: $e'))),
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

  Color _getPaymentStatusColor(String status) {
    switch (status) {
      case 'Paid':
        return Colors.green;
      case 'Pending':
        return Colors.orange;
      case 'Overdue':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getPaymentStatusLabel(String status) {
    switch (status) {
      case 'Paid':
        return 'Ödendi';
      case 'Pending':
        return 'Bekliyor';
      case 'Overdue':
        return 'Gecikti';
      default:
        return status;
    }
  }
}
