# Namaz Reminder — Progressive Web App (PWA)

**Application:** Namaz Reminder (`short_name`: `Namaz`)  
**Developer:** MotaTaiwad Youth  
**Support:** [saadsema41@gmail.com](mailto:saadsema41@gmail.com)  
**PWA URL:** `https://distribution-ivory.vercel.app/app/`

## Overview

The **Namaz Reminder PWA** brings the core Flutter application to **iPhone Safari**, **Android Chrome/Edge**, and **Desktop browsers** directly from the official website—built and deployed entirely from Windows 11 without requiring a MacBook, Xcode, or an Apple Developer membership.

## Architecture

- **Shared Flutter UI & Business Logic:** Reuses the exact Flutter Material 3 / Midnight Teal / Antique Gold interface, `adhan` astronomical prayer engine, `hijri` calendar, `HadithService`, `StatisticsService`, and Riverpod state management.
- **Web Persistence (`IndexedDB`):** Uses `namaz_reminder_db` (`version: 1`) with object stores (`kv`, `daily_prayer_records`, `fajr_records`, `reminder_favourites`) and a `localStorage` fallback.
- **Service Worker (`/app/sw.js`):** Caches the app shell and assets for offline launch with an `/app/offline.html` fallback.
- **Android Native Preservation:** All Android SQLite, Kotlin `AlarmManager`, and `BootReceiver` implementations remain untouched in `*_io.dart` and `android/`.
