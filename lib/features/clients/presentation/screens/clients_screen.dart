import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/stream_providers.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/utils/validators.dart';
import '../../../../models/client_model.dart';
import '../../../../repositories/providers.dart';

class ClientsScreen extends ConsumerStatefulWidget {
  const ClientsScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends ConsumerState<ClientsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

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

  void _showAddEditClientDialog([ClientModel? client]) {
    final isEdit = client != null;
    final nameController = TextEditingController(text: client?.name);
    final companyController = TextEditingController(text: client?.companyName);
    final emailController = TextEditingController(text: client?.email);
    final phoneController = TextEditingController(text: client?.phone);
    final notesController = TextEditingController(text: client?.notes);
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
                        isEdit ? 'Müşteriyi Düzenle' : 'Yeni Müşteri Ekle',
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
                    controller: nameController,
                    labelText: 'Ad Soyad',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) => Validators.required(v, 'Ad Soyad'),
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: companyController,
                    labelText: 'Şirket Adı',
                    prefixIcon: Icons.business_outlined,
                    validator: (v) => Validators.required(v, 'Şirket Adı'),
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: emailController,
                    labelText: 'E-posta Adresi',
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: phoneController,
                    labelText: 'Telefon Numarası',
                    keyboardType: TextInputType.phone,
                    prefixIcon: Icons.phone_outlined,
                    validator: Validators.phone,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: notesController,
                    labelText: 'Notlar',
                    maxLines: 3,
                    prefixIcon: Icons.note_alt_outlined,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () async {
                      if (formKey.currentState!.validate()) {
                        final newClient = ClientModel(
                          id: client?.id ?? '',
                          name: nameController.text.trim(),
                          companyName: companyController.text.trim(),
                          email: emailController.text.trim(),
                          phone: phoneController.text.trim(),
                          notes: notesController.text.trim(),
                          createdAt: client?.createdAt ?? DateTime.now(),
                        );

                        final repo = ref.read(clientRepositoryProvider);
                        try {
                          if (isEdit) {
                            await repo.updateClient(newClient);
                          } else {
                            await repo.addClient(newClient);
                          }
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isEdit ? 'Müşteri güncellendi.' : 'Müşteri başarıyla eklendi.'),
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

  void _deleteClient(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Müşteriyi Sil'),
        content: const Text(
          'Bu müşteriyi silmek istediğinizden emin misiniz? Bu müşteriye ait ilişkili projeler silinmeyecektir.',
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
        await ref.read(clientRepositoryProvider).deleteClient(id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Müşteri silindi.'), backgroundColor: Colors.green),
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
    final clientsAsync = ref.watch(clientsStreamProvider);
    final width = MediaQuery.of(context).size.width;
    final isTablet = width > 600;

    return Scaffold(
      body: Column(
        children: [
          // Search Bar Section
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
                          hintText: 'Müşteri veya şirket adı arayın...',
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

          // Clients List/Grid
          Expanded(
            child: clientsAsync.when(
              data: (clients) {
                final filtered = clients.where((c) {
                  return c.name.toLowerCase().contains(_searchQuery) ||
                      c.companyName.toLowerCase().contains(_searchQuery);
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.people_outline_rounded,
                    title: _searchQuery.isEmpty ? 'Müşteri Bulunmuyor' : 'Sonuç Bulunamadı',
                    subtitle: _searchQuery.isEmpty
                        ? 'İş akışınızı başlatmak için ilk müşterinizi ekleyin.'
                        : 'Aramanızla eşleşen müşteri bulunamadı.',
                    buttonText: _searchQuery.isEmpty ? 'Müşteri Ekle' : null,
                    onButtonPressed: _searchQuery.isEmpty ? _showAddEditClientDialog : null,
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
                          itemBuilder: (context, idx) => _buildClientCard(filtered[idx]),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          itemCount: filtered.length,
                          separatorBuilder: (c, i) => const SizedBox(height: 10),
                          itemBuilder: (context, idx) => _buildClientCard(filtered[idx]),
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
        onPressed: () => _showAddEditClientDialog(),
        tooltip: 'Müşteri Ekle',
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildClientCard(ClientModel client) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/client-details/${client.id}'),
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
                          client.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          client.companyName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showAddEditClientDialog(client);
                      } else if (val == 'delete') {
                        _deleteClient(client.id);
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
              const SizedBox(height: 12),
              const Divider(height: 16),
              Row(
                children: [
                  Icon(Icons.email_outlined, size: 16, color: theme.textTheme.bodySmall?.color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      client.email,
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.phone_outlined, size: 16, color: theme.textTheme.bodySmall?.color),
                  const SizedBox(width: 6),
                  Text(
                    client.phone,
                    style: theme.textTheme.bodySmall,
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
