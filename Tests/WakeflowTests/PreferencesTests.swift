import XCTest
import AppKit
import ServiceManagement
import Foundation

/// Tests for Wakeflow preference constants and UserDefaults persistence.
///
/// These tests are self-contained — they do not import the Wakeflow executable
/// target (which is an @main / app-entry-point target and cannot be imported),
/// so they replicate the public-facing key constants and verify the expected
/// behavior directly.
final class WakeflowPreferencesTests: XCTestCase {

    // MARK: - Key constant values
    // These must stay in sync with PreferencesWindowController.swift

    private let kStartActive     = "startActive"
    private let kPreventLidClose = "preventLidClose"

    // A separate suite name so tests never pollute the real app's UserDefaults.
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "com.wakeflow.tests")!
        defaults.removePersistentDomain(forName: "com.wakeflow.tests")
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: "com.wakeflow.tests")
        defaults = nil
        super.tearDown()
    }

    // MARK: - Key constant tests

    func testStartActiveKeyIsCorrectString() {
        XCTAssertEqual(kStartActive, "startActive",
            "kStartActive key must match the string stored in UserDefaults")
    }

    func testPreventLidCloseKeyIsCorrectString() {
        XCTAssertEqual(kPreventLidClose, "preventLidClose",
            "kPreventLidClose key must match the string stored in UserDefaults")
    }

    func testKeysDiffer() {
        XCTAssertNotEqual(kStartActive, kPreventLidClose,
            "The two preference keys must be distinct")
    }

    // MARK: - UserDefaults persistence

    func testStartActiveDefaultsToFalse() {
        // A fresh suite should have no value → bool(forKey:) returns false
        XCTAssertFalse(defaults.bool(forKey: kStartActive),
            "startActive should default to false when not set")
    }

    func testPreventLidCloseDefaultsToFalse() {
        XCTAssertFalse(defaults.bool(forKey: kPreventLidClose),
            "preventLidClose should default to false when not set")
    }

    func testSetStartActiveTrue() {
        defaults.set(true, forKey: kStartActive)
        XCTAssertTrue(defaults.bool(forKey: kStartActive))
    }

    func testSetStartActiveFalse() {
        defaults.set(true, forKey: kStartActive)
        defaults.set(false, forKey: kStartActive)
        XCTAssertFalse(defaults.bool(forKey: kStartActive))
    }

    func testSetPreventLidCloseTrue() {
        defaults.set(true, forKey: kPreventLidClose)
        XCTAssertTrue(defaults.bool(forKey: kPreventLidClose))
    }

    func testSetPreventLidCloseFalse() {
        defaults.set(true, forKey: kPreventLidClose)
        defaults.set(false, forKey: kPreventLidClose)
        XCTAssertFalse(defaults.bool(forKey: kPreventLidClose))
    }

    func testPreferencesAreIndependent() {
        defaults.set(true,  forKey: kStartActive)
        defaults.set(false, forKey: kPreventLidClose)

        XCTAssertTrue(defaults.bool(forKey: kStartActive))
        XCTAssertFalse(defaults.bool(forKey: kPreventLidClose))
    }

    func testPreferencesToggleIndependently() {
        defaults.set(false, forKey: kStartActive)
        defaults.set(true,  forKey: kPreventLidClose)

        XCTAssertFalse(defaults.bool(forKey: kStartActive))
        XCTAssertTrue(defaults.bool(forKey: kPreventLidClose))
    }

    func testOverwritingPreference() {
        defaults.set(true,  forKey: kStartActive)
        defaults.set(false, forKey: kStartActive)
        defaults.set(true,  forKey: kStartActive)

        XCTAssertTrue(defaults.bool(forKey: kStartActive),
            "Last write should win")
    }
}
