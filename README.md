# FitMatch AI Flutter

## Login terpisah Admin dan User

Aplikasi memiliki pilihan role pada halaman login:
- **User** masuk ke aplikasi utama (Beranda, Explore, Chat AI, Lemari, Transaksi).
- **Admin** masuk ke dashboard khusus untuk melihat ringkasan produk/stok/transaksi, menambah produk, dan memperbarui status transaksi.
- Registrasi dari aplikasi hanya membuat akun dengan role `user`.
- Tombol tambah produk Admin tidak lagi ditampilkan di Beranda User.

### Akun demo
| Role | Email | Password |
|---|---|---|
| User | `demo@fitmatch.ai` | `password123` |
| Admin | `admin@fitmatch.ai` | `admin123` |

## Menjalankan
1. Ekstrak ZIP.
2. Buka folder `fitmatch_ai_flutter`.
3. Jalankan `flutter pub get`.
4. Jalankan `flutter run`.

## Catatan
Autentikasi pada versi ini masih berupa demo lokal dalam memori, bukan backend/database permanen. Role diperiksa oleh `AuthService` agar akun User tidak dapat masuk ke dashboard Admin hanya dengan mengganti pilihan UI. Untuk produksi/skripsi, autentikasi dan otorisasi tetap perlu dipindahkan ke backend dengan password hashing, token/session, serta role yang divalidasi server. Data produk/transaksi juga masih mengikuti penyimpanan lokal prototype yang sudah ada.


## Fitur tambahan
- Chat FitBot menerima foto dari galeri dan mengirim foto ke backend untuk analisis Gemini. Atur `AI_API_KEY` di `backend/.env`; jangan mengemas kunci API ke aplikasi web.
- Virtual Try-On • Live AR memakai kamera depan dan mirror preview, pemilihan baju dari galeri, serta overlay torso dengan landmark atau proporsi fallback. Gambar PNG transparan dan foto dengan latar polos didukung; overlay 2D ini bukan simulasi kain 3D atau fitting ukuran. Kamera hanya aktif saat tab Try-On terbuka.
- Checkout menyimpan satu pesanan untuk beberapa produk ke backend dan membuka pembayaran Midtrans Snap. Status pembayaran hanya berubah setelah webhook Midtrans tervalidasi.
- Halaman Transaksi & Pengiriman menampilkan progres pembayaran, pengemasan, pengiriman, dan barang tiba. Status disegarkan dari backend setiap 20 detik.
- Setelah paket diserahkan, Admin mengisi kode kurir dan nomor resi asli. Backend mengambil pembaruan waybill melalui RajaOngkir (maksimal sekali per menit per pesanan); progres tidak lagi dimajukan oleh simulasi lokal.

## Catatan implementasi
Pesanan disimpan backend lokal JSON. Untuk mengaktifkan integrasi, isi `MIDTRANS_SERVER_KEY` dan `RAJAONGKIR_API_KEY` di `backend/.env`, set webhook Midtrans ke `https://<domain-publik>/api/payments/midtrans/notification`, dan gunakan HTTPS. Mulai di Midtrans Sandbox; jangan menaruh API key di aplikasi Flutter.
.
## Backend NestJS
Backend tersedia di folder `backend/`. Cara menjalankan dan daftar endpoint ada di [`backend/README.md`](backend/README.md).

```powershell
cd backend
npm install
Copy-Item .env.example .env
npm run start:dev
```
API berjalan di `http://localhost:3000/api`. Untuk Flutter Android Emulator, gunakan `http://10.0.2.2:3000/api`; untuk Flutter Web/Chrome di komputer yang sama, gunakan `http://localhost:3000/api`.

**Penting:** UI Flutter pada ZIP ini masih menggunakan `AuthService` dan `AppData` lokal untuk login, katalog, keranjang, dan transaksi. Backend sudah disiapkan dengan endpoint untuk fitur-fitur tersebut, tetapi belum otomatis terhubung ke seluruh UI Flutter. Perlu tahap integrasi Flutter (mengganti service lokal dengan HTTP API dan menyimpan token) agar perubahan di aplikasi tersimpan di backend.

## Virtual Try-On • Live AR

Dependensi kamera dan pemilih foto:

```powershell
flutter pub add camera image_picker
```

`image_picker` sudah tercantum di `pubspec.yaml`; perintah di atas juga dapat digunakan saat menyiapkan proyek baru.

Izin platform:
- **Android:** `android.permission.CAMERA` sudah ditambahkan ke `AndroidManifest.xml`. Pemilihan foto menggunakan photo picker sistem, sehingga tidak memerlukan izin penyimpanan umum.
- **iOS:** `NSCameraUsageDescription` dan `NSPhotoLibraryUsageDescription` sudah ditambahkan ke `ios/Runner/Info.plist`. Tidak perlu izin mikrofon karena kamera dijalankan tanpa audio.
- **Web:** izinkan akses kamera pada browser dan gunakan HTTPS atau `localhost`.

Lifecycle kamera dipantau saat aplikasi masuk latar depan/belakang dan saat tab Try-On tidak aktif. Di Android, data galeri yang terputus akibat pemulihan activity dicoba dipulihkan melalui `retrieveLostData()`.

## Portal Mitra dan Developer (Flutter Web)

Aplikasi User tetap menggunakan `lib/main.dart`. Dua portal web terpisah memakai entrypoint Dart sendiri dan backend NestJS yang sama:

```powershell
# Terminal 1: backend dari folder backend
npm run start:dev

# Terminal 2: website Mitra
flutter run -d chrome -t lib\portals\partner_main.dart --dart-define=API_BASE_URL=http://localhost:3000/api

# Terminal lain: website Developer
flutter run -d chrome -t lib\portals\developer_main.dart --dart-define=API_BASE_URL=http://localhost:3000/api
```

Untuk deployment, build secara terpisah agar artefak User tidak tertimpa:

```powershell
flutter build web -t lib\portals\partner_main.dart -o build\partner_web --dart-define=API_BASE_URL=https://api.example.com/api
flutter build web -t lib\portals\developer_main.dart -o build\developer_web --dart-define=API_BASE_URL=https://api.example.com/api
```

Mitra mendaftar dari portal dan baru dapat login setelah disetujui Developer. Developer login menggunakan akun `admin` backend yang sudah dikonfigurasi; pembuatan akun Developer tidak dibuka melalui registrasi publik. Data portal berbagi `backend/data/fitmatch.json`; foto unggahan disimpan di `backend/uploads/`. Rincian API dan batasan penyimpanan lokal ada di [`backend/README.md`](backend/README.md).
