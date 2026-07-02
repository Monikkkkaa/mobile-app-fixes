import Flutter
import UIKit
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let controller = window?.rootViewController as? FlutterViewController {
      let phoneChannel = FlutterMethodChannel(
        name: "beyond100/phone",
        binaryMessenger: controller.binaryMessenger
      )
      phoneChannel.setMethodCallHandler { call, result in
        guard call.method == "openDialer" else {
          result(FlutterMethodNotImplemented)
          return
        }

        guard
          let arguments = call.arguments as? [String: Any],
          let phoneNumber = arguments["phoneNumber"] as? String,
          !phoneNumber.isEmpty
        else {
          result(
            FlutterError(
              code: "missing_number",
              message: "Care manager phone number is missing",
              details: nil
            )
          )
          return
        }

        guard let url = URL(string: "tel://\(phoneNumber)") else {
          result(
            FlutterError(
              code: "invalid_number",
              message: "Care manager phone number is invalid",
              details: nil
            )
          )
          return
        }

        UIApplication.shared.open(url)
        result(nil)
      }
    }

    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "wearables_periodic_sync",
      frequency: NSNumber(value: 15 * 60)
    )
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
