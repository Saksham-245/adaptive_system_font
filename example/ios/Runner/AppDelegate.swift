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
    engineBridge.pluginRegistry.registrar(forPlugin: "NativeText")?
      .register(NativeTextFactory(), withId: "native-text")
  }
}

/// A plain UILabel, the reference the Flutter text should match.
class NativeTextFactory: NSObject, FlutterPlatformViewFactory {
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?)
    -> FlutterPlatformView
  {
    NativeText(args as? [String: Any] ?? [:])
  }
}

class NativeText: NSObject, FlutterPlatformView {
  private let label = UILabel()

  init(_ params: [String: Any]) {
    super.init()
    let size = CGFloat(params["size"] as? Double ?? 18)
    let weight: UIFont.Weight
    switch params["weight"] as? Int ?? 400 {
    case 500: weight = .medium
    case 700: weight = .bold
    default: weight = .regular
    }
    label.text = params["text"] as? String
    label.textColor = .black
    label.font =
      params["italic"] as? Bool == true
      ? .italicSystemFont(ofSize: size) : .systemFont(ofSize: size, weight: weight)
  }

  func view() -> UIView { label }
}
