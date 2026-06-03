import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/stream_providers.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/utils/validators.dart';
import '../../../../models/payment_model.dart';
import '../../../../models/client_model.dart';
import '../../../../models/project_model.dart';
import '../../../../repositories/providers.dart';

class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> with SingleTickerProviderStateMixin {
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
    final formatter = NumberFormat.currency(locale: 'tr_TR', symbol: '₺', decimalDigits: 0);
    return formatter.format(value);
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy', 'tr_TR').format(date);
  }

  void _showAddEditPaymentDialog([PaymentModel? payment]) {
    final isEdit = payment != null;
    final amountController = TextEditingController(text: payment?.amount.toString());
    String? selectedClientId = payment?.clientId;
    String? selectedProjectId = payment?.projectId;
    String selectedStatus = payment?.status ?? 'Pending';
    DateTime selectedDueDate = payment?.dueDate ?? DateTime.now().add(const Duration(days: 15));
    DateTime? selectedPaymentDate = payment?.paymentDate;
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
            final projectsAsync = ref.watch(projectsStreamProvider);

            final clients = clientsAsync.value ?? [];
            final projects = projectsAsync.value ?? [];

            // Filter projects depending on the selected client (UX boost!)
            final clientProjects = selectedClientId != null
                ? projects.where((p) => p.clientId == selectedClientId).toList()
                : projects;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: StatefulBuilder(
                builder: (context, setModalState) {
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

                          // Client Selector
                          DropdownButtonFormField<String>(
                            value: selectedClientId,
                            decoration: InputDecoration(
                              labelText: 'Müşteri Seçin',
                              prefixIcon: Icon(Icons.person_outline_rounded, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                            ),
                            items: clients.map((c) {
                              return DropdownMenuItem(
                                value: c.id,
                                child: Text(c.name),
                              );
                            }).toList(),
                            onChanged: isEdit ? null : (val) {
                              setModalState(() {
                                selectedClientId = val;
                                // Reset project when client changes
                                selectedProjectId = null;
                              });
                            },
                            validator: (v) => v == null ? 'Lütfen bir müşteri seçin' : null,
                          ),
                          const SizedBox(height: 12),

                          // Project Selector (filtered by Client)
                          DropdownButtonFormField<String>(
                            value: selectedProjectId,
                            decoration: InputDecoration(
                              labelText: 'Proje Seçin',
                              prefixIcon: Icon(Icons.assignment_outlined, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                            ),
                            items: clientProjects.map((p) {
                              return DropdownMenuItem(
                                value: p.id,
                                child: Text(p.name),
                              );
                            }).toList(),
                            onChanged: isEdit ? null : (val) {
                              setModalState(() {
                                selectedProjectId = val;
                              });
                            },
                            validator: (v) => v == null ? 'Lütfen bir proje seçin' : null,
                          ),
                          const SizedBox(height: 12),

                          CustomTextField(
                            controller: amountController,
                            labelText: 'Tutar (₺)',
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            prefixIcon: Icons.monetization_on_outlined,
                            validator: (v) {
                              final req = Validators.required(v, 'Tutar');
                              if (req != null) return req;
                              if (double.tryParse(v!) == null) {
                                return 'Lütfen geçerli tutar girin.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),

                          // Status Selection
                          DropdownButtonFormField<String>(
                            value: selectedStatus,
                            decoration: InputDecoration(
                              labelText: 'Ödeme Durumu',
                              prefixIcon: Icon(Icons.info_outline_rounded, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'Pending', child: Text('Bekliyor')),
                              DropdownMenuItem(value: 'Paid', child: Text('Ödendi')),
                              DropdownMenuItem(value: 'Overdue', child: Text('Gecikti')),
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

                          // Due Date Selector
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
                            title: const Text('Vade Tarihi'),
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
                                  setModalState(() {
                                    selectedDueDate = picked;
                                  });
                                }
                              },
                              child: const Text('Seç'),
                            ),
                          ),

                          // Payment Date Selector if status is Paid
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
                                child: const Icon(Icons.check_circle, color: Colors.green),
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
                                    setModalState(() {
                                      selectedPaymentDate = picked;
                                    });
                                  }
                                },
                                child: const Text('Seç'),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),

                          ElevatedButton(
                            onPressed: () async {
                              if (formKey.currentState!.validate() && selectedClientId != null && selectedProjectId != null) {
                                final client = clients.firstWhere((c) => c.id == selectedClientId);
                                final proj = projects.firstWhere((p) => p.id == selectedProjectId);

                                final newPayment = PaymentModel(
                                  id: payment?.id ?? '',
                                  clientId: selectedClientId!,
                                  clientName: client.name,
                                  projectId: selectedProjectId!,
                                  projectName: proj.name,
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
                                        content: Text(isEdit ? 'Ödeme kaydı güncellendi.' : 'Ödeme kaydı başarıyla eklendi.'),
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

  void _deletePayment(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ödemeyi Sil'),
        content: const Text('Bu ödeme kaydını silmek istediğinizden emin misiniz?'),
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
      try {
        await ref.read(paymentRepositoryProvider).deletePayment(id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Ödeme kaydı silindi.'), backgroundColor: Colors.green),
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
    final paymentsAsync = ref.watch(paymentsStreamProvider);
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
            Tab(text: 'Ödenen'),
            Tab(text: 'Bekleyen'),
            Tab(text: 'Gecikmiş'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Box Section
          Padding(
            padding: const EdgeInsets.all(16.0),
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
                          hintText: 'Müşteri veya proje adına göre arayın...',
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

          // Payments List/Grid
          Expanded(
            child: paymentsAsync.when(
              data: (payments) {
                // Filter by Status Tab
                List<PaymentModel> filtered = payments;
                if (_tabController.index == 1) {
                  filtered = payments.where((p) => p.status == 'Paid').toList();
                } else if (_tabController.index == 2) {
                  filtered = payments.where((p) => p.status == 'Pending').toList();
                } else if (_tabController.index == 3) {
                  filtered = payments.where((p) => p.status == 'Overdue').toList();
                }

                // Filter by Search Query
                if (_searchQuery.isNotEmpty) {
                  filtered = filtered.where((p) {
                    return p.clientName.toLowerCase().contains(_searchQuery) ||
                        p.projectName.toLowerCase().contains(_searchQuery);
                  }).toList();
                }

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.payments_outlined,
                    title: _searchQuery.isEmpty ? 'Ödeme Kaydı Bulunmuyor' : 'Sonuç Bulunamadı',
                    subtitle: _searchQuery.isEmpty
                        ? 'Finansal takibinizi başlatmak için bir ödeme planı ekleyin.'
                        : 'Aramanızla eşleşen ödeme kaydı bulunamadı.',
                    buttonText: _searchQuery.isEmpty ? 'Ödeme Ekle' : null,
                    onButtonPressed: _searchQuery.isEmpty ? _showAddEditPaymentDialog : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    // Refreshes implicitly on Stream
                  },
                  child: isTablet
                      ? GridView.builder(
                          padding: const EdgeInsets.all(16.0),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 2.2,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (context, idx) => _buildPaymentCard(filtered[idx]),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          itemCount: filtered.length,
                          separatorBuilder: (c, i) => const SizedBox(height: 10),
                          itemBuilder: (context, idx) => _buildPaymentCard(filtered[idx]),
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
        onPressed: () => _showAddEditPaymentDialog(),
        tooltip: 'Ödeme Ekle',
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildPaymentCard(PaymentModel payment) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _formatCurrency(payment.amount),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                      fontSize: 18,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'edit') {
                      _showAddEditPaymentDialog(payment);
                    } else if (val == 'delete') {
                      _deletePayment(payment.id);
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
                          Icon(Icons.delete_outline_rounded, color: theme.colorScheme.error, size: 20),
                          const SizedBox(width: 8),
                          Text('Sil', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.person_outline_rounded, size: 14, color: theme.textTheme.bodySmall?.color),
                const SizedBox(width: 6),
                Text(
                  'Müşteri: ',
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                Expanded(
                  child: Text(
                    payment.clientName,
                    style: theme.textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.assignment_outlined, size: 14, color: theme.textTheme.bodySmall?.color),
                const SizedBox(width: 6),
                Text(
                  'Proje: ',
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                Expanded(
                  child: Text(
                    payment.projectName,
                    style: theme.textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      payment.status == 'Paid' ? 'Ödeme Tarihi' : 'Vade Tarihi',
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                    ),
                    Text(
                      payment.status == 'Paid' && payment.paymentDate != null
                          ? _formatDate(payment.paymentDate!)
                          : _formatDate(payment.dueDate),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor(payment.status).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _getStatusLabel(payment.status),
                    style: TextStyle(
                      color: _getStatusColor(payment.status),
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
    );
  }

  Color _getStatusColor(String status) {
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

  String _getStatusLabel(String status) {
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
