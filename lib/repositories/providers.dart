import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_repository.dart';
import 'client_repository.dart';
import 'project_repository.dart';
import 'task_repository.dart';
import 'payment_repository.dart';
import 'mock_repositories.dart';
import '../core/services/firebase_service.dart';

// Toggle this provider to true when Firebase is fully configured.
// It can also be toggled dynamically in the profile/settings page.
final useFirebaseProvider = StateProvider<bool>((ref) => FirebaseService.isFirebaseInitialized);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final useFirebase = ref.watch(useFirebaseProvider);
  if (useFirebase) {
    return FirebaseAuthRepository();
  } else {
    return MockAuthRepository();
  }
});

final clientRepositoryProvider = Provider<ClientRepository>((ref) {
  final useFirebase = ref.watch(useFirebaseProvider);
  if (useFirebase) {
    return FirestoreClientRepository();
  } else {
    return MockClientRepository();
  }
});

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  final useFirebase = ref.watch(useFirebaseProvider);
  if (useFirebase) {
    return FirestoreProjectRepository();
  } else {
    return MockProjectRepository();
  }
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final useFirebase = ref.watch(useFirebaseProvider);
  if (useFirebase) {
    return FirestoreTaskRepository();
  } else {
    return MockTaskRepository();
  }
});

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  final useFirebase = ref.watch(useFirebaseProvider);
  if (useFirebase) {
    return FirestorePaymentRepository();
  } else {
    return MockPaymentRepository();
  }
});
final authStateChangesProvider = StreamProvider<User?>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  return authRepo.authStateChanges;
});
