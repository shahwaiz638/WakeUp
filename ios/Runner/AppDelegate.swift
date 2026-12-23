import Flutter
import UIKit
import UserNotifications
import alarm

#if canImport(AlarmKit)
import AlarmKit
import AppIntents
import SwiftUI
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var alarmKitChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Needed by the alarm plugin: show alarm notifications and keep alarms checked in the background.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    SwiftAlarmPlugin.registerBackgroundTasks()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Bridge used by lib/ios_alarms.dart for Lock Screen alarms (iOS 26+).
    let channel = FlutterMethodChannel(
      name: "wakey/alarmkit",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      #if canImport(AlarmKit)
      if #available(iOS 26.0, *) {
        WakeyAlarmKit.handle(call, result: result)
        return
      }
      #endif
      result(false)
    }
    alarmKitChannel = channel
  }
}

#if canImport(AlarmKit)

/// AlarmKit needs a metadata type; Wakey has nothing extra to store.
@available(iOS 26.0, *)
struct WakeyAlarmData: AlarmMetadata {}

/// Runs when "Solve puzzle" is tapped on the Lock Screen alert: opens Wakey.
/// The app then sees the unsolved alarm and shows the puzzle.
@available(iOS 26.0, *)
struct OpenWakeyIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Solve puzzle"
  static let description = IntentDescription("Opens Wakey so you can solve the puzzle.")
  static let openAppWhenRun: Bool = true

  @Parameter(title: "alarmID")
  var alarmID: String

  init(alarmID: String) {
    self.alarmID = alarmID
  }

  init() {
    self.alarmID = ""
  }

  func perform() async throws -> some IntentResult {
    .result()
  }
}

@available(iOS 26.0, *)
enum WakeyAlarmKit {
  static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    let ids = args["ids"] as? [String] ?? []

    switch call.method {
    case "schedule":
      let times = (args["times"] as? [NSNumber] ?? []).map { $0.doubleValue }
      let title = args["title"] as? String ?? "Wake up"
      Task {
        let ok = await schedule(ids: ids, times: times, title: title)
        DispatchQueue.main.async { result(ok) }
      }
    case "cancel":
      cancel(ids: ids)
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  static func cancel(ids: [String]) {
    for idString in ids {
      if let id = UUID(uuidString: idString) {
        try? AlarmManager.shared.cancel(id: id)
      }
    }
  }

  static func schedule(ids: [String], times: [Double], title: String) async -> Bool {
    let manager = AlarmManager.shared
    do {
      if manager.authorizationState != .authorized {
        let state = try await manager.requestAuthorization()
        if state != .authorized { return false }
      }
    } catch {
      return false
    }

    var allScheduled = true
    for (index, idString) in ids.enumerated() {
      guard index < times.count, let id = UUID(uuidString: idString) else { continue }
      try? manager.cancel(id: id)

      let date = Date(timeIntervalSince1970: times[index] / 1000.0)
      if date <= Date() { continue }

      let stopButton = AlarmButton(
        text: "Mute",
        textColor: .white,
        systemImageName: "speaker.slash.fill"
      )
      let openButton = AlarmButton(
        text: "Solve puzzle",
        textColor: .white,
        systemImageName: "puzzlepiece.fill"
      )
      let alert = AlarmPresentation.Alert(
        title: LocalizedStringResource(stringLiteral: title),
        stopButton: stopButton,
        secondaryButton: openButton,
        secondaryButtonBehavior: .custom
      )
      let attributes = AlarmAttributes<WakeyAlarmData>(
        presentation: AlarmPresentation(alert: alert),
        metadata: WakeyAlarmData(),
        tintColor: Color.pink
      )
      let configuration = AlarmManager.AlarmConfiguration<WakeyAlarmData>(
        schedule: .fixed(date),
        attributes: attributes,
        secondaryIntent: OpenWakeyIntent(alarmID: idString)
      )
      do {
        _ = try await manager.schedule(id: id, configuration: configuration)
      } catch {
        allScheduled = false
      }
    }
    return allScheduled
  }
}

#endif
