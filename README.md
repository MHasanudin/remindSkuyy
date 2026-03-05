# RemindSkuyy

App Flutter untuk mencatat hutang dan memberikan reminder sebelum tanggal jatuh tempo.

## Fitur MVP

- Tambah, edit, hapus data hutang.
- Tandai hutang sebagai lunas / belum lunas.
- Simpan data lokal (offline) dengan `SharedPreferences`.
- Reminder notifikasi lokal sebelum jatuh tempo.
- Ringkasan jumlah hutang aktif dan jatuh tempo dekat.

## Struktur Folder Utama

```
lib/
	app.dart
	main.dart
	core/
		utils/
			formatters.dart
	data/
		models/
			debt_item.dart
		repositories/
			debt_repository.dart
	features/
		debts/
			controllers/
				debt_controller.dart
			pages/
				debt_form_page.dart
				debt_list_page.dart
	services/
		notification_service.dart
```

## Menjalankan Project

1. Install dependency:

	 ```bash
	 flutter pub get
	 ```

2. Jalankan di device/emulator:

	 ```bash
	 flutter run
	 ```

## Catatan

- Saat pertama kali app dibuka, izinkan notifikasi agar reminder bekerja.
- Reminder dijadwalkan sebelum jatuh tempo (default: H-1; fallback H-2 jam jika mepet).
