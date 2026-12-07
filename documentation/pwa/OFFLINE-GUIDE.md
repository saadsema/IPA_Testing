# Offline Usage Guide — Namaz Reminder PWA

- **Initial Load:** Open `https://distribution-ivory.vercel.app/app/` once with an internet connection so the Service Worker (`/app/sw.js`) caches the Flutter Web app shell, fonts, and bundled Hadith dataset.
- **Offline Prayer Calculation:** Prayer timings (`Fajr`, `Sunrise`, `Dhuhr`, `Asr`, `Maghrib`, `Isha`) are calculated 100% locally on your device using the `adhan` engine—no internet required.
- **Persistent IndexedDB Storage:** Your profile, city coordinates, calculation method, Madhab, Salah tracker records, and favourite Hadiths persist across reloads in `namaz_reminder_db`.
- **Portable Backups:** Use **Settings → Export JSON Backup** and **Restore from JSON Backup** to transfer records across devices.
