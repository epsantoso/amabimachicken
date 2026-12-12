# Amabima Chicken - Sistem POS API

Backend RESTful API berbasis **ASP.NET (.NET Framework 4.0)** yang dirancang untuk mendukung operasional **Point of Sale (POS)** restoran **Amabima Chicken**. Proyek ini menangani alur autentikasi dan otorisasi pengguna, pengelolaan data produk, pemrosesan pesanan, statistik dashboard, hingga pelaporan penjualan harian, serta dilengkapi halaman konsol pengujian API interaktif.

## Fitur & Modul Utama
- **Autentikasi & Otorisasi Berbasis Peran (RBAC):** Mendukung hak akses berbeda untuk peran **Administrator** (akses penuh sistem), **Manajer** (laporan & manajemen), dan **Kasir** (pemrosesan pesanan).
- **Manajemen Produk:** Mengambil daftar produk yang tersedia dan menambahkan produk baru (khusus Admin & Manager).
- **Pemrosesan Pesanan:** Melihat pesanan harian dan membuat pesanan baru sesuai peran pengguna.
- **Dashboard & Pelaporan:** Menyediakan data statistik dashboard serta laporan penjualan harian (khusus Admin & Manager).
- **Konsol Pengujian API:** Menyediakan uji koneksi cepat, pengujian skenario per endpoint (*Login*, *Produk*, *Pesanan*, *Alur Lengkap*), serta pengujian URL langsung untuk memantau status respons dan koneksi basis data.

## Endpoint API (`api.aspx`)
| Method | Endpoint | Keterangan & Hak Akses |
| :--- | :--- | :--- |
| `POST` | `api.aspx?action=auth` | Autentikasi pengguna dan penerimaan token akses. |
| `GET` | `api.aspx?action=products` | Mengambil semua produk tersedia (semua peran terautentikasi). |
| `POST` | `api.aspx?action=products` | Membuat produk baru (Admin & Manager). |
| `GET` | `api.aspx?action=orders&id=today` | Melihat daftar pesanan hari ini (semua peran). |
| `POST` | `api.aspx?action=orders` | Membuat pesanan baru (Kasir, Manager, & Admin). |
| `GET` | `api.aspx?action=dashboard` | Mengambil statistik dashboard setelah login. |
| `GET` | `api.aspx?action=reports&id=daily` | Mengambil laporan penjualan harian (Admin & Manager). |
| `GET` | `api.aspx?action=test` | Pengujian koneksi API dan status konektivitas SQL Server. |

## Akun Uji Coba (Environment Lokal/Testing)
- **Administrator:** `admin` / `admin` *(Akses penuh sistem)*
- **Kasir:** `kasir1` / `admin` *(Hanya pemrosesan pesanan)*
- **Manajer:** `manager1` / `admin` *(Laporan & manajemen)*

## Catatan Teknis & Konfigurasi
- Target runtime: **ASP.NET (.NET Framework 4.0)** pada IIS/web server lokal (`localhost/AmabimaChicken`).
- Basis data menggunakan **SQL Server**—pastikan *instance name*, layanan SQL Server, serta pengaturan koneksi jaringan/remote aktif agar endpoint tidak mengalami kegagalan koneksi (*Error 40 / network or instance-specific error*).
