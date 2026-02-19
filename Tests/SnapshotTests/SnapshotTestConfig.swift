import Foundation
import SnapshotTesting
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
  }

  override func tearDown() {
    let defaults = UserDefaults.standard
    defaults.removeObject(forKey: SnapshotDefaultsKey.voiceDataEnabled)
    defaults.removeObject(forKey: SnapshotDefaultsKey.voiceMetaEnabled)
    super.tearDown()
  }

  override func invokeTest() {
    withSnapshotTesting(record: SnapshotTestConfig.recordMode) {
      super.invokeTest()
    }
  }
}
