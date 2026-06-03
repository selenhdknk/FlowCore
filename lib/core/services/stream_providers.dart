import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/client_model.dart';
import '../../models/project_model.dart';
import '../../models/task_model.dart';
import '../../models/payment_model.dart';
import '../../repositories/providers.dart';

final clientsStreamProvider = StreamProvider<List<ClientModel>>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return const Stream.empty();
  
  final clientRepo = ref.watch(clientRepositoryProvider);
  return clientRepo.getClientsStream();
});

final projectsStreamProvider = StreamProvider<List<ProjectModel>>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return const Stream.empty();
  
  final projectRepo = ref.watch(projectRepositoryProvider);
  return projectRepo.getProjectsStream();
});

final tasksStreamProvider = StreamProvider<List<TaskModel>>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return const Stream.empty();
  
  final taskRepo = ref.watch(taskRepositoryProvider);
  return taskRepo.getTasksStream();
});

final paymentsStreamProvider = StreamProvider<List<PaymentModel>>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return const Stream.empty();
  
  final paymentRepo = ref.watch(paymentRepositoryProvider);
  return paymentRepo.getPaymentsStream();
});

// Helper provider for associated projects
final clientProjectsStreamProvider = StreamProvider.family<List<ProjectModel>, String>((ref, clientId) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return const Stream.empty();
  
  final projectRepo = ref.watch(projectRepositoryProvider);
  return projectRepo.getProjectsForClientStream(clientId);
});

// Helper provider for associated tasks
final projectTasksStreamProvider = StreamProvider.family<List<TaskModel>, String>((ref, projectId) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return const Stream.empty();
  
  final taskRepo = ref.watch(taskRepositoryProvider);
  return taskRepo.getTasksForProjectStream(projectId);
});

// Helper provider for associated payments
final projectPaymentsStreamProvider = StreamProvider.family<List<PaymentModel>, String>((ref, projectId) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return const Stream.empty();
  
  final paymentRepo = ref.watch(paymentRepositoryProvider);
  return paymentRepo.getPaymentsForProjectStream(projectId);
});
