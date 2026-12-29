import ActivityKit
import Flutter
import GoogleMaps
import UIKit
import UserNotifications

// MARK: - LiveActivityAttributes
// Định nghĩa trong Runner target — trùng tên + layout với Extension, ActivityKit match theo Codable.
@available(iOS 17.0, *)
struct LiveActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var status: String
        var eta: String
        var progress: Double
    }
    var title: String
    var subtitle: String
    var icon: String
    var accentColor: Int      // ARGB
    var backgroundColor: Int  // ARGB
    var textColor: Int        // ARGB
    var etaLabel: String
}

// MARK: - AppDelegate

@main
@objc class AppDelegate: FlutterAppDelegate {

    // Lưu [String: Any] tránh @available trên stored property.
    private var liveActivities: [String: Any] = [:]
    private var notifEvents: FlutterMethodChannel?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        GMSServices.provideAPIKey("AIzaSyAZXckNX4q4JSz30_6b2BvdDMUT-JzrUNM")
        GeneratedPluginRegistrant.register(with: self)

        if let registrar = self.registrar(forPlugin: "ScannerBridge") {
            ScannerBridge.shared.register(with: registrar)
        }

        if let registrar = self.registrar(forPlugin: "NativeBridgeDemo") {
            NativeBridgeDemo.register(with: registrar)
        }

        if let registrar = self.registrar(forPlugin: "CustomNotificationEvents") {
            notifEvents = FlutterMethodChannel(
                name: "com.learnflutter/custom_notification", binaryMessenger: registrar.messenger()
            )
        }

        UNUserNotificationCenter.current().delegate = self

        // Live Activity bridge
        if let controller = window?.rootViewController as? FlutterViewController {
            let channel = FlutterMethodChannel(
                name: "live_activity",
                binaryMessenger: controller.binaryMessenger
            )
            channel.setMethodCallHandler { [weak self] call, result in
                guard let self else { return }
                let args = call.arguments as? [String: Any]
                switch call.method {
                case "start":    self.startLiveActivity(args: args, result: result)
                case "update":   self.updateLiveActivity(args: args, result: result)
                case "end":      self.endLiveActivity(args: args, result: result)
                case "areEnabled":
                    if #available(iOS 17.0, *) {
                        result(ActivityAuthorizationInfo().areActivitiesEnabled)
                    } else {
                        result(false)
                    }
                default:
                    result(FlutterMethodNotImplemented)
                }
            }
        }

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    // MARK: - URL Scheme (Share Extension → app)

    override func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        // learnflutter://shared — triggered by ShareViewController after saving to App Group
        if url.scheme == "learnflutter" && url.host == "shared" {
            return true // receive_sharing_intent handles reading the data
        }
        return super.application(app, open: url, options: options)
    }

    // MARK: - Live Activity handlers

    private func startLiveActivity(args: [String: Any]?, result: @escaping FlutterResult) {
        guard #available(iOS 17.0, *) else { result(nil); return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { result(nil); return }

        let attrs = LiveActivityAttributes(
            title: args?["title"] as? String ?? "",
            subtitle: args?["subtitle"] as? String ?? "",
            icon: args?["icon"] as? String ?? "bicycle.circle.fill",
            accentColor: args?["accentColor"] as? Int ?? 0xFF007AFF,
            backgroundColor: args?["backgroundColor"] as? Int ?? 0xFFFFFFFF,
            textColor: args?["textColor"] as? Int ?? 0xFF000000,
            etaLabel: args?["etaLabel"] as? String ?? "còn lại"
        )
        let initialState = LiveActivityAttributes.ContentState(
            status: "Đang chuẩn bị",
            eta: "--",
            progress: 0.0
        )
        do {
            let activity = try Activity<LiveActivityAttributes>.request(
                attributes: attrs,
                content: ActivityContent(state: initialState, staleDate: nil),
                pushType: nil
            )
            liveActivities[activity.id] = activity
            result(activity.id)
        } catch {
            result(FlutterError(code: "START_FAILED", message: error.localizedDescription, details: nil))
        }
    }

    private func updateLiveActivity(args: [String: Any]?, result: @escaping FlutterResult) {
        guard #available(iOS 17.0, *) else { result(nil); return }
        guard let id = args?["id"] as? String,
              let activity = liveActivities[id] as? Activity<LiveActivityAttributes> else {
            result(nil); return
        }
        let newState = LiveActivityAttributes.ContentState(
            status: args?["status"] as? String ?? "",
            eta: args?["eta"] as? String ?? "",
            progress: args?["progress"] as? Double ?? 0.0
        )
        Task {
            await activity.update(ActivityContent(state: newState, staleDate: nil))
            result(nil)
        }
    }

    private func endLiveActivity(args: [String: Any]?, result: @escaping FlutterResult) {
        guard #available(iOS 17.0, *) else { result(nil); return }
        guard let id = args?["id"] as? String,
              let activity = liveActivities[id] as? Activity<LiveActivityAttributes> else {
            result(nil); return
        }
        Task {
            await activity.end(dismissalPolicy: .immediate)
            self.liveActivities.removeValue(forKey: id)
            result(nil)
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    override func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        NSLog("🟡 willPresent category='%@' title='%@'",
              notification.request.content.categoryIdentifier,
              notification.request.content.title)
        if #available(iOS 14.0, *) {
            completionHandler([.banner, .sound, .badge, .list])
        } else {
            completionHandler([.alert, .sound, .badge])
        }
    }

    override func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let action   = response.actionIdentifier
        let category = response.notification.request.content.categoryIdentifier
        NSLog("🟢 didReceive action='%@' category='%@'", action, category)

        // "NOTIF_EVT_<kind>_<value>" from NotificationContent: send to CustomNotificationService.
        if action.hasPrefix("NOTIF_EVT_") {
            let parts = action.dropFirst("NOTIF_EVT_".count).split(separator: "_", maxSplits: 1).map(String.init)
            let text = (response as? UNTextInputNotificationResponse)?.userText
            notifEvents?.invokeMethod("onEvent", arguments: [
                "id": Int(response.notification.request.identifier) ?? -1,
                "kind": parts.first ?? "",
                "value": text ?? (parts.count > 1 ? parts[1] : ""),
            ])
            completionHandler()
            return
        }
        // Lets the plugins (flutter_local_notifications, Firebase) report the tap to Dart.
        super.userNotificationCenter(center, didReceive: response, withCompletionHandler: completionHandler)
    }
}

// MARK: - lib/features/native_bridge: battery events and a native button

enum NativeBridgeDemo {
    static func register(with registrar: FlutterPluginRegistrar) {
        FlutterEventChannel(name: "learnflutter/battery", binaryMessenger: registrar.messenger())
            .setStreamHandler(BatteryEvents())
        registrar.register(NativeButtonFactory(), withId: "learnflutter/native_button")
    }
}

private final class BatteryEvents: NSObject, FlutterStreamHandler {
    private var observers: [NSObjectProtocol] = []

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        let send = {
            // -1 when unknown, as on the simulator.
            let percent = device.batteryLevel < 0 ? -1 : Int((device.batteryLevel * 100).rounded())
            let isCharging = device.batteryState == .charging || device.batteryState == .full
            events(["percent": percent, "isCharging": isCharging])
        }
        for name in [UIDevice.batteryLevelDidChangeNotification, UIDevice.batteryStateDidChangeNotification] {
            observers.append(
                NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in send() }
            )
        }
        send()
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        UIDevice.current.isBatteryMonitoringEnabled = false
        return nil
    }
}

private final class NativeButtonFactory: NSObject, FlutterPlatformViewFactory {
    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol { FlutterStandardMessageCodec.sharedInstance() }

    func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
        NativeButton(frame: frame, label: (args as? [String: Any])?["label"] as? String ?? "")
    }
}

private final class NativeButton: NSObject, FlutterPlatformView {
    private let button = UIButton(type: .system)
    private let label: String
    private var taps = 0

    init(frame: CGRect, label: String) {
        self.label = label
        super.init()
        button.frame = frame
        button.setTitle(label, for: .normal)
        button.addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }

    func view() -> UIView { button }

    @objc private func tapped() {
        taps += 1
        button.setTitle("\(label): \(taps)", for: .normal)
    }
}
