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

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'Tümü'; // 'Tümü', 'Active', 'Pending', 'Completed'

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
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
    final nameController = TextEditingController(text: project?.name ?? '');
    final descriptionController = TextEditingController(
      text: project?.description ?? '',
    );
    final budgetController = TextEditingController(
      text: project != null ? project.budget.toString() : '',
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
      builder: (sheetContext) {
        return Consumer(
          builder: (consumerCtx, ref, child) {
            final clientsAsync = ref.watch(clientsStreamProvider);
            final clients = clientsAsync.value ?? [];

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(consumerCtx).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: StatefulBuilder(
                builder: (sbContext, setModalState) {
                  if (clients.isNotEmpty &&
                      (selectedClientId == null ||
                          !clients.any((c) => c.id == selectedClientId))) {
                    selectedClientId = clients.first.id;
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
                                isEdit ? 'Projeyi Düzenle' : 'Yeni Proje Oluştur',
                                style: Theme.of(sbContext).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => Navigator.pop(sbContext),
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
                          if (clients.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: clientsAsync.isLoading
                                  ? const Center(child: CircularProgressIndicator())
                                  : const Text(
                                      'Proje oluşturmak için önce bir müşteri eklemelisiniz!',
                                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                                    ),
                            )
                          else
                            DropdownButtonFormField<String>(
                              value: selectedClientId,
                              decoration: const InputDecoration(
                                labelText: 'İlişkili Müşteri',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                              items: clients.map((c) {
                                return DropdownMenuItem(
                                  value: c.id,
                                  child: Text('${c.name} (${c.companyName})'),
                                );
                              }).toList(),
                              onChanged: (val) {
                                setModalState(() {
                                  selectedClientId = val;
                                });
                              },
                            ),
                          const SizedBox(height: 12),
                          CustomTextField(
                            controller: budgetController,
                            labelText: 'Proje Bütçesi (₺)',
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: sbContext,
                                initialDate: selectedDeadline,
                                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                                lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                              );
                              if (picked != null) {
                                setModalState(() {
                                  selectedDeadline = picked;
                                });
                              }
                            },
                            icon: const Icon(Icons.calendar_today_rounded),
                            label: Text('Teslim Tarihi: ${_formatDate(selectedDeadline)}'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              alignment: Alignment.centerLeft,
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            value: selectedStatus,
                            decoration: const InputDecoration(
                              labelText: 'Proje Durumu',
                              prefixIcon: Icon(Icons.info_outline_rounded),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'Pending', child: Text('Beklemede')),
                              DropdownMenuItem(value: 'Active', child: Text('Aktif')),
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
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () async {
                              if (formKey.currentState!.validate() && selectedClientId != null) {
                                final selectedClient = clients.firstWhere((c) => c.id == selectedClientId);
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
                                  if (sbContext.mounted) {
                                    Navigator.pop(sbContext);
                                    ScaffoldMessenger.of(sbContext).showSnackBar(
                                      SnackBar(
                                        content: Text(isEdit ? 'Proje güncellendi.' : 'Proje başarıyla oluşturuldu.'),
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
                            child: Text(isEdit ? 'Kaydet' : 'Oluştur'),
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
            const SnackBar(content: Text('Proje silindi.'), backgroundColor: Colors.green),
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
      body: Column(
        children: [
          // Filter Chips Section
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0),
            child: Row(
              children: [
                _buildFilterChip('Tümü'),
                const SizedBox(width: 8),
                _buildFilterChip('Active', label: 'Aktif'),
                const SizedBox(width: 8),
                _buildFilterChip('Pending', label: 'Bekleyen'),
                const SizedBox(width: 8),
                _buildFilterChip('Completed', label: 'Tamamlandı'),
              ],
            ),
          ),

          // Search Box Section
          Padding(
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 8.0, bottom: 8.0),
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

          // Project List
          Expanded(
            child: projectsAsync.when(
              data: (projects) {
                // Apply Filter
                List<ProjectModel> filtered = projects;
                if (_selectedFilter != 'Tümü') {
                  filtered = projects.where((p) => p.status == _selectedFilter).toList();
                }

                // Apply Search
                if (_searchQuery.isNotEmpty) {
                  filtered = filtered.where((p) {
                    return p.name.toLowerCase().contains(_searchQuery) ||
                        p.clientName.toLowerCase().contains(_searchQuery);
                  }).toList();
                }

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.assignment_outlined,
                    title: _searchQuery.isEmpty ? 'Proje Bulunmuyor' : 'Proje Eşleşmedi',
                    subtitle: _searchQuery.isEmpty
                        ? 'İşleri organize etmek için yeni bir proje oluşturun.'
                        : 'Aramanızla eşleşen proje kaydı bulunamadı.',
                    buttonText: _searchQuery.isEmpty ? 'Proje Oluştur' : null,
                    onButtonPressed: _searchQuery.isEmpty ? _showAddEditProjectDialog : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {},
                  child: isTablet
                      ? GridView.builder(
                          padding: const EdgeInsets.all(16.0),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 1.9,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (context, idx) => _buildProjectCard(filtered[idx]),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          itemCount: filtered.length,
                          separatorBuilder: (c, i) => const SizedBox(height: 10),
                          itemBuilder: (context, idx) => _buildProjectCard(filtered[idx]),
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
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.person_pin_rounded, size: 16, color: theme.colorScheme.primary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                project.clientName,
                                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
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
                            Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                            SizedBox(width: 8),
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
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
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
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(project.status).withValues(alpha: 0.12),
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
