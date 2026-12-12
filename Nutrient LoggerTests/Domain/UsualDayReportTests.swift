//
//  UsualDayReportTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/11/26.
//

import Testing

struct UsualDayReportTests {

    private let vitaminD = UsualDayReport.Gap(id: "328", name: "Vitamin D", percentOfGoal: 0.12)
    private let calcium = UsualDayReport.Gap(id: "301", name: "Calcium", percentOfGoal: 0.31)
    private let magnesium = UsualDayReport.Gap(id: "304", name: "Magnesium", percentOfGoal: 0.44)
    private let potassium = UsualDayReport.Gap(id: "306", name: "Potassium", percentOfGoal: 0.48)

    @Test func gapsAreSortedLowestFirst() {
        let report = UsualDayReport(gaps: [magnesium, vitaminD, calcium])
        #expect(report.gaps.map(\.name) == ["Vitamin D", "Calcium", "Magnesium"])
        #expect(report.topGap == vitaminD)
    }

    @Test func aDayWithNoGaps() {
        let report = UsualDayReport(gaps: [])
        #expect(report.headline == "A day like this gets at least half of every vitamin and mineral")
        #expect(report.previewQuestion == "Is every day this well covered, or just some days?")
        #expect(report.paywallHeadline == nil)
        #expect(report.reminderText == "A gentle daily nudge to log your meals, plus a heads up before you lose a streak. No spam, ever.")
    }

    @Test func aDayWithOneGap() {
        let report = UsualDayReport(gaps: [vitaminD])
        #expect(report.headline == "A day like this runs short on vitamin D")
        #expect(report.previewQuestion == "Is vitamin D low every day, or just some days?")
        #expect(report.paywallHeadline == "Close your vitamin D gap")
        #expect(report.reminderText == "A gentle daily nudge to log your meals, so you can see how your vitamin D really does. No spam, ever.")
    }

    @Test func aDayWithTwoGaps() {
        let report = UsualDayReport(gaps: [calcium, vitaminD])
        #expect(report.headline == "A day like this runs short on vitamin D and calcium")
        #expect(report.previewQuestion == "Is vitamin D low every day, or just some days?")
        #expect(report.paywallHeadline == "Close your vitamin D and calcium gaps")
    }

    @Test func aDayWithThreeGaps() {
        let report = UsualDayReport(gaps: [vitaminD, calcium, magnesium])
        #expect(report.headline == "A day like this runs short on vitamin D, calcium and magnesium")
        #expect(report.paywallHeadline == "Close your vitamin D and calcium gaps")
    }

    @Test func moreThanThreeGapsNamesTheThreeLowest() {
        let report = UsualDayReport(gaps: [potassium, magnesium, calcium, vitaminD])
        #expect(report.namedGaps.map(\.name) == ["Vitamin D", "Calcium", "Magnesium"])
        #expect(report.headline == "A day like this runs short on vitamin D, calcium and magnesium")
        #expect(report.gaps.count == 4)
    }

    @Test func letterCodesKeepTheirCase() {
        let report = UsualDayReport(gaps: [.init(id: "418", name: "Vitamin B12", percentOfGoal: 0.2)])
        #expect(report.previewQuestion == "Is vitamin B12 low every day, or just some days?")
    }
}
