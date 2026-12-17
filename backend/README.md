# FitMatch AI Backend (NestJS)

Backend REST API untuk aplikasi Flutter FitMatch AI. Menyediakan autentikasi user/admin, katalog produk, checkout, riwayat pesanan, status tracking, rekomendasi outfit, dan cuaca BMKG.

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
| POST | `/auth/login` | Publik | Login; body dapat menyertakan `role: user/admin` |
| POST | `/auth/logout` | Bearer token | Keluar |
| GET | `/auth/me` | Bearer token | Profil akun aktif |
| GET | `/products` | Publik | Daftar produk |
| GET | `/products/:id` | Publik | Detail produk |
| POST | `/admin/products` | Admin | Tambah produk |
| PATCH | `/admin/products/:id` | Admin | Ubah produk |
| DELETE | `/admin/products/:id` | Admin | Hapus produk |
| POST | `/orders` | Bearer token | Checkout keranjang |
| GET | `/orders` | Bearer token | Pesanan milik user; admin melihat semua |
| PATCH | `/admin/orders/:id/status` | Admin | Ubah status pesanan |
| GET | `/weather?lat=-6.87&lon=109.14&adm4=33.76.01.1001` | Publik | Cuaca BMKG |
| POST | `/ai/recommend` | Publik | Rekomendasi outfit sederhana |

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
- Password disimpan sebagai hash scrypt + salt, bukan teks biasa.
- Token sesi disimpan di memori proses; setelah server restart, user perlu login kembali.
- Penyimpanan JSON cocok untuk pengembangan/demo satu server, bukan produksi atau akses serentak skala besar. Untuk produksi, pindahkan ke MySQL/PostgreSQL, gunakan JWT/refresh token atau session store persisten, validasi DTO, rate limiting, HTTPS, dan payment gateway resmi.
- Checkout hanya mencatat pesanan dan mengurangi stok. Ini belum memproses pembayaran sungguhan atau menghubungi ekspedisi; tracking adalah pembaruan status oleh admin.
- Jangan memasukkan API key rahasia ke aplikasi Flutter.
