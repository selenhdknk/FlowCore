import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class FirebaseService {
  static bool isFirebaseInitialized = false;

  static Future<void> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      if (kIsWeb || 
          defaultTargetPlatform == TargetPlatform.windows || 
          defaultTargetPlatform == TargetPlatform.macOS || 
          defaultTargetPlatform == TargetPlatform.linux) {
        // Desktop ve Web platformları için manuel ayarları kullan
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: 'AIzaSyB6GLIDeFfsS50SVXopMNXz0XL_ONaxvqY',
            appId: '1:737815054126:android:f09fa953170040c31ddcbf',
            messagingSenderId: '737815054126',
            projectId: 'flowcore-3537b',
            storageBucket: 'flowcore-3537b.firebasestorage.app',
          ),
        );
      } else {
        // Mobil platformlar için (Android/iOS) yerel yapılandırmayı dene
        try {
          await Firebase.initializeApp();
        } catch (e) {
          // Yerel yapılandırma hatası alınırsa manuel ayarları yedek olarak dene
          await Firebase.initializeApp(
            options: const FirebaseOptions(
              apiKey: 'AIzaSyB6GLIDeFfsS50SVXopMNXz0XL_ONaxvqY',
              appId: '1:737815054126:android:f09fa953170040c31ddcbf',
              messagingSenderId: '737815054126',
              projectId: 'flowcore-3537b',
              storageBucket: 'flowcore-3537b.firebasestorage.app',
            ),
          );
        }
      }
      isFirebaseInitialized = true;
      debugPrint('FlowCore: Firebase API is connected.');
    } catch (e) {
      isFirebaseInitialized = false;
      debugPrint('FlowCore: Firebase setup not detected ($e). Running in Mock Database offline mode.');
    }
  }
}
