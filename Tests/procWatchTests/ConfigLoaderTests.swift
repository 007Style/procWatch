import XCTest
@testable import procWatchCore

final class ConfigLoaderTests: XCTestCase {

    // MARK: - Happy path

    func testHappyPath() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(UUID().uuidString)
        let content = """
        Xcode
        # this is a comment
        Safari

        """
        try content.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }

        let names = ConfigLoader.load(from: url.path)
        XCTAssertEqual(names, ["Xcode", "Safari"])
    }

    // MARK: - Missing file

    func testMissingFile() {
        let fakePath = "/tmp/procwatch-does-not-exist-\(UUID().uuidString)"
        let names = ConfigLoader.load(from: fakePath)
        XCTAssertEqual(names, [])
    }

    // MARK: - All comment lines

    func testCommentLines() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(UUID().uuidString)
        let content = """
        # first comment
        # second comment
        # third comment
        """
        try content.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }

        let names = ConfigLoader.load(from: url.path)
        XCTAssertEqual(names, [])
    }

    // MARK: - Whitespace trimming

    func testWhitespaceTrimming() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(UUID().uuidString)
        let content = "  Xcode  \n  Safari  \n"
        try content.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }

        let names = ConfigLoader.load(from: url.path)
        XCTAssertEqual(names, ["Xcode", "Safari"])
    }
}
