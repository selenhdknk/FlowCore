# FlowCore – Freelancer Workflow Management Platform

FlowCore, freelancerların müşteri, proje, görev (Kanban) ve ödemelerini kolayca takip edebilmeleri için Material 3 tasarım dili, Riverpod durum yönetimi ve MVVM / Clean Architecture prensipleriyle geliştirilmiş, üretim kalitesinde (production-ready) bir Flutter mobil uygulamasıdır.

Uygulama hem telefon hem de tablet ekranlarında duyarlı (responsive) bir arayüz sunar. Ayrıca test edilmesini kolaylaştırmak amacıyla, **Firebase bağlantısı olmadan da doğrudan çalışan yerel bir Mock Veritabanı** ve istendiğinde tek tıkla aktif edilebilen **Firebase/Firestore** entegrasyonu barındırır.

---

## 📂 Proje Klasör Yapısı (Folder Structure)

```
lib/
├── core/                  # Paylaşılan ve uygulamanın temel işlevleri
│   ├── constants/         # Renkler, metin stilleri vb.
│   ├── theme/             # Material 3 Açık/Karanlık tema tanımları ve Riverpod sağlayıcısı
│   ├── services/          # Firebase, Storage ve Stream Providers servisleri
│   ├── utils/             # Girdi doğrulayıcılar (Validators)
│   └── widgets/           # Özel butonlar, girdi alanları, yükleme ve boş ekran arayüzleri
├── features/              # Özellik tabanlı MVVM dikey katmanları
│   ├── auth/              # Giriş, Kayıt, Şifremi Unuttum ve Splash ekranları ile ViewModel'i
│   ├── dashboard/         # Özet kartları, son projeler ve yaklaşan teslimler paneli
│   ├── clients/           # Arama destekli müşteri listesi, detaylar ve CRUD işlemleri
│   ├── projects/          # Proje filtreleri, detaylar, görev ve ödeme atama formları
│   ├── tasks/             # Sürükle-bırak destekli responsive Kanban panosu
│   ├── payments/          # Durum filtreli ödeme listesi ve müşteri-proje ilişkili formlar
│   └── profile/           # Kişisel bilgiler, profil resmi yükleme ve veritabanı seçici
├── models/                # Veri modelleri (UserModel, ClientModel, ProjectModel, vb.)
├── repositories/          # Veri katmanı (Arayüzler, Firebase ve Mock veri entegrasyonu)
├── routes/                # GoRouter yönlendirme motoru ve kimlik doğrulama korumaları
└── main.dart              # Uygulamanın başlangıç noktası (Riverpod & Firebase entegrasyonlu)
```

---

## 🛠️ Firebase Kurulum Kılavuzu (Firebase Configuration Guide)

FlowCore uygulamasını kendi Firebase hesabınıza bağlamak için aşağıdaki adımları sırasıyla uygulayabilirsiniz:

### Adım 1: Firebase Projesi Oluşturma
1. [Firebase Console](https://console.firebase.google.com/) adresine gidin.
2. **Proje Ekle**'ye tıklayın ve projenize bir ad verin (örn: `flowcore-app`).
3. Google Analytics isteğe bağlıdır, akademik inceleme için devre dışı bırakabilirsiniz.

### Adım 2: Firebase Servislerini Aktifleştirme
Firebase Console üzerinden şu servisleri aktifleştirin:
1. **Authentication:**
   - *Giriş Yöntemleri* sekmesinden **E-posta/Şifre** (Email/Password) seçeneğini etkinleştirin.
2. **Cloud Firestore:**
   - Yeni bir veritabanı oluşturun.
   - Lokasyon olarak size en yakın bölgeyi seçin.
   - Test modunda başlayabilirsiniz (veya aşağıdaki güvenli kuralları uygulayın).
3. **Firebase Storage:**
   - Fotoğraf yüklemeleri için varsayılan ayarlarla depolama alanını oluşturun.

### Adım 3: Flutter Uygulamasını Firebase'e Bağlama
Projenizi otomatik yapılandırmak için Firebase CLI ve FlutterFire aracını kullanın:
1. Terminalde Firebase CLI kurulu değilse yükleyin ve giriş yapın:
   ```bash
   npm install -g firebase-tools
   firebase login
   ```
2. Flutter projenizin ana dizinine gidip FlutterFire konfigürasyonunu çalıştırın:
   ```bash
   flutterfire configure
   ```
3. Terminal yönlendirmelerini takip ederek oluşturduğunuz Firebase projesini seçin. Bu komut platform kodlarınıza (Android/iOS) otomatik olarak gerekli yapılandırma dosyalarını (`google-services.json`, `GoogleService-Info.plist` vb.) ekleyecektir.

---

## 🔒 Firestore Güvenlik Kuralları (Firestore Security Rules)

Firestore veritabanınızın güvenliğini sağlamak ve her kullanıcının **yalnızca kendi verilerini** görmesini garanti etmek için Firestore Rules sekmesine aşağıdaki kuralları kopyalayıp yapıştırın:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Kullanıcının kendi profil belgesine erişim kuralı
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Müşteriler koleksiyonu
    match /clients/{clientId} {
      allow read, write: if request.auth != null && resource.data.userId == request.auth.uid;
      allow create: if request.auth != null && request.resource.data.userId == request.auth.uid;
    }
    
    // Projeler koleksiyonu
    match /projects/{projectId} {
      allow read, write: if request.auth != null && resource.data.userId == request.auth.uid;
      allow create: if request.auth != null && request.resource.data.userId == request.auth.uid;
    }
    
    // Görevler koleksiyonu
    match /tasks/{taskId} {
      allow read, write: if request.auth != null && resource.data.userId == request.auth.uid;
      allow create: if request.auth != null && request.resource.data.userId == request.auth.uid;
    }
    
    // Ödemeler koleksiyonu
    match /payments/{paymentId} {
      allow read, write: if request.auth != null && resource.data.userId == request.auth.uid;
      allow create: if request.auth != null && request.resource.data.userId == request.auth.uid;
    }
  }
}
```

---

## 📁 Storage Güvenlik Kuralları (Firebase Storage Rules)

Kullanıcıların yalnızca kendi profil resimlerini yükleyip güncelleyebilmesi için Storage kurallarını şu şekilde ayarlayın:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /profile_pictures/{userId}.jpg {
      allow read: if true; // Profil resimleri herkes tarafından görüntülenebilir
      allow write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

---

## 🔄 Çift Modlu Çalışma Altyapısı (Mock vs Firebase Switcher)

FlowCore, akademik değerlendirme süreçlerinde kurulum zorluklarını ortadan kaldırmak için **Dual-Database** mimarisine sahiptir.
- Uygulama ilk açıldığında yerel bellek tabanlı **Mock Veritabanı** ile çalışır.
- **Profil & Ayarlar** ekranından **"Firebase Entegrasyonu"** seçeneğini aktif ettiğiniz anda, uygulama tüm servislerini anında canlı Firestore veritabanına yönlendirir.
- Mock veri modunda dahi ekleme, düzenleme, arama, sürükle-bırak Kanban durum güncellemeleri ve silme gibi tüm CRUD operasyonları eksiksiz çalışmaktadır.
