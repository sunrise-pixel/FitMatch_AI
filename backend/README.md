# FitMatch AI Backend (NestJS)

Backend REST API untuk aplikasi Flutter FitMatch AI. Menyediakan autentikasi User/Developer/Mitra, katalog produk, checkout, riwayat pesanan, status tracking, chatbot fashion, rekomendasi outfit, dan cuaca BMKG.

## Persyaratan
- Node.js 20 atau lebih baru
- npm

## Menjalankan di Windows (PowerShell)
```powershell
cd backend
npm install
Copy-Item .env.example .env
npm run start:dev
```
Server berjalan di `http://localhost:3000/api`.

Cek server: `GET http://localhost:3000/api/health`.

## Akun awal
| Role | Email | Password |
|---|---|---|
| User demo | `demo@fitmatch.ai` | `password123` |
| Admin demo | `admin@fitmatch.ai` | `admin123` |

Ubah `ADMIN_SECRET_PASSWORD` di `.env` sebelum server pertama kali dijalankan. Akun admin dibuat saat inisialisasi pertama. Untuk reset data lokal, hentikan server lalu hapus `backend/data/fitmatch.json` (semua akun, produk, dan pesanan lokal akan dibuat ulang).

## Endpoint
Semua endpoint memakai prefix `/api` dan body JSON.

| Method | Endpoint | Akses | Fungsi |
|---|---|---|---|
| GET | `/health` | Publik | Status server |
| POST | `/auth/register` | Publik | Daftar user |
| POST | `/auth/partner/register` | Publik | Ajukan akun Mitra; akun menunggu persetujuan Developer |
| POST | `/auth/login` | Publik | Login; role yang didukung `user/admin/partner` |
| POST | `/auth/firebase/google` | Publik | Verifikasi Firebase ID token Google dan buat sesi user |
| PATCH | `/auth/firebase/profile` | Bearer token user | Sinkronkan email/telepon dari klaim Firebase terverifikasi |
| PATCH | `/auth/profile` | Bearer token user | Ubah username |
| POST | `/auth/logout` | Bearer token | Keluar |
| GET | `/auth/me` | Bearer token | Profil akun aktif |
| GET | `/products` | Publik | Daftar produk |
| GET | `/products/:id` | Publik | Detail produk |
| GET | `/media/:filename` | Publik | Foto produk yang diunggah Mitra |
| POST | `/admin/products` | Admin | Tambah produk |
| PATCH | `/admin/products/:id` | Admin | Ubah produk |
| DELETE | `/admin/products/:id` | Admin | Hapus produk |
| GET/PATCH | `/partner/profile` | Mitra disetujui | Baca dan ubah profil toko |
| GET/POST | `/partner/products` | Mitra disetujui | Daftar dan tambah produk milik toko |
| PATCH/DELETE | `/partner/products/:id` | Pemilik produk | Ubah atau hapus produk milik sendiri |
| POST | `/partner/media` | Mitra disetujui | Unggah JPEG/PNG/WebP maksimal 5 MB |
| GET | `/partner/orders` | Mitra disetujui | Pesanan yang berisi produk toko tersebut |
| PATCH | `/partner/orders/:id/items/:itemId/status` | Pemilik produk | Tandai produk dikemas atau dikirim beserta resi |
| GET | `/partner/sales` | Mitra disetujui | Riwayat dan ringkasan penjualan |
| GET | `/admin/dashboard` | Admin | Statistik platform |
| GET | `/admin/users` | Admin | Daftar akun User dan Mitra |
| PATCH | `/admin/users/:id/status` | Admin | Aktifkan/nonaktifkan akun |
| GET | `/admin/partners` | Admin | Daftar dan status pendaftaran Mitra |
| PATCH | `/admin/partners/:id/status` | Admin | Setujui atau tolak pendaftaran Mitra |
| GET/PATCH | `/admin/products` and `/admin/products/:id/status` | Admin | Pantau dan tampilkan/sembunyikan produk |
| GET/POST/DELETE | `/admin/categories` | Admin | Kelola kategori produk |
| GET | `/admin/activities` | Admin | Aktivitas sistem terbaru |
| GET/PATCH | `/admin/reports` and `/admin/reports/:id/status` | Admin | Pantau dan selesaikan laporan |
| GET/PATCH | `/admin/config` | Admin | Nama platform, email dukungan, dan flag pemeliharaan |
| POST | `/reports` | Bearer token User | Kirim laporan atau pengaduan |
| POST | `/orders` | Bearer token | Checkout keranjang |
| GET | `/orders` | Bearer token | Pesanan milik user; admin melihat semua |
| PATCH | `/admin/orders/:id/status` | Admin | Tandai pesanan telah dikemas atau batalkan |
| PATCH | `/admin/orders/:id/shipment` | Admin | Isi kurir dan nomor resi asli; mulai tracking RajaOngkir |
| POST | `/payments/midtrans/notification` | Midtrans | Webhook status pembayaran (signature diverifikasi) |
| GET | `/weather?lat=-6.87&lon=109.14&adm4=33.76.01.1001` | Publik | Cuaca BMKG |
| POST | `/ai/recommend` | Publik | Rekomendasi outfit sederhana |
| POST | `/ai/chat` | Publik | Chat fashion FitBot; memakai Gemini jika dikonfigurasi, atau balasan lokal jika API key belum tersedia |

### Konfigurasi chatbot
Untuk mengaktifkan jawaban Gemini, isi `AI_API_KEY` pada `backend/.env`. `AI_API_URL` sudah memiliki endpoint Gemini default; ubah hanya jika menggunakan endpoint yang berbeda. Tanpa API key, chatbot tetap merespons dengan saran fashion lokal dan menyebutkan bahwa mode lokal sedang digunakan. Jika layanan Gemini gagal saat API key tersedia, chatbot menampilkan pesan gangguan yang jelas alih-alih error server generik.

### Login Google resmi (Firebase Authentication)
1. Pada Firebase Console untuk project `fitmatch-ai-700de`, aktifkan Google pada **Authentication → Sign-in method** dan daftarkan aplikasi Web, Android, serta iOS yang dipakai.
2. Jalankan `gcloud auth application-default login` untuk pengembangan lokal, atau berikan Application Default Credentials melalui service account/workload identity yang memiliki izin Firebase Authentication pada server. Jangan mengirim atau menyimpan private key service account di Flutter, repository, atau file `.env`.
3. Isi `FIREBASE_PROJECT_ID=fitmatch-ai-700de` di `backend/.env`.
4. Jalankan Flutter dengan `FIREBASE_API_KEY`, `FIREBASE_MESSAGING_SENDER_ID`, dan app ID platform terkait melalui `--dart-define`. Web memerlukan `FIREBASE_WEB_APP_ID`; Android memerlukan `FIREBASE_ANDROID_APP_ID`; iOS memerlukan `FIREBASE_IOS_APP_ID` dan `FIREBASE_IOS_BUNDLE_ID`. Daftarkan SHA-1/SHA-256 Android dan URL/domain web di Firebase Console.
5. Untuk perubahan email, aktifkan email verification. Untuk perubahan nomor, aktifkan provider **Phone**, kuota SMS, SHA/platform requirements Android/iOS, dan authorized domain web. Firebase mengirim link verifikasi email atau SMS; backend hanya menyimpan klaim yang sudah diverifikasi.

Endpoint menerima `{"idToken":"<Firebase ID token>"}`. Backend memvalidasi token dengan Firebase Admin, mewajibkan provider `google.com` dan email terverifikasi, lalu menerbitkan sesi FitMatch biasa. Login Google tidak pernah memberikan role Admin. Endpoint akan menyatakan konfigurasi Firebase/ADC belum tersedia alih-alih menerima token tanpa verifikasi.

### Contoh request
Login:
```json
{"email":"demo@fitmatch.ai","password":"password123","role":"user"}
```
Register:
```json
{"name":"Nama User","email":"user@example.com","password":"password123"}
```
Tambah produk (header `Authorization: Bearer TOKEN_ADMIN`):
```json
{"title":"Kemeja Linen","subtitle":"Kemeja nyaman","category":"Casual","occasion":"Kuliah","price":150000,"stock":12,"tag":"Baru","primaryImage":"https://example.com/a.jpg","secondaryImage":"https://example.com/b.jpg"}
```
Checkout (header `Authorization: Bearer TOKEN_USER`):
```json
{"items":[{"itemId":"PRD-001","quantity":1}],"paymentMethod":"Transfer Bank"}
```
Checkout membuat transaksi Midtrans Snap dan mengembalikan `paymentRedirectUrl`. UI membuka halaman pembayaran; status pesanan berubah menjadi `Dibayar` hanya setelah webhook Midtrans terverifikasi.

Tandai paket telah disiapkan (header `Authorization: Bearer TOKEN_ADMIN`):
```json
{"status":"Dikemas"}
```

Serahkan ke ekspedisi dan mulai tracking (header `Authorization: Bearer TOKEN_ADMIN`):
```json
{"carrierCode":"jnt","resiNumber":"JT123456789"}
```

Tracking RajaOngkir disinkronkan paling sering sekali setiap 60 detik per pesanan ketika `/orders` diakses. Web app melakukan refresh berkala; status asli tetap bergantung pada resi valid dan respons API RajaOngkir.
Update status (header `Authorization: Bearer TOKEN_ADMIN`):
```json
{"status":"Dikirim"}
```

## Format respons login/register
```json
{"ok":true,"token":"...","tokenType":"Bearer","user":{"id":"USR-...","name":"...","email":"...","role":"user"}}
```
Kirim token pada request privat dengan header `Authorization: Bearer <token>`.

## Penyimpanan dan batasan
- Data akun, produk, dan pesanan disimpan pada `backend/data/fitmatch.json`; file ini dibuat otomatis dan tidak perlu dibuat manual.
- Pendaftaran Mitra, kategori, konfigurasi, laporan, dan audit aktivitas disimpan sebagai field tambahan di file JSON yang sama; bentuk data lama tetap dibaca tanpa memerlukan migrasi database baru. Foto unggahan disimpan sebagai file di `backend/uploads/`, bukan sebagai database terpisah.
- Produk Mitra yang aktif langsung tersedia pada `GET /products`. Aplikasi User menyinkronkan katalog backend saat masuk ke shell utama dan setiap 30 detik; produk contoh/lokal tetap dipakai jika backend tidak tersedia. Pesanan menyimpan pemilik produk per item agar dashboard Mitra hanya menampilkan item tokonya.
- Developer memakai akun role `admin` yang sudah ada (misalnya email dari `ADMIN_SECRET_EMAIL`); tidak ada endpoint publik untuk membuat akun Developer. Pendaftaran Mitra selalu berstatus `pending` sampai disetujui Developer.
- Konfigurasi `maintenanceMode` saat ini hanya disimpan dan ditampilkan; flag tersebut belum memblokir request aplikasi User.
- Upload foto dibatasi 5 MB untuk JPEG, PNG, atau WebP. Berkas disimpan lokal, sehingga deployment multi-instance memerlukan shared/object storage sebelum digunakan lintas server.
- Password disimpan sebagai hash scrypt + salt, bukan teks biasa.
- Token sesi disimpan di memori proses; setelah server restart, user perlu login kembali.
- Penyimpanan JSON cocok untuk pengembangan/demo satu server, bukan produksi atau akses serentak skala besar. Untuk produksi, pindahkan ke MySQL/PostgreSQL, gunakan JWT/refresh token atau session store persisten, validasi DTO, rate limiting, HTTPS, dan payment gateway resmi.
- Isi `MIDTRANS_SERVER_KEY` dengan server key Sandbox dan biarkan `MIDTRANS_IS_PRODUCTION=false` untuk pengujian. Set notification URL pada Midtrans ke `https://<domain-publik>/api/payments/midtrans/notification`; Midtrans tidak dapat mengirim webhook ke localhost.
- Isi `RAJAONGKIR_API_KEY` dari paket RajaOngkir yang menyediakan tracking waybill dan pastikan `RAJAONGKIR_TRACKING_URL` sesuai endpoint paket akun. Admin harus memasukkan kurir dan AWB/resi asli setelah paket diserahkan.
- Jangan memasukkan API key rahasia ke aplikasi Flutter. Jangan aktifkan `MIDTRANS_IS_PRODUCTION=true` sebelum URL publik HTTPS, webhook, dan pembayaran Sandbox teruji.
- Jangan memasukkan API key rahasia ke aplikasi Flutter.
