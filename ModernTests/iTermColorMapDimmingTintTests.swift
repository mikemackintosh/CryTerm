//
//  iTermColorMapDimmingTintTests.swift
//  ModernTests
//
//  Tests that iTermColorMap dims toward its dimmingGrayLevel: neutral gray by
//  default, black or white when the Dim toward setting says so.
//

import XCTest
@testable import iTerm2SharedARC

final class iTermColorMapDimmingTintTests: XCTestCase {
    private let black = NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 1)
    private let white = NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)

    private func makeMap(grayLevel: Double?) -> iTermColorMap {
        let map = iTermColorMap()
        map.setColor(black, forKey: Int32(kColorMapBackground))
        map.dimmingAmount = 0.5
        if let grayLevel {
            map.dimmingGrayLevel = grayLevel
        }
        return map
    }

    private func red(_ color: NSColor?) -> CGFloat {
        return color?.usingColorSpace(.sRGB)?.redComponent ?? -1
    }

    func testDefaultDimsTowardNeutralGray() {
        let map = makeMap(grayLevel: nil)
        XCTAssertEqual(map.dimmingGrayLevel, 0.5)
        XCTAssertEqual(red(map.processedBackgroundColor(forBackgroundColor: black)), 0.25, accuracy: 0.01)
        XCTAssertEqual(red(map.processedTextColor(forTextColor: white,
                                                  overBackgroundColor: black,
                                                  disableMinimumContrast: true)), 0.75, accuracy: 0.01)
    }

    func testBlackLeavesDarkBackgroundAloneAndDarkensText() {
        let map = makeMap(grayLevel: 0)
        XCTAssertEqual(red(map.processedBackgroundColor(forBackgroundColor: black)), 0, accuracy: 0.01)
        XCTAssertEqual(red(map.processedTextColor(forTextColor: white,
                                                  overBackgroundColor: black,
                                                  disableMinimumContrast: true)), 0.5, accuracy: 0.01)
        XCTAssertEqual(red(map.color(byDimmingTextColor: white)), 0.5, accuracy: 0.01)
    }

    func testWhiteLightensBackgroundAndLeavesWhiteTextAlone() {
        let map = makeMap(grayLevel: 1)
        XCTAssertEqual(red(map.processedBackgroundColor(forBackgroundColor: black)), 0.5, accuracy: 0.01)
        XCTAssertEqual(red(map.processedTextColor(forTextColor: white,
                                                  overBackgroundColor: black,
                                                  disableMinimumContrast: true)), 1, accuracy: 0.01)
    }

    func testFastBackgroundPathMatchesGrayLevel() {
        let map = makeMap(grayLevel: 0)
        let dimmed = map.fastProcessedBackgroundColor(forBackgroundColor: simd_make_float4(1, 1, 1, 1))
        XCTAssertEqual(dimmed.x, 0.5, accuracy: 0.01)
    }

    func testChangingGrayLevelBumpsGeneration() {
        let map = makeMap(grayLevel: nil)
        let before = map.generation
        map.dimmingGrayLevel = 0
        XCTAssertNotEqual(map.generation, before)
    }

    func testCopyKeepsGrayLevel() {
        let map = makeMap(grayLevel: 1)
        let copy = map.copy() as! iTermColorMap
        XCTAssertEqual(copy.dimmingGrayLevel, 1)
    }
}
