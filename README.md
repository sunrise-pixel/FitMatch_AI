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
- Chat FitBot menerima foto dari galeri dan mengirim foto ke Gemini untuk mengenali kategori pakaian, warna, motif, serta siluet yang terlihat. Isi `AI_API_KEY` dan `AI_API_URL` pada `.env` agar analisis visual aktif.
- Checkout mendukung beberapa produk dan kuantitas dalam satu keranjang, satu ID pesanan, dan satu metode pembayaran.
- Status tracking bergerak otomatis setiap 30 detik dalam mode simulasi. Lokasi yang tampil adalah label tahapan simulasi, bukan GPS kurir langsung.
- Tracking lokasi kurir sungguhan memerlukan backend serta API/akun ekspedisi (misalnya layanan pelacakan kurir) dan nomor resi valid. Aplikasi prototype ini belum terhubung ke layanan tersebut.

## Catatan implementasi
Data keranjang, transaksi, dan tracking masih tersimpan di memori aplikasi. Untuk penggunaan nyata, pindahkan penyimpanan ke database/backend, proses pembayaran melalui payment gateway, dan gunakan webhook/API ekspedisi. Jangan menaruh API key produksi di aplikasi klien.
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
