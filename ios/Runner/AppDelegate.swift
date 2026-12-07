import Flutter
import UIKit
import UserNotifications

#if canImport(AlarmKit)
import AlarmKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let iosAlarmChannelName = "com.motataiwadyouth.namaz_reminder/ios_alarm"
  private let fajrRequestId = "namaz_fajr_native_alarm"
  private let fajrCategoryId = "FAJR_ALARM_CATEGORY"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      let center = UNUserNotificationCenter.current()
      center.delegate = self
      registerAlarmCategories(center: center)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let registrar = engineBridge.applicationRegistrar
    let channel = FlutterMethodChannel(
      name: iosAlarmChannelName,
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handleAlarmMethodCall(call: call, result: result)
    }
  }

  private func registerAlarmCategories(center: UNUserNotificationCenter) {
    let snooze = UNNotificationAction(
      identifier: "FAJR_SNOOZE",
      title: "Snooze",
      options: []
    )
    let dismiss = UNNotificationAction(
      identifier: "FAJR_DISMISS",
      title: "Dismiss",
      options: [.destructive]
    )
    let category = UNNotificationCategory(
      identifier: fajrCategoryId,
      actions: [snooze, dismiss],
      intentIdentifiers: [],
      options: [.customDismissAction]
    )
    center.setNotificationCategories([category])
  }

  private func handleAlarmMethodCall(call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "checkPermissions":
      UNUserNotificationCenter.current().getNotificationSettings { settings in
        var alarmKitAvailable = false
        if #available(iOS 26.0, *) {
          #if canImport(AlarmKit)
          alarmKitAvailable = true
          #endif
        }
        let authorized = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
        var timeSensitive = false
        if #available(iOS 15.0, *) {
          timeSensitive = settings.timeSensitiveSetting == .enabled
        }
        DispatchQueue.main.async {
          result([
            "authorized": authorized,
            "timeSensitive": timeSensitive,
            "alarmKitAvailable": alarmKitAvailable
          ])
        }
      }

    case "scheduleFajrAlarm":
      guard let args = call.arguments as? [String: Any],
            let triggerMillis = args["triggerAtMillis"] as? NSNumber else {
        result(FlutterError(code: "INVALID_ARGS", message: "Missing triggerAtMillis", details: nil))
        return
      }
      let title = (args["title"] as? String) ?? "Fajr Wake-Up Alarm"
      let body = (args["body"] as? String) ?? "It is time for Fajr Salah."
      let triggerDate = Date(timeIntervalSince1970: triggerMillis.doubleValue / 1000.0)
      scheduleNotificationAlarm(date: triggerDate, title: title, body: body, result: result)

    case "cancelFajrAlarm":
      UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [fajrRequestId])
      result(true)

    case "triggerTestAlarm":
      let content = UNMutableNotificationContent()
      content.title = "Fajr Wake-Up Alarm (Test)"
      content.body = "Test Fajr reminder scheduled via native iOS notification channel."
      content.sound = .default
      content.categoryIdentifier = fajrCategoryId
      if #available(iOS 15.0, *) {
        content.interruptionLevel = .timeSensitive
      }
      let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
      let req = UNNotificationRequest(identifier: "namaz_fajr_test_alarm", content: content, trigger: trigger)
      UNUserNotificationCenter.current().add(req) { error in
        DispatchQueue.main.async {
          result(error == nil ? "ios_notification" : "error")
        }
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func scheduleNotificationAlarm(
    date: Date,
    title: String,
    body: String,
    result: @escaping FlutterResult
  ) {
    let center = UNUserNotificationCenter.current()
    center.removePendingNotificationRequests(withIdentifiers: [fajrRequestId])

    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default
    content.categoryIdentifier = fajrCategoryId
    if #available(iOS 15.0, *) {
      content.interruptionLevel = .timeSensitive
    }

    let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
    let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
    let req = UNNotificationRequest(identifier: fajrRequestId, content: content, trigger: trigger)

    center.add(req) { error in
      DispatchQueue.main.async {
        result(error == nil ? "ios_notification" : "error")
      }
    }
  }
}
