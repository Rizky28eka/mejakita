<div align="right">

[English](README.md) · **Bahasa Indonesia**

</div>

# MejaKita: kasir dan dapur offline-first untuk warung makan dan restoran kecil

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)](#tech-stack)
[![SQLite](https://img.shields.io/badge/SQLite-003B57?style=flat-square&logo=sqlite&logoColor=white)](#tech-stack)
[![Elixir](https://img.shields.io/badge/Elixir-4B275F?style=flat-square&logo=elixir&logoColor=white)](#tech-stack)
[![Phoenix](https://img.shields.io/badge/Phoenix-FD4F00?style=flat-square&logo=phoenixframework&logoColor=white)](#tech-stack)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=flat-square&logo=postgresql&logoColor=white)](#tech-stack)

MejaKita menjalankan satu warung makan atau restoran kecil: pemesanan dari meja, layar dapur, kasir dengan banyak metode bayar, stok bahan, dan pembukuan giliran. Tetap jalan saat internet mati. Pelanggan memindai QR dan memesan; pesanan muncul di tablet kasir dan layar dapur. Kasir menutup tagihan, mencetak struk, dan menutup giliran. Semua transaksi disimpan di perangkat dan disinkronkan ke server saat internet kembali.

**Bentuk produk:** aplikasi tablet Flutter untuk kasir dan dapur (dengan database SQLite lokal), server Phoenix dengan LiveView untuk halaman pesan dari meja, dan layar waktu nyata lewat Phoenix Channels.

## Daftar isi

- [Latar belakang](#latar-belakang)
- [Peran dan hak akses](#peran-dan-hak-akses)
- [Fitur](#fitur)
- [Manfaat](#manfaat)
- [Referensi desain](#referensi-desain)
- [Arsitektur](#arsitektur)
- [Tech stack](#tech-stack)
- [Model data](#model-data)
- [Alur utama](#alur-utama)
- [Keamanan dan keandalan](#keamanan-dan-keandalan)
- [Pengujian](#pengujian)
- [Fase pengembangan](#fase-pengembangan)
- [Penyesuaian](#penyesuaian)
- [Status](#status)
- [Memulai](#memulai)
- [Penulis](#penulis)

## Latar belakang

Warung makan kecil bekerja dengan kertas pesanan dan laci uang: pesanan diteriakkan ke dapur, satu hidangan terlupa, dan tagihan dipecah manual sementara antrean memanjang. Banyak aplikasi kasir berhenti jalan saat internet putus di tengah jam makan siang. Stok dihitung di akhir pekan, sehingga biaya sebenarnya per porsi dan laba harian hanya tebakan.

Kasir yang andal tanpa internet dan pemesanan dari meja mempersingkat waktu layanan. Catatan stok dan kas otomatis membuat biaya bahan dan laba terlihat setiap hari.

## Peran dan hak akses

Satu pemesan per instalasi, bukan multi-tenant. Peran adalah kontrol akses di dalam satu warung dan ditegakkan di server serta di perangkat. Menyembunyikan menu di aplikasi tidak pernah menjadi kontrolnya.

| Peran | Siapa | Boleh | Tidak boleh |
| --- | --- | --- | --- |
| **Pemilik** | Pemilik warung | Semuanya: menu dan harga, resep dan biaya, promo, aturan pajak dan servis, pengguna dan PIN, perangkat, persetujuan void dan retur, penyesuaian stok, laporan, cadangan, pengaturan | Menghapus log audit |
| **Kasir** | Staf di meja kasir | Menerima pesanan, menggabung dan memecah tagihan, menerima pembayaran, mencetak struk, membuka dan menutup giliran sendiri, memberi diskon dalam batas, menandai item habis | Void atau retur tanpa PIN pemilik, melihat biaya bahan atau laba, mengubah resep atau harga, melihat giliran kasir lain |
| **Dapur** | Juru masak dan pass | Melihat layar dapur untuk stasiunnya, menandai item dimasak, siap, atau terlambat, menandai bahan habis | Melihat harga, pembayaran, atau laporan, menerima pembayaran |
| **Pelayan** | Staf lantai | Menerima dan menambah pesanan di meja, memindah meja, menandai item tersaji, meminta tagihan | Menerima pembayaran, void, memberi diskon, melihat laporan |
| **Pelanggan** (tanpa login, tautan QR bertanda tangan) | Tamu di sebuah meja | Melihat menu, memesan dan menambah pesanan untuk mejanya sendiri, memanggil pelayan, melihat tagihan berjalan | Melihat meja lain, harga pesanan lain, atau data internal apa pun |

Tindakan sensitif (void, retur, diskon di atas batas, penggantian harga, penyesuaian stok, menutup giliran dengan selisih, pencabutan perangkat) memerlukan PIN pemilik dan selalu masuk log audit dengan siapa, apa, mengapa, dan kapan.

## Fitur

**Pemesanan**
- QR per meja dengan token bertanda tangan sehingga tidak bisa ditebak atau dipakai di meja lain; token yang berputar bisa dinyalakan.
- Menu dengan opsi tambahan dan aturan (wajib pilih satu, paling banyak tiga), paket, catatan per item, dan harga terbatas waktu (misalnya paket makan siang).
- Pesanan pelanggan dari meja muncul sebagai `tertunda` di tablet kasir dan bisa diterima otomatis atau oleh staf, menurut konfigurasi, sehingga pesanan iseng tidak sampai ke dapur tanpa dicek.
- Pesanan tambahan di meja yang sama digabung ke satu tagihan; meja bisa dipindah dan digabung, dan tagihan mengikuti meja.
- Mode bawa pulang dan antar dengan nomor antrean; pesanan bawa pulang yang sudah dibayar diserahkan menurut nomor, yang belum dibayar ditahan.
- Item yang habis hilang dari halaman pelanggan dalam hitungan detik, dan pesanan yang sudah masuk untuk item itu ditandai untuk staf.
- Batas pesanan terbuka per meja dan jumlah per item, untuk mencegah banjir pesanan yang tidak disengaja atau disalahgunakan.

**Dapur**
- Layar dapur waktu nyata, pemisahan per stasiun (panggangan, minuman, dingin), dan penandaan terlambat terhadap target waktu per hidangan.
- Penyajian bertahap per hidangan (pembuka dulu, hidangan utama kemudian): hidangan utama baru dilepas ke dapur saat pelayan memicunya.
- Item yang dibatalkan atau diubah tampil di layar dengan penanda jelas sehingga dapur tidak pernah memasak hidangan yang sudah ditarik.
- Dapur bisa menandai bahan habis, yang langsung membuat menu terkait berstatus habis di kasir.

**Kasir dan pembayaran**
- Memecah tagihan per item, per orang, atau rata; diskon dan promo berbasis aturan; pajak, biaya servis, dan pembulatan diterapkan dalam urutan tetap yang terdokumentasi.
- Tunai, QRIS dinamis, dan transfer lewat adaptor; pembayaran sebagian, dan QRIS yang tak kunjung terkonfirmasi dibatalkan dan dialihkan ke tunai tanpa kehilangan tagihan.
- Cetak ke beberapa printer (kasir dan dapur) lewat Bluetooth atau jaringan lokal; printer yang gagal menampilkan coba lagi dan tidak pernah menghalangi penutupan tagihan.
- Void dan retur dengan PIN pemilik; item yang sudah dimasak lalu di-void dicatat sebagai buangan, bukan refund.
- Giliran: kas awal, kas masuk dan keluar dengan alasan, hitung tutup buta, dan selisih dicatat atas nama kasir.
- Offline first: setiap pesanan dan pembayaran disimpan di perangkat dengan nomor unik per perangkat (misalnya `MKT-A2-20261209-0031`), sehingga dua tablet tidak pernah bentrok dan unggahan ulang tidak pernah mencatat tagihan dua kali.

**Stok dan biaya**
- Resep per porsi (daftar bahan) dengan faktor susut, pengurangan stok otomatis saat item tersaji, dan peringatan stok menipis.
- Menu yang bahannya habis otomatis ditandai habis.
- Penerimaan barang dengan harga beli, biaya rata-rata bergerak per bahan, dan opname stok dengan alasan untuk tiap penyesuaian.
- Biaya bahan per menu dan laba kotor per hari, hanya terlihat oleh pemilik.
- Stok bisa negatif bila perangkat menyinkronkan terlambat; item ditandai sampai pemilik meninjaunya.

**Pelanggan dan laporan**
- Member dan poin loyalitas dengan aturan (laju perolehan, kedaluwarsa, batas penukaran); poin hanya didapat dari tagihan yang sudah lunas.
- Laporan: penjualan per jam, kategori, dan metode bayar; menu terlaris; biaya bahan; selisih kas; hidangan terlambat; ekspor ke spreadsheet.
- Ringkasan akhir hari untuk pemilik.

**Administrasi**
- Pendaftaran perangkat dengan pencabutan; tablet yang dicabut kehilangan akses pada sinkron berikutnya, dan data lokalnya dienkripsi.
- Cadangan harian dengan retensi dan pemulihan yang terdokumentasi.
- Log audit yang tidak bisa diubah, disaring per pengguna, tindakan, dan tanggal.

## Manfaat

**Bagi pemilik:** kasir tidak pernah berhenti karena internet, kas dan stok terpantau, dan laba terlihat harian.

**Bagi pelanggan:** memesan dari meja tanpa antre dan membayar sesuai keinginan.

## Referensi desain

Acuan gaya, bukan salinan. Gambar ada di `../../refrensi-design/`.

- `web/dashboard/dashboard-confidency-order-queue.png`: sidebar putih berkelompok (Command, Commerce, Finance), deretan enam kartu statistik dengan panah naik dan turun hijau dan merah, lalu tabel pesanan dengan tab filter status (All, Unfulfilled, Processing, Fulfilled) dan lencana status berwarna lembut. Aksen ungu, paginasi di bawah tabel, dan catatan "auto-refreshing" di pojok.
- Dipakai pada antrean pesanan dapur dan kasir: kartu ringkasan (pesanan, diproses, selesai, pendapatan hari ini), tab filter status, tabel dengan lencana status bayar dan status dapur, dan indikator segar otomatis.

## Arsitektur

```mermaid
flowchart LR
    A["Tablet kasir"] -- "sinkron + Channels" --> D["Phoenix"]
    B["Tablet dapur"] -- "sinkron + Channels" --> D
    C["QR pelanggan<br/>LiveView"] --> D
    D --> E[("PostgreSQL")]
    D --> F["Oban"] --> G["Adaptor pembayaran"]
```

Setiap tablet menyimpan SQLite lokal; antrean operasi dikirim saat daring.

## Tech stack

Kasir dan dapur memakai tablet di lingkungan dengan koneksi tidak stabil, jadi aplikasi native dengan database lokal. Layar dapur dan kasir butuh pembaruan waktu nyata dengan banyak koneksi kecil yang hidup lama.

| Lapisan | Teknologi | Alasan |
| --- | --- | --- |
| Aplikasi kasir dan dapur | Flutter (tablet Android) dengan SQLite (Drift) | Jalan penuh tanpa internet dan mendukung printer Bluetooth. |
| Halaman pesan pelanggan | Phoenix LiveView | Pesanan masuk waktu nyata tanpa membangun aplikasi terpisah. |
| Backend | Elixir (Phoenix) | Banyak koneksi waktu nyata yang ringan dan tahan gagal. |
| Pembaruan waktu nyata | Phoenix Channels | Layar dapur dan kasir terbarui seketika. |
| Database | PostgreSQL, satu database per pemesan | Transaksi untuk stok dan tagihan. Bukan multi-tenant. |
| Job terjadwal | Oban | Penutupan giliran otomatis, laporan, dan cadangan. |
| Sinkronisasi | Log operasi dengan nomor urut per perangkat | Sinkron idempoten dan konflik stok yang terlihat jelas. |
| Integrasi | Pembayaran dan printer lewat adaptor | Bisa dimatikan lewat konfigurasi. |

## Model data

Meja, TokenMeja, Menu, Opsi, AturanOpsi, Paket, Pesanan, ItemPesanan, Stasiun, Tagihan, PecahTagihan, Pembayaran, Giliran, MutasiKas, Bahan, Resep, MutasiStok, Member, EntriPoin, Promo, Perangkat, OperasiSinkron, LogAudit.

## Alur utama

- **Pesanan:** baru, diterima, dimasak, siap, tersaji, ditagih, lunas. Cabang: `dibatalkan`, `void` (izin PIN), dan `retur`. Setiap perubahan status masuk log audit.
- **Penyajian bertahap:** item dikelompokkan per tahap; tahap berikutnya ditahan sampai pelayan memicunya.
- **Pembayaran:** tagihan ditutup, metode dipilih (tunai, QRIS, transfer, pecah), terkonfirmasi, struk dicetak; QRIS yang kedaluwarsa kembali menjadi terbuka.
- **Sinkron:** operasi lokal, antre, terkirim, diakui server; duplikat diabaikan lewat nomor urut perangkat, dan konflik (stok, harga berubah di sela waktu) ditandai untuk ditinjau, tidak pernah ditimpa diam-diam.
- **Giliran:** buka, menutup (hitung buta), tutup dengan selisih, lalu terkunci.
- **Cabut perangkat:** pemilik mencabut, server menolak sinkron berikutnya, dan tablet menghapus data lokalnya.

## Keamanan dan keandalan

- Otorisasi diperiksa di server untuk setiap permintaan dan di perangkat untuk tindakan lokal; peran dan batas berasal dari server.
- Token QR bertanda tangan per meja; PIN pemilik untuk void dan retur; PIN di-hash dan dibatasi lajunya.
- Uang disimpan sebagai bilangan bulat rupiah; pajak, biaya servis, dan pembulatan mengikuti satu urutan terdokumentasi.
- Data di tablet dienkripsi; akses perangkat bisa dicabut dari server.
- Sinkron idempoten per operasi, dan pesanan atau pembayaran tidak bisa hilang bila aplikasi ditutup di tengah proses.
- Pembayaran dari penyedia diverifikasi dan idempoten.
- Halaman pesan pelanggan dibatasi lajunya dan hanya membuka data meja itu sendiri.
- Cadangan harian terenkripsi dan uji pemulihan.

## Pengujian

- Tes unit pemecahan tagihan, pajak, biaya servis, dan pembulatan, serta urutan penerapannya.
- Tes berbasis properti untuk sinkronisasi: urutan operasi berbeda memberi hasil sama, dan memutar ulang operasi dua kali tidak mengubah apa pun.
- Tes konkurensi untuk item terakhir yang terjual dari dua perangkat, dan dua tablet yang menutup tagihan yang sama.
- Ketahanan saat internet putus di tengah transaksi dan saat printer gagal di tengah struk.
- Tes hak akses setiap peran terhadap setiap tindakan sensitif.
- Tes waktu nyata: pesanan baru muncul di layar dapur dan item habis hilang dari halaman pelanggan dalam hitungan detik.

## Fase pengembangan

1. Pemesanan, dapur, dan kasir tunai.
2. Offline dan sinkronisasi.
3. Pembayaran digital, printer, dan giliran.
4. Stok, resep, dan laporan.

## Penyesuaian

Nama usaha, logo, warna, menu, harga, opsi tambahan, nomor meja, pajak dan biaya servis, aturan promo, aturan loyalitas, dan format struk, lewat konfigurasi. Satu pemesan per instalasi, bukan multi-tenant.

## Status

Kerangka proyek sudah terpasang dan teruji: server Phoenix (`backend/`, dibangkitkan dengan LiveView dan Ecto untuk PostgreSQL) dengan tes bawaannya yang lulus, dan aplikasi tablet Flutter (`tablet/`) dengan tes widget yang lulus serta CI. Oban, Phoenix Channels, Drift dan SQLite, log sinkron, skema database, dan halaman pesan pelanggan belum diimplementasikan, dan belum ada satu pun fitur di atas. APK Android belum dibangun karena Android SDK tidak tersedia saat kerangka dibuat. Build aset front-end (Tailwind dan esbuild, yang diunduh Phoenix saat pertama dipakai) tidak dijalankan.

## Memulai

### Prasyarat

- Elixir 1.20+ dengan Erlang/OTP 29 (diuji dengan Elixir 1.20.5)
- PostgreSQL 17+ yang berjalan lokal
- Flutter 3.44+ (stable)

### 1. Backend (Phoenix)

```bash
cd backend
mix deps.get
mix test                       # membuat dan memigrasi database tes
mix phx.server                 # http://localhost:4000
```

Pengguna dan kata sandi database dibaca dari `PGUSER` dan `PGPASSWORD` (bawaan `postgres`/`postgres`) dan host dari `PGHOST`; lihat `.env.example`. Untuk database pengembangan jalankan `mix ecto.setup` lebih dulu.

### 2. Aplikasi kasir dan dapur

```bash
cd tablet
flutter pub get
flutter run                    # butuh tablet Android atau emulator yang terhubung
```

### Tes

```bash
cd backend && mix format --check-formatted && mix compile --warnings-as-errors && mix test
cd tablet && flutter analyze && flutter test
```

### Penerapan

Kontainerisasi dibuat manual di VPS dan bukan bagian repositori ini.

## Penulis

**Rizky Eka Haryadi**  
[GitHub](https://github.com/Rizky28eka) · [LinkedIn](https://www.linkedin.com/in/rizky28eka/) · [Portfolio](https://heyeka.io)
