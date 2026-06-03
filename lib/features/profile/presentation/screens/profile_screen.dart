import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/loading_overlay.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../repositories/providers.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';


class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authViewModelProvider).userModel;
    _nameController = TextEditingController(text: user?.name);
    _phoneController = TextEditingController(text: user?.phone);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    final userState = ref.read(authViewModelProvider);
    if (userState.userModel == null) return;

    final picker = ImagePicker();
    try {
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 400,
      );

      if (pickedFile != null) {
        setState(() {
          _isUploadingPhoto = true;
        });

        final file = File(pickedFile.path);
        final storageService = ref.read(storageServiceProvider);
        
        // Upload photo and get download URL
        final photoUrl = await storageService.uploadProfilePicture(
          userState.userModel!.uid,
          file,
        );

        // Update profile model with new photoUrl
        final updatedUser = userState.userModel!.copyWith(photoUrl: photoUrl);
        await ref.read(authViewModelProvider.notifier).updateProfile(updatedUser);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profil fotoğrafı güncellendi.'), backgroundColor: Colors.green),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fotoğraf yüklenemedi: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingPhoto = false;
        });
      }
    }
  }

  void _saveProfileDetails() async {
    if (_formKey.currentState!.validate()) {
      final userState = ref.read(authViewModelProvider);
      if (userState.userModel == null) return;

      final updated = userState.userModel!.copyWith(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
      );

      await ref.read(authViewModelProvider.notifier).updateProfile(updated);

      if (mounted) {
        final error = ref.read(authViewModelProvider).errorMessage;
        if (error == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profil bilgileri güncellendi.'), backgroundColor: Colors.green),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Hata: $error'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _onLogoutPressed() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Oturumu Kapat'),
        content: const Text('Hesabınızdan çıkış yapmak istediğinizden emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await ref.read(authViewModelProvider.notifier).logout();
      if (mounted) {
        context.go('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userState = ref.watch(authViewModelProvider);
    final themeMode = ref.watch(themeViewModelProvider);
    final useFirebase = ref.watch(useFirebaseProvider);

    final isDark = themeMode == ThemeMode.dark;

    final avatarImage = userState.userModel?.photoUrl != null
        ? NetworkImage(userState.userModel!.photoUrl!)
        : null;

    final avatarFallback = Text(
      userState.userModel?.name.isNotEmpty == true ? userState.userModel!.name[0].toUpperCase() : 'F',
      style: TextStyle(color: theme.colorScheme.onPrimary, fontSize: 32, fontWeight: FontWeight.bold),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Ayarlar'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: LoadingOverlay(
        isLoading: userState.isLoading || _isUploadingPhoto,
        message: _isUploadingPhoto ? 'Fotoğraf yükleniyor...' : 'Profil güncelleniyor...',
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Avatar & Upload Picture Section
                    Center(
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 54,
                            backgroundColor: theme.colorScheme.primary,
                            backgroundImage: avatarImage,
                            child: avatarImage == null ? avatarFallback : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: CircleAvatar(
                              backgroundColor: theme.colorScheme.secondary,
                              radius: 18,
                              child: IconButton(
                                icon: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                                onPressed: _pickAndUploadImage,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      userState.userModel?.email ?? 'e-posta@flowcore.com',
                      style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),

                    // Inputs Section
                    Text(
                      'Kişisel Bilgiler',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _nameController,
                      labelText: 'Ad Soyad',
                      prefixIcon: Icons.person_outline_rounded,
                      validator: (v) => Validators.required(v, 'Ad Soyad'),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _phoneController,
                      labelText: 'Telefon Numarası',
                      keyboardType: TextInputType.phone,
                      prefixIcon: Icons.phone_outlined,
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 24),
                    CustomButton(
                      text: 'Bilgileri Güncelle',
                      onPressed: _saveProfileDetails,
                    ),
                    const SizedBox(height: 36),

                    // Styling & Engine Settings Section
                    Text(
                      'Uygulama Ayarları',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Column(
                        children: [
                          // Theme Switcher
                          SwitchListTile(
                            secondary: Icon(
                              isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                              color: isDark ? Colors.purple : Colors.orange,
                            ),
                            title: const Text('Karanlık Tema'),
                            subtitle: Text(isDark ? 'Açık' : 'Kapalı'),
                            value: isDark,
                            onChanged: (_) {
                              ref.read(themeViewModelProvider.notifier).toggleTheme();
                            },
                          ),
                          /*const Divider(height: 1),
                          // Firebase DB Switcher (for reviews/evaluations!)
                          SwitchListTile(
                            secondary: Icon(
                              Icons.cloud_sync_rounded,
                              color: useFirebase ? Colors.green : Colors.grey,
                            ),
                            title: const Text('Firebase Entegrasyonu'),
                            subtitle: Text(useFirebase ? 'Aktif (Bulut Veritabanı)' : 'Devre Dışı (Mock Veritabanı)'),
                            value: useFirebase,
                            onChanged: (val) {
                              if (val) {
                                // Explain requirements when toggling Firebase ON
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Firebase\'i Etkinleştir'),
                                    content: const Text(
                                      'Gerçek Firebase / Cloud Firestore bağlantısını aktifleştirmek üzeresiniz. '
                                      'Bunun çalışması için Firebase projesinin kurulup yapılandırılması gerekir. '
                                      'Eğer yapmadıysanız lütfen kılavuzu inceleyin.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('İptal'),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(context);
                                          ref.read(useFirebaseProvider.notifier).state = true;
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Firebase moduna geçildi.'), backgroundColor: Colors.indigo),
                                          );
                                        },
                                        child: const Text('Geçiş Yap'),
                                      ),
                                    ],
                                  ),
                                );
                              } else {
                                ref.read(useFirebaseProvider.notifier).state = false;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Yerel Mock veritabanına dönüldü.'), backgroundColor: Colors.indigo),
                                );
                              }
                            },
                          ),
                         */
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),

                    // Logout Button
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                        side: BorderSide(color: theme.colorScheme.error),
                      ),
                      onPressed: _onLogoutPressed,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Oturumu Kapat'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
