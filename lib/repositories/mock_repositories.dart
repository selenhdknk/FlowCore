import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../models/client_model.dart';
import '../models/project_model.dart';
import '../models/task_model.dart';
import '../models/payment_model.dart';
import 'auth_repository.dart';
import 'client_repository.dart';
import 'project_repository.dart';
import 'task_repository.dart';
import 'payment_repository.dart';

// --- MOCK AUTH REPOSITORY ---
class MockAuthRepository implements AuthRepository {
  final _authStateController = StreamController<User?>.broadcast();
  UserModel? _currentUserDetails;
  bool _isLoggedIn = false;

  MockAuthRepository() {
    // Initial state: logged out
    _authStateController.add(null);
  }

  @override
  Stream<User?> get authStateChanges => _authStateController.stream;

  @override
  User? get currentUser => _isLoggedIn ? MockFirebaseUser() : null;

  @override
  Future<UserModel?> getUserDetails(String uid) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _currentUserDetails;
  }

  @override
  Future<UserModel> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (email.contains('error')) {
      throw Exception('Giriş başarısız: E-posta adresi veya şifre hatalı.');
    }
    
    _isLoggedIn = true;
    _currentUserDetails = UserModel(
      uid: 'mock_uid_123',
      name: 'Deneme Kullanıcı',
      email: email,
      phone: '05555555555',
    );
    _authStateController.add(MockFirebaseUser());
    return _currentUserDetails!;
  }

  @override
  Future<UserModel> register(String name, String email, String phone, String password) async {
    await Future.delayed(const Duration(milliseconds: 1000));
    _isLoggedIn = true;
    _currentUserDetails = UserModel(
      uid: 'mock_uid_123',
      name: name,
      email: email,
      phone: phone,
    );
    _authStateController.add(MockFirebaseUser());
    return _currentUserDetails!;
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _isLoggedIn = false;
    _currentUserDetails = null;
    _authStateController.add(null);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<void> updateProfile(UserModel user) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _currentUserDetails = user;
  }
}

class MockFirebaseUser implements User {
  @override
  String get uid => 'mock_uid_123';
  @override
  String? get email => 'deneme@flowcore.com';
  @override
  String? get displayName => 'Deneme Kullanıcı';
  
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// --- MOCK CLIENT REPOSITORY ---
class MockClientRepository implements ClientRepository {
  final List<ClientModel> _clients = [
    ClientModel(
      id: 'c1',
      name: 'Ahmet Yılmaz',
      companyName: 'Yılmaz Teknoloji A.Ş.',
      email: 'ahmet@yilmaztek.com',
      phone: '05321112233',
      notes: 'Web sitesi yenileme projesi için anlaşıldı.',
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
    ),
    ClientModel(
      id: 'c2',
      name: 'Elif Kaya',
      companyName: 'Kaya Mimarlık',
      email: 'elif@kayamimarlik.co',
      phone: '05432223344',
      notes: 'Sosyal medya yönetim hizmeti alıyor.',
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
    ClientModel(
      id: 'c3',
      name: 'Can Demir',
      companyName: 'Demir İnşaat',
      email: 'can@demirinsaat.com',
      phone: '05556667788',
      notes: 'Logo ve kurumsal kimlik tasarımı çalışması yapılacak.',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  final _controller = StreamController<List<ClientModel>>.broadcast();

  MockClientRepository() {
    _controller.add(List.from(_clients));
  }

  void _notify() {
    _controller.add(List.from(_clients));
  }

  @override
  Stream<List<ClientModel>> getClientsStream() {
    // Return a stream that emits initial values immediately
    Timer.run(_notify);
    return _controller.stream;
  }

  @override
  Future<List<ClientModel>> getClients() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.from(_clients);
  }

  @override
  Future<void> addClient(ClientModel client) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final newClient = client.copyWith(id: DateTime.now().millisecondsSinceEpoch.toString());
    _clients.insert(0, newClient);
    _notify();
  }

  @override
  Future<void> updateClient(ClientModel client) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _clients.indexWhere((c) => c.id == client.id);
    if (index != -1) {
      _clients[index] = client;
      _notify();
    }
  }

  @override
  Future<void> deleteClient(String id) async {
    await Future.delayed(const Duration(milliseconds: 400));
    _clients.removeWhere((c) => c.id == id);
    _notify();
  }
}

// --- MOCK PROJECT REPOSITORY ---
class MockProjectRepository implements ProjectRepository {
  final List<ProjectModel> _projects = [
    ProjectModel(
      id: 'p1',
      name: 'E-Ticaret Web Sitesi',
      description: 'Müşterinin fiziksel mağazasını dijitale taşıyacak WooCommerce tabanlı web sitesi geliştirme projesi.',
      clientId: 'c1',
      clientName: 'Ahmet Yılmaz',
      budget: 45000.0,
      deadline: DateTime.now().add(const Duration(days: 15)),
      status: 'Active',
    ),
    ProjectModel(
      id: 'p2',
      name: 'Mobil Uygulama Arayüz Tasarımı',
      description: 'Mimarlık ofisi için tasarlanacak iç mekan paylaşım uygulamasının UI/UX tasarımları Figma üzerinden teslim edilecek.',
      clientId: 'c2',
      clientName: 'Elif Kaya',
      budget: 25000.0,
      deadline: DateTime.now().add(const Duration(days: 8)),
      status: 'Active',
    ),
    ProjectModel(
      id: 'p3',
      name: 'Logo ve Kurumsal Kimlik',
      description: 'Yeni kurulacak inşaat şirketi için logo, kartvizit, antetli kağıt ve sosyal medya şablonlarının tasarımı.',
      clientId: 'c3',
      clientName: 'Can Demir',
      budget: 12000.0,
      deadline: DateTime.now().add(const Duration(days: 20)),
      status: 'Pending',
    ),
    ProjectModel(
      id: 'p4',
      name: 'Katalog Tasarımı',
      description: 'Yıllık ürün kataloğu tasarımı ve matbaaya hazırlık aşaması.',
      clientId: 'c2',
      clientName: 'Elif Kaya',
      budget: 8500.0,
      deadline: DateTime.now().subtract(const Duration(days: 2)),
      status: 'Completed',
    ),
  ];

  final _controller = StreamController<List<ProjectModel>>.broadcast();

  MockProjectRepository() {
    _controller.add(List.from(_projects));
  }

  void _notify() {
    _controller.add(List.from(_projects));
  }

  @override
  Stream<List<ProjectModel>> getProjectsStream() {
    Timer.run(_notify);
    return _controller.stream;
  }

  @override
  Future<List<ProjectModel>> getProjects() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.from(_projects);
  }

  @override
  Future<void> addProject(ProjectModel project) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final newProj = project.copyWith(id: DateTime.now().millisecondsSinceEpoch.toString());
    _projects.insert(0, newProj);
    _notify();
  }

  @override
  Future<void> updateProject(ProjectModel project) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _projects.indexWhere((p) => p.id == project.id);
    if (index != -1) {
      _projects[index] = project;
      _notify();
    }
  }

  @override
  Future<void> deleteProject(String id) async {
    await Future.delayed(const Duration(milliseconds: 400));
    _projects.removeWhere((p) => p.id == id);
    _notify();
  }

  @override
  Stream<List<ProjectModel>> getProjectsForClientStream(String clientId) {
    final controller = StreamController<List<ProjectModel>>.broadcast();
    void notifyClientProjects() {
      final filtered = _projects.where((p) => p.clientId == clientId).toList();
      controller.add(filtered);
    }
    Timer.run(notifyClientProjects);
    
    // Add updates from master list
    _controller.stream.listen((_) => notifyClientProjects());
    return controller.stream;
  }
}

// --- MOCK TASK REPOSITORY ---
class MockTaskRepository implements TaskRepository {
  final List<TaskModel> _tasks = [
    TaskModel(
      id: 't1',
      title: 'Veritabanı Şeması Tasarımı',
      description: 'Kullanıcı, ürün ve sipariş tablolarının ilişkisel tasarımı.',
      priority: 'High',
      status: 'Completed',
      dueDate: DateTime.now().subtract(const Duration(days: 3)),
      projectId: 'p1',
      projectName: 'E-Ticaret Web Sitesi',
    ),
    TaskModel(
      id: 't2',
      title: 'Ödeme Entegrasyonu Yapılması',
      description: 'iyzico API entegrasyonu ve test ödemelerinin yapılması.',
      priority: 'High',
      status: 'In Progress',
      dueDate: DateTime.now().add(const Duration(days: 5)),
      projectId: 'p1',
      projectName: 'E-Ticaret Web Sitesi',
    ),
    TaskModel(
      id: 't3',
      title: 'Giriş ve Kayıt Ekranları Kodlaması',
      description: 'Firebase Auth entegrasyonlu arayüz kodlaması.',
      priority: 'Medium',
      status: 'Todo',
      dueDate: DateTime.now().add(const Duration(days: 10)),
      projectId: 'p1',
      projectName: 'E-Ticaret Web Sitesi',
    ),
    TaskModel(
      id: 't4',
      title: 'Moodboard ve Renk Paleti Belirleme',
      description: 'Müşteriyle mimari tasarımların ruhunu yansıtacak renklerin netleştirilmesi.',
      priority: 'Low',
      status: 'Completed',
      dueDate: DateTime.now().subtract(const Duration(days: 1)),
      projectId: 'p2',
      projectName: 'Mobil Uygulama Arayüz Tasarımı',
    ),
    TaskModel(
      id: 't5',
      title: 'Anasayfa Wireframe Çizimi',
      description: 'Kullanıcı akışına uygun anasayfa taslak çizimlerinin yapılması.',
      priority: 'High',
      status: 'In Progress',
      dueDate: DateTime.now().add(const Duration(days: 2)),
      projectId: 'p2',
      projectName: 'Mobil Uygulama Arayüz Tasarımı',
    ),
    TaskModel(
      id: 't6',
      title: 'Profil ve Ayarlar Ekranları Tasarımı',
      description: 'Kullanıcı profil düzenleme ve karanlık mod ayarlarının çizilmesi.',
      priority: 'Medium',
      status: 'Todo',
      dueDate: DateTime.now().add(const Duration(days: 6)),
      projectId: 'p2',
      projectName: 'Mobil Uygulama Arayüz Tasarımı',
    ),
  ];

  final _controller = StreamController<List<TaskModel>>.broadcast();

  MockTaskRepository() {
    _controller.add(List.from(_tasks));
  }

  void _notify() {
    _controller.add(List.from(_tasks));
  }

  @override
  Stream<List<TaskModel>> getTasksStream() {
    Timer.run(_notify);
    return _controller.stream;
  }

  @override
  Future<List<TaskModel>> getTasks() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.from(_tasks);
  }

  @override
  Future<void> addTask(TaskModel task) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final newTask = task.copyWith(id: DateTime.now().millisecondsSinceEpoch.toString());
    _tasks.add(newTask);
    _notify();
  }

  @override
  Future<void> updateTask(TaskModel task) async {
    await Future.delayed(const Duration(milliseconds: 350));
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      _tasks[index] = task;
      _notify();
    }
  }

  @override
  Future<void> deleteTask(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _tasks.removeWhere((t) => t.id == id);
    _notify();
  }

  @override
  Stream<List<TaskModel>> getTasksForProjectStream(String projectId) {
    final controller = StreamController<List<TaskModel>>.broadcast();
    void notifyProjTasks() {
      final filtered = _tasks.where((t) => t.projectId == projectId).toList();
      controller.add(filtered);
    }
    Timer.run(notifyProjTasks);
    
    _controller.stream.listen((_) => notifyProjTasks());
    return controller.stream;
  }
}

// --- MOCK PAYMENT REPOSITORY ---
class MockPaymentRepository implements PaymentRepository {
  final List<PaymentModel> _payments = [
    PaymentModel(
      id: 'pm1',
      clientId: 'c1',
      clientName: 'Ahmet Yılmaz',
      projectId: 'p1',
      projectName: 'E-Ticaret Web Sitesi',
      amount: 15000.0,
      dueDate: DateTime.now().subtract(const Duration(days: 3)),
      paymentDate: DateTime.now().subtract(const Duration(days: 3)),
      status: 'Paid',
    ),
    PaymentModel(
      id: 'pm2',
      clientId: 'c1',
      clientName: 'Ahmet Yılmaz',
      projectId: 'p1',
      projectName: 'E-Ticaret Web Sitesi',
      amount: 15000.0,
      dueDate: DateTime.now().add(const Duration(days: 10)),
      status: 'Pending',
    ),
    PaymentModel(
      id: 'pm3',
      clientId: 'c2',
      clientName: 'Elif Kaya',
      projectId: 'p2',
      projectName: 'Mobil Uygulama Arayüz Tasarımı',
      amount: 12500.0,
      dueDate: DateTime.now().subtract(const Duration(days: 5)),
      status: 'Overdue',
    ),
    PaymentModel(
      id: 'pm4',
      clientId: 'c3',
      clientName: 'Can Demir',
      projectId: 'p3',
      projectName: 'Logo ve Kurumsal Kimlik',
      amount: 4000.0,
      dueDate: DateTime.now().add(const Duration(days: 18)),
      status: 'Pending',
    ),
  ];

  final _controller = StreamController<List<PaymentModel>>.broadcast();

  MockPaymentRepository() {
    _controller.add(List.from(_payments));
  }

  void _notify() {
    _controller.add(List.from(_payments));
  }

  @override
  Stream<List<PaymentModel>> getPaymentsStream() {
    Timer.run(_notify);
    return _controller.stream;
  }

  @override
  Future<List<PaymentModel>> getPayments() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.from(_payments);
  }

  @override
  Future<void> addPayment(PaymentModel payment) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final newPm = payment.copyWith(id: DateTime.now().millisecondsSinceEpoch.toString());
    _payments.add(newPm);
    _notify();
  }

  @override
  Future<void> updatePayment(PaymentModel payment) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final index = _payments.indexWhere((pm) => pm.id == payment.id);
    if (index != -1) {
      _payments[index] = payment;
      _notify();
    }
  }

  @override
  Future<void> deletePayment(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _payments.removeWhere((pm) => pm.id == id);
    _notify();
  }

  @override
  Stream<List<PaymentModel>> getPaymentsForProjectStream(String projectId) {
    final controller = StreamController<List<PaymentModel>>.broadcast();
    void notifyProjPayments() {
      final filtered = _payments.where((pm) => pm.projectId == projectId).toList();
      controller.add(filtered);
    }
    Timer.run(notifyProjPayments);
    
    _controller.stream.listen((_) => notifyProjPayments());
    return controller.stream;
  }
}
