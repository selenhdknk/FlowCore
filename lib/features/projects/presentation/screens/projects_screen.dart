import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/stream_providers.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/utils/validators.dart';
import '../../../../models/project_model.dart';
import '../../../../repositories/providers.dart';

class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _formatCurrency(double value) {
    final formatter = NumberFormat.currency(
      locale: 'tr_TR',
      symbol: '₺',
      decimalDigits: 0,
    );
    return formatter.format(value);
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy', 'tr_TR').format(date);
  }

  void _showAddEditProjectDialog([ProjectModel? project]) {
    final isEdit = project != null;
    final nameController = TextEditingController(text: project?.name);
    final descriptionController = TextEditingController(
      text: project?.description,
    );
    final budgetController = TextEditingController(
      text: project?.budget.toString(),
    );
    DateTime selectedDeadline =
        project?.deadline ?? DateTime.now().add(const Duration(days: 30));
    String? selectedClientId = project?.clientId;
    String selectedStatus = project?.status ?? 'Pending';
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
            final clientsAsync = ref.watch(clientsStreamProvider);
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
                            isEdit ? 'Projeyi Düzenle' : 'Yeni Proje Oluştur',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: nameController,
                        labelText: 'Proje Adı',
                        prefixIcon: Icons.work_outline_rounded,
                        validator: (v) => Validators.required(v, 'Proje Adı'),
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: descriptionController,
                        labelText: 'Proje Açıklaması',
                        prefixIcon: Icons.description_outlined,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),

                      // Client Dropdown Selector
                      clientsAsync.when(
                        data: (clients) {
                          if (clients.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8.0),
                              child: Text(
                                'Proje oluşturmak için önce bir müşteri eklemelisiniz!',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          }

                          // If current selection is not in list, pick the first one
                          if (selectedClientId == null ||
                              !clients.any((c) => c.id == selectedClientId)) {
                            selectedClientId = clients.first.id;
                          }

                          return DropdownButtonFormField<String>(
                            value: selectedClientId,
                            decoration: InputDecoration(
                              labelText: 'İlişkili Müşteri',
                              prefixIcon: Icon(
                                Icons.person_outline_rounded,
                                color: theme.colorScheme.onSurface.withOpacity(
                                  0.6,
                                ),
                              ),
                            ),
                            items: clients.map((c) {
                              return DropdownMenuItem(
                                value: c.id,
                                child: Text('${c.name} (${c.companyName})'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              selectedClientId = val;
                            },
                          );
                        },
                        loading: () => const LinearProgressIndicator(),
                        error: (_, __) => const Text('Müşteriler yüklenemedi.'),
                      ),
                      const SizedBox(height: 12),

                      CustomTextField(
                        controller: budgetController,
                        labelText: 'Proje Bütçesi (₺)',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        prefixIcon: Icons.monetization_on_outlined,
                        validator: (v) {
                          final req = Validators.required(v, 'Bütçe');
                          if (req != null) return req;
                          if (double.tryParse(v!) == null) {
                            return 'Lütfen geçerli bir sayı girin.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Deadline Date Picker
                      StatefulBuilder(
                        builder: (context, setPickerState) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withOpacity(
                                  0.08,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.calendar_today_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            title: const Text('Teslim Tarihi'),
                            subtitle: Text(_formatDate(selectedDeadline)),
                            trailing: OutlinedButton(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDeadline,
                                  firstDate: DateTime.now().subtract(
                                    const Duration(days: 365),
                                  ),
                                  lastDate: DateTime.now().add(
                                    const Duration(days: 365 * 5),
                                  ),
                                );
                                if (picked != null) {
                                  setPickerState(() {
                                    selectedDeadline = picked;
                                  });
                                }
                              },
                              child: const Text('Tarih Seç'),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),

                      // Status Picker
                      DropdownButtonFormField<String>(
                        value: selectedStatus,
                        decoration: InputDecoration(
                          labelText: 'Proje Durumu',
                          prefixIcon: Icon(
                            Icons.info_outline_rounded,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Pending',
                            child: Text('Beklemede'),
                          ),
                          DropdownMenuItem(
                            value: 'Active',
                            child: Text('Aktif'),
                          ),
                          DropdownMenuItem(
                            value: 'Completed',
                            child: Text('Tamamlandı'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            selectedStatus = val;
                          }
                        },
                      ),
                      const SizedBox(height: 24),

                      ElevatedButton(
                        onPressed: () async {
                          if (formKey.currentState!.validate() &&
                              selectedClientId != null) {
                            // Find client name
                            final clients = clientsAsync.value ?? [];
                            final selectedClient = clients.firstWhere(
                              (c) => c.id == selectedClientId,
                            );

                            final newProject = ProjectModel(
                              id: project?.id ?? '',
                              name: nameController.text.trim(),
                              description: descriptionController.text.trim(),
                              clientId: selectedClientId!,
                              clientName: selectedClient.name,
                              budget: double.parse(budgetController.text),
                              deadline: selectedDeadline,
                              status: selectedStatus,
                            );

                            final repo = ref.read(projectRepositoryProvider);
                            try {
                              if (isEdit) {
                                await repo.updateProject(newProject);
                              } else {
                                await repo.addProject(newProject);
                              }
                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isEdit
                                          ? 'Proje güncellendi.'
                                          : 'Proje başarıyla oluşturuldu.',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Hata oluştu: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          }
                        },
                        child: Text(isEdit ? 'Kaydet' : 'Oluştur'),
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

  void _deleteProject(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Projeyi Sil'),
        content: const Text(
          'Bu projeyi silmek istediğinizden emin misiniz? Projeye bağlı görevler ve ödemeler silinmeyecektir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await ref.read(projectRepositoryProvider).deleteProject(id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Proje silindi.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectsStreamProvider);
    final isTablet = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: TabBar(
          controller: _tabController,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'Tümü'),
            Tab(text: 'Aktif'),
            Tab(text: 'Bekleyen'),
            Tab(text: 'Tamamlandı'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Box Section
          Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              top: 16.0,
              bottom: 8.0,
            ),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          hintText: 'Proje adı veya müşteri adı arayın...',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                        ),
                      ),
                    ),
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () => _searchController.clear(),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Project List based on current Tab and Search Query
          Expanded(
            child: projectsAsync.when(
              data: (projects) {
                // Filter by Tab
                List<ProjectModel> filtered = projects;
                if (_tabController.index == 1) {
                  filtered = projects
                      .where((p) => p.status == 'Active')
                      .toList();
                } else if (_tabController.index == 2) {
                  filtered = projects
                      .where((p) => p.status == 'Pending')
                      .toList();
                } else if (_tabController.index == 3) {
                  filtered = projects
                      .where((p) => p.status == 'Completed')
                      .toList();
                }

                // Filter by Search Query
                if (_searchQuery.isNotEmpty) {
                  filtered = filtered.where((p) {
                    return p.name.toLowerCase().contains(_searchQuery) ||
                        p.clientName.toLowerCase().contains(_searchQuery);
                  }).toList();
                }

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.assignment_outlined,
                    title: _searchQuery.isEmpty
                        ? 'Proje Bulunmuyor'
                        : 'Proje Eşleşmedi',
                    subtitle: _searchQuery.isEmpty
                        ? 'İşleri organize etmek için yeni bir proje oluşturun.'
                        : 'Aramanızla eşleşen proje kaydı bulunamadı.',
                    buttonText: _searchQuery.isEmpty ? 'Proje Oluştur' : null,
                    onButtonPressed: _searchQuery.isEmpty
                        ? _showAddEditProjectDialog
                        : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    // Refreshes implicitly on Stream
                  },
                  child: isTablet
                      ? GridView.builder(
                          padding: const EdgeInsets.all(16.0),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: 1.9,
                              ),
                          itemCount: filtered.length,
                          itemBuilder: (context, idx) =>
                              _buildProjectCard(filtered[idx]),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 8.0,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (c, i) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, idx) =>
                              _buildProjectCard(filtered[idx]),
                        ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Yükleme hatası: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditProjectDialog(),
        tooltip: 'Proje Ekle',
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildProjectCard(ProjectModel project) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/project-details/${project.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          project.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.person_pin_rounded,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                project.clientName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showAddEditProjectDialog(project);
                      } else if (val == 'delete') {
                        _deleteProject(project.id);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 20),
                            SizedBox(width: 8),
                            Text('Düzenle'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              color: theme.colorScheme.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text('Sil', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (project.description.isNotEmpty) ...[
                Text(
                  project.description,
                  style: theme.textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
              ],
              const Divider(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bütçe', style: theme.textTheme.bodySmall),
                      Text(
                        _formatCurrency(project.budget),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Teslim Tarihi', style: theme.textTheme.bodySmall),
                      Text(
                        _formatDate(project.deadline),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(project.status).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getStatusLabel(project.status),
                      style: TextStyle(
                        color: _getStatusColor(project.status),
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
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

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Active':
        return Colors.indigo;
      case 'Pending':
        return Colors.orange;
      case 'Completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'Active':
        return 'Aktif';
      case 'Pending':
        return 'Beklemede';
      case 'Completed':
        return 'Tamamlandı';
      default:
        return status;
    }
  }
}
