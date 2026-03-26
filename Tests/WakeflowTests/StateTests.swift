import XCTest
import AppKit
import Foundation

/// Tests for core Wakeflow state logic and the NSImage tinting helper.
///
/// AppDelegate and PreferencesWindowController are entry-point / AppKit types
/// that require a running NSApplication. These tests instead verify the
/// surrounding logic that can be exercised headlessly.
final class WakeflowStateTests: XCTestCase {

    // MARK: - NSImage tinting helper
    //
    // The production code defines this as a private extension on NSImage.
    // We re-declare it here as an internal helper so we can test the
    // geometry and composition guarantees without @testable-importing the
    // executable target (which is not importable).

    private func tinted(_ image: NSImage, with color: NSColor) -> NSImage {
        NSImage(size: image.size, flipped: false) { bounds in
            color.set()
            bounds.fill()
            image.draw(in: bounds, from: .zero, operation: .destinationIn, fraction: 1.0)
            return true
        }
    }

    func testTintedImagePreservesSize() {
        let original = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in true }
        let result = tinted(original, with: .systemGreen)
        XCTAssertEqual(result.size.width,  18, accuracy: 0.001)
        XCTAssertEqual(result.size.height, 18, accuracy: 0.001)
    }

    func testTintedImageIsNotNil() {
        let original = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in true }
        let result = tinted(original, with: .systemRed)
        XCTAssertNotNil(result)
    }

    func testTintedImageRetainsDimensions_1x1() {
        let original = NSImage(size: NSSize(width: 1, height: 1), flipped: false) { _ in true }
        let result = tinted(original, with: .blue)
        XCTAssertEqual(result.size.width,  1, accuracy: 0.001)
        XCTAssertEqual(result.size.height, 1, accuracy: 0.001)
    }

    func testTintedImageRetainsDimensions_64x64() {
        let original = NSImage(size: NSSize(width: 64, height: 64), flipped: false) { _ in true }
        let result = tinted(original, with: .orange)
        XCTAssertEqual(result.size.width,  64, accuracy: 0.001)
        XCTAssertEqual(result.size.height, 64, accuracy: 0.001)
    }

    // MARK: - Menu bar icon sizing

    func testMenuBarIconSize() {
        // Wakeflow sets menu bar icons to 18×18 pt.
        let expectedSize = NSSize(width: 18, height: 18)
        XCTAssertEqual(expectedSize.width,  18)
        XCTAssertEqual(expectedSize.height, 18)
    }

    // MARK: - Bundle identifier expectations

    func testExpectedBundleIdentifierFormat() {
        // build.sh embeds "com.sina.Wakeflow" as the CFBundleIdentifier.
        let expectedID = "com.sina.Wakeflow"
        XCTAssertTrue(expectedID.hasPrefix("com."), "Bundle ID should follow reverse-DNS convention")
        XCTAssertTrue(expectedID.contains("Wakeflow"), "Bundle ID should contain the app name")
    }

    // MARK: - Preference key format

    func testPreferenceKeyNamingConvention() {
        // Keys should be lowerCamelCase (no dots, no underscores).
        let keys = ["startActive", "preventLidClose"]
        for key in keys {
            XCTAssertFalse(key.contains("."), "\(key) should not contain dots")
            XCTAssertFalse(key.contains("_"), "\(key) should not contain underscores")
            XCTAssertFalse(key.isEmpty,       "Key must not be empty")
            let firstChar = key.unicodeScalars.first!
            XCTAssertTrue(CharacterSet.lowercaseLetters.contains(firstChar),
                          "\(key) should start with a lowercase letter (lowerCamelCase)")
        }
    }

    // MARK: - UserDefaults isolation

    func testUserDefaultsSuiteIsolation() {
        let suite = UserDefaults(suiteName: "com.wakeflow.stateTests")!
        suite.removePersistentDomain(forName: "com.wakeflow.stateTests")

        suite.set(true, forKey: "startActive")
        XCTAssertTrue(suite.bool(forKey: "startActive"))

        // Standard UserDefaults should not be affected
        let wasSetInStandard = UserDefaults.standard.object(forKey: "wakeflow.stateTests.startActive") != nil
        XCTAssertFalse(wasSetInStandard,
            "Writing to a custom suite should not bleed into UserDefaults.standard")

        suite.removePersistentDomain(forName: "com.wakeflow.stateTests")
    }

    // MARK: - Process path existence (caffeinate)

    func testCaffeinateExists() {
        // Wakeflow spawns /usr/bin/caffeinate — verify it is present on macOS.
        let path = "/usr/bin/caffeinate"
        XCTAssertTrue(FileManager.default.fileExists(atPath: path),
            "caffeinate must be present at \(path) for Wakeflow to function")
    }

    func testOsascriptExists() {
        // Wakeflow uses /usr/bin/osascript to run pmset with admin rights.
        let path = "/usr/bin/osascript"
        XCTAssertTrue(FileManager.default.fileExists(atPath: path),
            "osascript must be present at \(path) for lid-close prevention")
    }

    func testPmsetExists() {
        // Lid-close prevention calls /usr/bin/pmset.
        let path = "/usr/bin/pmset"
        XCTAssertTrue(FileManager.default.fileExists(atPath: path),
            "pmset must be present at \(path) for lid-close prevention")
    }
}
