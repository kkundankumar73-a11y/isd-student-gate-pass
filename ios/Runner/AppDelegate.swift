import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "com.isddumka.isd_gate_pass/files",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "saveToDownloads" {
        guard let args = call.arguments as? [String: Any],
              let filename = args["filename"] as? String,
              let typedData = args["bytes"] as? FlutterStandardTypedData else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing filename or bytes", details: nil))
          return
        }
        do {
          let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
          let folder = docs.appendingPathComponent("ISD_Gate_Pass", isDirectory: true)
          try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
          let target = folder.appendingPathComponent(filename)
          try typedData.data.write(to: target, options: .atomic)
          result([
            "displayPath": "Files / On My iPhone / ISD Student Gate Pass / ISD_Gate_Pass/\(filename)",
            "uri": target.absoluteString
          ])
        } catch {
          result(FlutterError(code: "SAVE_FAILED", message: error.localizedDescription, details: nil))
        }
      } else {
        result(false)
      }
    }
  }
}
