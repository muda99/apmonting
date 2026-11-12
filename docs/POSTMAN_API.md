# Dokumentasi Postman API AP Monting

File koleksi Postman tersedia di `docs/APMonting.postman_collection.json`.

## Base URL

- API utama: `https://kithadev.my.id/monting/api`
- URL eksternal nilai gizi: `https://nilaigizi.com`

## Cara Pakai

1. Buka Postman.
2. Pilih **Import**.
3. Import file `docs/APMonting.postman_collection.json`.
4. Buka tab **Variables** pada collection.
5. Sesuaikan variable seperti `user_id`, `pasien_id`, `nutrisi_id`, `provinsi_id`, `kota_id`, `kecamatan_id`, `desa_id`, dan `tanggal`.
6. Jalankan request sesuai folder: Auth & User, Wilayah, Pasien & Rekam Medis, Stunting & Z-Score, Nutrisi & Gizi, Nilai Rujuk.

## Catatan

- Domain/base URL diambil dari source code aplikasi Flutter.
- Beberapa endpoint memakai `multipart/form-data`, beberapa memakai `application/x-www-form-urlencoded`, dan beberapa memakai JSON sesuai implementasi di aplikasi.
- Contoh nilai parameter perlu disesuaikan dengan data asli dari server.
