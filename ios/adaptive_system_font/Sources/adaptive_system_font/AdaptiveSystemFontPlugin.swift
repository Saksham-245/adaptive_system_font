import Flutter
import UIKit

/// iOS has no user-selectable system font, and Flutter already draws with San
/// Francisco, so this always reports the stock font and sends no font files.
public class AdaptiveSystemFontPlugin: NSObject, FlutterPlugin, AdaptiveSystemFontHostApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    AdaptiveSystemFontHostApiSetup.setUp(
      binaryMessenger: registrar.messenger(), api: AdaptiveSystemFontPlugin())
  }

  func getSystemFont(knownFingerprint: String?) throws -> SystemFontInfo {
    let fingerprint = UIFont.systemFont(ofSize: 17).familyName
    return SystemFontInfo(
      sdkInt: Int64(ProcessInfo.processInfo.operatingSystemVersion.majorVersion),
      isStockFont: true,
      faces: [],
      fingerprint: fingerprint,
      unchanged: fingerprint == knownFingerprint)
  }
}
