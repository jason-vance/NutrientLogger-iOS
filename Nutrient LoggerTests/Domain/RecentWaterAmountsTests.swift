//
//  RecentWaterAmountsTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/1/26.
//

import Testing

struct RecentWaterAmountsTests {

    @Test func testNewestAmountComesFirst() throws {
        let recents = RecentWaterAmounts()
            .recording(12, in: .floz)
            .recording(20, in: .floz)

        #expect(recents.quickLogAmounts(in: .floz) == [20, 12])
    }

    @Test func testTypingARecentAmountAgainMovesItToTheFront() throws {
        let recents = RecentWaterAmounts()
            .recording(12, in: .floz)
            .recording(20, in: .floz)
            .recording(12, in: .floz)

        #expect(recents.quickLogAmounts(in: .floz) == [12, 20])
        #expect(recents.entries.count == 2)
    }

    @Test func testDefaultAmountsAreNotRemembered() throws {
        let recents = RecentWaterAmounts()
            .recording(2, in: .cups)
            .recording(16, in: .floz)
            .recording(8.0, in: .floz)
            .recording(500, in: .mL)

        #expect(recents.entries.isEmpty)
    }

    @Test func testAnAmountThatIsADefaultInAnotherUnitIsRemembered() throws {
        // 8 cups isn't a cups button, even though 8 fl oz is a fl oz button.
        let recents = RecentWaterAmounts().recording(8, in: .cups)

        #expect(recents.quickLogAmounts(in: .cups) == [8])
    }

    @Test func testOnlyAmountsTypedInTheCurrentUnitGetButtons() throws {
        let recents = RecentWaterAmounts()
            .recording(1.5, in: .cups)
            .recording(330, in: .mL)
            .recording(12, in: .floz)

        #expect(recents.quickLogAmounts(in: .cups) == [1.5])
        #expect(recents.quickLogAmounts(in: .mL) == [330])
        #expect(recents.quickLogAmounts(in: .floz) == [12])
    }

    @Test func testAtMostThreeButtons() throws {
        let recents = RecentWaterAmounts()
            .recording(10, in: .floz)
            .recording(12, in: .floz)
            .recording(20, in: .floz)
            .recording(24, in: .floz)

        #expect(recents.quickLogAmounts(in: .floz) == [24, 20, 12])
    }

    @Test func testRemembersAtMostTenAmounts() throws {
        var recents = RecentWaterAmounts()
        for amount in 1...12 {
            recents = recents.recording(Double(amount) * 100 + 1, in: .mL)
        }

        #expect(recents.entries.count == RecentWaterAmounts.storedCount)
        #expect(recents.entries.first == .init(amount: 1201, unit: .mL))
        #expect(recents.entries.last == .init(amount: 301, unit: .mL))
    }

    @Test func testNonPositiveAmountsAreNotRemembered() throws {
        let recents = RecentWaterAmounts()
            .recording(0, in: .cups)
            .recording(-3, in: .cups)
            .recording(.infinity, in: .cups)

        #expect(recents.entries.isEmpty)
    }

    @Test func testRawValueRoundTrips() throws {
        let recents = RecentWaterAmounts()
            .recording(1.5, in: .cups)
            .recording(12, in: .floz)
            .recording(330, in: .mL)

        #expect(recents.rawValue == "mL:330.0,fl oz:12.0,cups:1.5")
        #expect(RecentWaterAmounts(rawValue: recents.rawValue) == recents)
    }

    @Test func testMalformedStoredEntriesAreSkipped() throws {
        let recents = RecentWaterAmounts(rawValue: "cups:abc,gallons:2,mL:-5,mL,,fl oz:12.0")

        #expect(recents.entries == [.init(amount: 12, unit: .floz)])
    }

    @Test func testStoredDefaultsAndRepeatsDontGetButtons() throws {
        let recents = RecentWaterAmounts(rawValue: "cups:2.0,cups:1.5,cups:1.5,cups:0.5")

        #expect(recents.quickLogAmounts(in: .cups) == [1.5, 0.5])
    }

    @Test func testQuickLogLabels() throws {
        #expect(WaterUnit.cups.quickLogLabel(1.5) == "1.5 cups")
        #expect(WaterUnit.cups.quickLogLabel(1) == "1 cup")
        #expect(WaterUnit.floz.quickLogLabel(12) == "12 fl oz")
        #expect(WaterUnit.mL.quickLogLabel(330) == "330 mL")
    }
}
