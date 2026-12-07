# Browser & PWA Notification Limitations

- **No Background AlarmManager on Web:** Web browsers (iOS Safari, Android Chrome, Desktop) cannot run Android-style `AlarmManager.setAlarmClock()` background alarms or ring full-screen when the browser/PWA is closed.
- **In-App Reminders & Web Notifications:** While the PWA is open, Namaz Reminder displays live countdowns and can trigger browser `Notification` alerts after you grant permission.
- **iPhone Web Push:** iOS requires the PWA to be installed to the Home Screen (iOS 16.4+) and requires an external VAPID push server for closed-app delivery. No external push server is used here to keep your data 100% private with zero server tracking.
- **Need Guaranteed Fajr Wake-Up Alarms?** Android users should install the native `Namaz-Reminder.apk` from `https://distribution-ivory.vercel.app`.
