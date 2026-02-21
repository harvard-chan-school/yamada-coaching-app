import Foundation
import SnapshotTesting
import SwiftUI
import UIKit
import XCTest

/// Snapshot record mode is opt-in via env vars:
/// - SNAPSHOT_RECORD=1 (project-local)
/// - SNAPSHOT_TESTING_RECORD=all (upstream SnapshotTesting style)
enum SnapshotTestConfig {
  static var recordMode: SnapshotTestingConfiguration.Record {
    let env = ProcessInfo.processInfo.environment
    if env["SNAPSHOT_RECORD"] == "1" {
      return .all
    }
    if let recordMode = env["SNAPSHOT_TESTING_RECORD"]?.lowercased() {
      if let explicitMode = SnapshotTestingConfiguration.Record(rawValue: recordMode) {
        return explicitMode
      }
      if recordMode == "1" || recordMode == "true" {
        return .all
      }
    }
    return .missing
  }
}

private enum SnapshotDefaultsKey {
  static let voiceDataEnabled = "settings_voice_data_enabled"
  static let voiceMetaEnabled = "settings_voice_meta_enabled"
  static let referenceDateISO8601 = "snapshot_reference_date_iso8601"
}

/// Common XCTest base that applies SnapshotTesting configuration per test.
@MainActor
class SnapshotTestCase: XCTestCase {
  override func setUp() {
    super.setUp()

    let defaults = UserDefaults.standard
    // Keep snapshots deterministic regardless of locally persisted privacy settings.
    defaults.set(true, forKey: SnapshotDefaultsKey.voiceDataEnabled)
    defaults.set(true, forKey: SnapshotDefaultsKey.voiceMetaEnabled)
    defaults.set("2026-02-19T08:00:00Z", forKey: SnapshotDefaultsKey.referenceDateISO8601)
  }

  override func tearDown() {
    let defaults = UserDefaults.standard
    defaults.removeObject(forKey: SnapshotDefaultsKey.voiceDataEnabled)
    defaults.removeObject(forKey: SnapshotDefaultsKey.voiceMetaEnabled)
    defaults.removeObject(forKey: SnapshotDefaultsKey.referenceDateISO8601)
    super.tearDown()
  }

  override func invokeTest() {
    withSnapshotTesting(record: SnapshotTestConfig.recordMode) {
      super.invokeTest()
    }
  }

  func makeHostingController<V: View>(
    _ view: V,
    size: CGSize = CGSize(width: 393, height: 852)
  ) -> UIHostingController<AnyView> {
    let deterministicView = AnyView(
      view
        .environment(\.locale, Locale(identifier: "en_US_POSIX"))
        .environment(\.timeZone, TimeZone(secondsFromGMT: 0) ?? .current)
        .environment(\.calendar, Calendar(identifier: .gregorian))
        .environment(\.layoutDirection, .leftToRight)
        .environment(\.dynamicTypeSize, .medium)
        .environment(\.colorScheme, .light)
    )

    let controller = UIHostingController(rootView: deterministicView)
    controller.overrideUserInterfaceStyle = .light
    controller.view.backgroundColor = UIColor.systemBackground
    controller.view.frame = CGRect(origin: .zero, size: size)
    controller.view.layoutIfNeeded()
    return controller
  }
}
