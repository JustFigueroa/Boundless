import Flutter
import UIKit
import EventKit
import EventKitUI

@main
@objc class AppDelegate: FlutterAppDelegate, EKEventEditViewDelegate {
  private let eventStore = EKEventStore()
  private var pendingCalendarResult: FlutterResult?
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      FlutterMethodChannel(name: "church.boundless.connect/calendar", binaryMessenger: controller.binaryMessenger)
        .setMethodCallHandler { [weak self] call, result in
          guard call.method == "add" else { result(FlutterMethodNotImplemented); return }
          self?.addEvent(call.arguments, result: result)
        }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func addEvent(_ arguments: Any?, result: @escaping FlutterResult) {
    guard pendingCalendarResult == nil,
      let args = arguments as? [String: Any], let start = args["start"] as? NSNumber,
      let end = args["end"] as? NSNumber else {
      result(FlutterError(code: "CALENDAR_BUSY", message: "Calendar unavailable", details: nil)); return
    }
    let presentEditor = { [weak self] in
      DispatchQueue.main.async {
        guard let self = self, let presenter = self.window?.rootViewController else {
          result(FlutterError(code: "CALENDAR_UNAVAILABLE", message: "Calendar unavailable", details: nil)); return
        }
        let event = EKEvent(eventStore: self.eventStore)
        event.title = args["title"] as? String
        event.notes = args["description"] as? String
        event.location = args["location"] as? String
        event.startDate = Date(timeIntervalSince1970: start.doubleValue / 1000)
        event.endDate = Date(timeIntervalSince1970: end.doubleValue / 1000)
        event.addAlarm(EKAlarm(relativeOffset: -1800))
        let editor = EKEventEditViewController()
        editor.eventStore = self.eventStore
        editor.event = event
        editor.editViewDelegate = self
        self.pendingCalendarResult = result
        presenter.present(editor, animated: true)
      }
    }
    if #available(iOS 17.0, *) { presentEditor() }
    else {
      eventStore.requestAccess(to: .event) { granted, _ in
        if granted { presentEditor() }
        else { DispatchQueue.main.async { result(FlutterError(code: "PERMISSION_DENIED", message: "Calendar permission denied", details: nil)) } }
      }
    }
  }

  func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
    controller.dismiss(animated: true)
    pendingCalendarResult?(action == .saved)
    pendingCalendarResult = nil
  }
}
