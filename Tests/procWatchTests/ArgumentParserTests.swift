import XCTest
@testable import procWatchCore

final class ArgumentParserTests: XCTestCase {

    // MARK: - Names only

    func testNamesOnly() {
        let result = ArgumentParser.parse(["Xcode", "Safari"])
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.processNames, ["Xcode", "Safari"])
        XCTAssertEqual(result?.interval, 1.0)
    }

    // MARK: - Interval flag

    func testIntervalFlagBeforeNames() {
        let result = ArgumentParser.parse(["--interval", "0.5", "Xcode"])
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.processNames, ["Xcode"])
        XCTAssertEqual(result?.interval, 0.5)
    }

    func testIntervalFlagAfterNames() {
        let result = ArgumentParser.parse(["Xcode", "--interval", "2"])
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.processNames, ["Xcode"])
        XCTAssertEqual(result?.interval, 2.0)
    }

    func testIntervalFlagBetweenNames() {
        let result = ArgumentParser.parse(["Xcode", "--interval", "3", "Safari"])
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.processNames, ["Xcode", "Safari"])
        XCTAssertEqual(result?.interval, 3.0)
    }

    // MARK: - Help / version return nil

    func testHelpReturnsNil() {
        let result = ArgumentParser.parse(["--help"])
        XCTAssertNil(result)
    }

    func testVersionReturnsNil() {
        let result = ArgumentParser.parse(["--version"])
        XCTAssertNil(result)
    }

    // MARK: - Error cases return nil

    func testInvalidIntervalReturnsNil() {
        let result = ArgumentParser.parse(["--interval", "abc", "Xcode"])
        XCTAssertNil(result)
    }

    func testMissingIntervalValueReturnsNil() {
        let result = ArgumentParser.parse(["Xcode", "--interval"])
        XCTAssertNil(result)
    }

    func testZeroIntervalReturnsNil() {
        let result = ArgumentParser.parse(["--interval", "0", "Xcode"])
        XCTAssertNil(result)
    }

    func testUnknownFlagReturnsNil() {
        let result = ArgumentParser.parse(["--unknown"])
        XCTAssertNil(result)
    }

    // MARK: - Empty args

    func testEmptyArgsReturnsEmptyNames() {
        let result = ArgumentParser.parse([])
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.processNames, [])
        XCTAssertEqual(result?.interval, 1.0)
    }
}
