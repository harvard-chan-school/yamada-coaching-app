import Foundation

enum RuntimeEnvironment {
  /// True when the app process is hosted by XCTest (unit/UI tests).
  static var isRunningUnderXCTest: Bool {
    if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
      return true
    }
    return NSClassFromString("XCTestCase") != nil
  }
}
