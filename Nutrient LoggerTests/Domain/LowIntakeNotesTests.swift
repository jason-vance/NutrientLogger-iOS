//
//  LowIntakeNotesTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/11/26.
//

import Testing

struct LowIntakeNotesTests {

    private typealias Ids = FdcNutrientGroupMapper

    /// The vitamins and minerals the gap check can name, apart from sodium.
    private let gapNutrients = [
        Ids.NutrientNumber_VitaminA_RAE, Ids.NutrientNumber_Thiamin, Ids.NutrientNumber_Riboflavin,
        Ids.NutrientNumber_Niacin, Ids.NutrientNumber_PantothenicAcid, Ids.NutrientNumber_VitaminB6,
        Ids.NutrientNumber_Folate_DFE, Ids.NutrientNumber_VitaminB12, Ids.NutrientNumber_VitaminC_TotalAscorbicAcid,
        Ids.NutrientNumber_VitaminD_D2_Plus_D3, Ids.NutrientNumber_VitaminE_Alpha_Tocopherol,
        Ids.NutrientNumber_VitaminK_Phylloquinone, Ids.NutrientNumber_Choline_Total,
        Ids.NutrientNumber_Calcium_Ca, Ids.NutrientNumber_Copper_Cu, Ids.NutrientNumber_Iron_Fe,
        Ids.NutrientNumber_Magnesium_Mg, Ids.NutrientNumber_Manganese_Mn, Ids.NutrientNumber_Phosphorus_P,
        Ids.NutrientNumber_Potassium_K, Ids.NutrientNumber_Selenium_Se, Ids.NutrientNumber_Zinc_Zn,
    ]

    @Test func everyGapNutrientButSodiumHasANote() {
        for id in gapNutrients {
            #expect(LowIntakeNotes.note(for: id) != nil, "No note for \(id)")
        }
        #expect(LowIntakeNotes.note(for: Ids.NutrientNumber_Sodium_Na) == nil)
        #expect(LowIntakeNotes.notes.count == gapNutrients.count)
    }

    @Test func everyNoteCitesAnNihConsumerFactSheet() {
        for (id, note) in LowIntakeNotes.notes {
            let url = note.source.absoluteString
            #expect(url.hasPrefix("https://ods.od.nih.gov/factsheets/"), "\(id): \(url)")
            #expect(url.hasSuffix("-Consumer/"), "\(id): \(url)")
        }
    }

    @Test func everyNoteIsShort() {
        for (id, note) in LowIntakeNotes.notes {
            #expect(note.text.hasSuffix("."), "\(id)")
            #expect(note.text.count <= 150, "\(id) is \(note.text.count) characters")
        }
    }

    @Test func vitaminAIsAboutEyesAndInfections() {
        let text = LowIntakeNotes.note(for: Ids.NutrientNumber_VitaminA_RAE)?.text ?? ""
        #expect(text.contains("night blindness"))
        #expect(text.contains("infections"))
    }
}
