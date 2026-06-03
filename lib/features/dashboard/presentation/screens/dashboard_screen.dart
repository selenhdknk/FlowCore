import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/stream_providers.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../../../models/project_model.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  String _formatCurrency(double value) {
    final formatter = NumberFormat.currency(locale: 'tr_TR', symbol: '₺', decimalDigits: 0);
    return formatter.format(value);
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy', 'tr_TR').format(date);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final userState = ref.watch(authViewModelProvider);
    final clientsAsync = ref.watch(clientsStreamProvider);
    final projectsAsync = ref.watch(projectsStreamProvider);
    final paymentsAsync = ref.watch(paymentsStreamProvider);
    final tasksAsync = ref.watch(tasksStreamProvider);

    final width = MediaQuery.of(context).size.width;
    final isTablet = width > 600;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          // Streams refresh automatically on Firestore, but we can trigger a profile reload
          await ref.read(authViewModelProvider.notifier).refreshProfile();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Welcome Header
              Text(
                'Merhaba, ${userState.userModel?.name ?? 'Freelancer'} 👋',
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'İşte bugünkü iş akışınız ve özet raporunuz.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),

              // KPI Metric Cards Row/Grid
              projectsAsync.when(
                data: (projects) {
                  final totalClients = clientsAsync.value?.length ?? 0;
                  final activeProjects = projects.where((p) => p.status == 'Active').length;
                  final completedProjects = projects.where((p) => p.status == 'Completed').length;
                  
                  final pendingPaymentsSum = paymentsAsync.value
                      ?.where((p) => p.status == 'Pending' || p.status == 'Overdue')
                      .map((p) => p.amount)
                      .fold(0.0, (prev, amt) => prev + amt) ?? 0.0;

                  return isTablet
                      ? Row(
                          children: [
                            Expanded(child: _buildMetricCard(context, 'Müşteriler', totalClients.toString(), Icons.people, Colors.blue)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildMetricCard(context, 'Aktif Projeler', activeProjects.toString(), Icons.work, Colors.indigo)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildMetricCard(context, 'Tamamlanan', completedProjects.toString(), Icons.check_circle, Colors.green)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildMetricCard(context, 'Bekleyen Ödeme', _formatCurrency(pendingPaymentsSum), Icons.payments, Colors.amber)),
                          ],
                        )
                      : GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          childAspectRatio: 1.35,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          children: [
                            _buildMetricCard(context, 'Müşteriler', totalClients.toString(), Icons.people, Colors.blue),
                            _buildMetricCard(context, 'Aktif Projeler', activeProjects.toString(), Icons.work, Colors.indigo),
                            _buildMetricCard(context, 'Tamamlanan', completedProjects.toString(), Icons.check_circle, Colors.green),
                            _buildMetricCard(context, 'Bekleyen Ödeme', _formatCurrency(pendingPaymentsSum), Icons.payments, Colors.amber),
                          ],
                        );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Hata: $e'),
              ),
              const SizedBox(height: 28),

              // Recent Projects and Upcoming Deadlines Row/Column
              isTablet
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: _buildRecentProjectsSection(context, projectsAsync),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          flex: 2,
                          child: _buildDeadlinesSection(context, projectsAsync),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildRecentProjectsSection(context, projectsAsync),
                        const SizedBox(height: 24),
                        _buildDeadlinesSection(context, projectsAsync),
                      ],
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(BuildContext context, String title, String value, IconData icon, Color color) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentProjectsSection(BuildContext context, AsyncValue<List<ProjectModel>> projectsAsync) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Son Projeler', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () => context.go('/projects'),
              child: const Text('Tümünü Gör'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        projectsAsync.when(
          data: (projects) {
            if (projects.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Center(
                    child: Text('Henüz proje bulunmuyor.', style: theme.textTheme.bodyMedium),
                  ),
                ),
              );
            }
            final recent = projects.take(3).toList();
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recent.length,
              separatorBuilder: (c, i) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final project = recent[index];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    title: Text(project.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        'Müşteri: ${project.clientName} • Bütçe: ${_formatCurrency(project.budget)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                    onTap: () => context.push('/project-details/${project.id}'),
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Hata: $e'),
        ),
      ],
    );
  }

  Widget _buildDeadlinesSection(BuildContext context, AsyncValue<List<ProjectModel>> projectsAsync) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Yaklaşan Teslimler', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 38), // placeholder to align top header alignment with "Tümünü Gör" height
          ],
        ),
        const SizedBox(height: 8),
        projectsAsync.when(
          data: (projects) {
            final upcoming = projects
                .where((p) => p.status != 'Completed')
                .toList()
              ..sort((a, b) => a.deadline.compareTo(b.deadline));

            if (upcoming.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Center(
                    child: Text('Yaklaşan teslim tarihi yok.', style: theme.textTheme.bodyMedium),
                  ),
                ),
              );
            }

            final items = upcoming.take(3).toList();
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (c, i) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final project = items[index];
                final isOverdue = project.deadline.isBefore(DateTime.now());
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: (isOverdue ? Colors.red : Colors.orange).withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isOverdue ? Icons.warning_amber_rounded : Icons.alarm,
                            color: isOverdue ? Colors.red : Colors.orange,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                project.name,
                                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isOverdue 
                                    ? 'Süresi Geçti: ${_formatDate(project.deadline)}'
                                    : 'Teslim: ${_formatDate(project.deadline)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isOverdue ? Colors.red : theme.textTheme.bodySmall?.color,
                                  fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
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
