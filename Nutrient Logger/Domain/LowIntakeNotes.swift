//
//  LowIntakeNotes.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import Foundation

/// One line per vitamin and mineral on what running low over time can lead to, shown under
/// onboarding's "A day like this runs short on…" result. Each line is written from the "What
/// happens if I don't get enough?" section of the NIH Office of Dietary Supplements consumer fact
/// sheet linked beside it, the same pages the nutrient "About" screens open.
///
/// Keep these plain and factual: they sit next to an estimate, not a diagnosis, and the card
/// always ends with `disclaimer`. Nutrients that are rarely short in healthy people say so.
/// Sodium has no consumer fact sheet and no line.
enum LowIntakeNotes {

    struct Note: Equatable {
        /// Reads on its own after the nutrient's name: "Vitamin C" then "Weeks of very low
        /// intake can cause…".
        let text: String
        let source: URL
    }

    static let disclaimer = "General information from NIH fact sheets, not medical advice."

    static func note(for nutrientId: String) -> Note? {
        notes[nutrientId]
    }

    private static func factSheet(_ name: String) -> URL {
        URL(string: "https://ods.od.nih.gov/factsheets/\(name)-Consumer/")!
    }

    private typealias Ids = FdcNutrientGroupMapper

    static let notes: [String: Note] = [
        // Vitamins
        Ids.NutrientNumber_VitaminA_RAE: Note(
            text: "Over time, too little can cause night blindness and dry eyes, and make infections more likely.",
            source: factSheet("VitaminA")
        ),
        Ids.NutrientNumber_Thiamin: Note(
            text: "Too little can cause loss of appetite, weight loss, confusion, memory loss, muscle weakness and heart problems.",
            source: factSheet("Thiamin")
        ),
        Ids.NutrientNumber_Riboflavin: Note(
            text: "Too little can cause cracked lips, sores at the corners of the mouth, a sore throat, skin problems and hair loss.",
            source: factSheet("Riboflavin")
        ),
        Ids.NutrientNumber_Niacin: Note(
            text: "A severe lack causes pellagra: rough skin that darkens in the sun, a bright red tongue, digestive trouble, headache and extreme tiredness.",
            source: factSheet("Niacin")
        ),
        Ids.NutrientNumber_PantothenicAcid: Note(
            text: "A lack is very rare, but can cause numb or burning hands and feet, headache, tiredness, irritability and trouble sleeping.",
            source: factSheet("PantothenicAcid")
        ),
        Ids.NutrientNumber_VitaminB6: Note(
            text: "Too little can cause anemia, itchy rashes, cracks at the corners of the mouth, a swollen tongue, confusion and a weaker immune system.",
            source: factSheet("VitaminB6")
        ),
        Ids.NutrientNumber_Folate_DFE: Note(
            text: "Too little can cause a type of anemia that brings weakness, tiredness, trouble concentrating, headache and shortness of breath, plus mouth sores.",
            source: factSheet("Folate")
        ),
        Ids.NutrientNumber_VitaminB12: Note(
            text: "Too little can cause tiredness, weakness, anemia, numbness and tingling in the hands and feet, and memory problems.",
            source: factSheet("VitaminB12")
        ),
        Ids.NutrientNumber_VitaminC_TotalAscorbicAcid: Note(
            text: "Weeks of very low intake can cause tiredness, swollen or bleeding gums, joint pain, small red spots on the skin and slow healing.",
            source: factSheet("VitaminC")
        ),
        Ids.NutrientNumber_VitaminD_D2_Plus_D3: Note(
            text: "Over time, too little can cause bone pain and muscle weakness in adults, and soft, weak bones in children.",
            source: factSheet("VitaminD")
        ),
        Ids.NutrientNumber_VitaminE_Alpha_Tocopherol: Note(
            text: "A lack is very rare in healthy people, but can cause nerve and muscle damage, vision problems and a weaker immune system.",
            source: factSheet("VitaminE")
        ),
        Ids.NutrientNumber_VitaminK_Phylloquinone: Note(
            text: "Too little can make you bruise and bleed easily, because blood takes longer to clot, and may weaken bones.",
            source: factSheet("VitaminK")
        ),
        Ids.NutrientNumber_Choline_Total: Note(
            text: "Too little can cause muscle damage and liver damage, including fatty liver disease.",
            source: factSheet("Choline")
        ),

        // Minerals
        Ids.NutrientNumber_Calcium_Ca: Note(
            text: "Over years, too little can lead to weaker bones (osteopenia, then osteoporosis) and a higher risk of breaking them.",
            source: factSheet("Calcium")
        ),
        Ids.NutrientNumber_Copper_Cu: Note(
            text: "A lack is uncommon, but can cause tiredness, light patches of skin, weak bones, loss of balance and more infections.",
            source: factSheet("Copper")
        ),
        Ids.NutrientNumber_Iron_Fe: Note(
            text: "Over time, too little leads to iron-deficiency anemia: tiredness, weakness, trouble concentrating and more infections.",
            source: factSheet("Iron")
        ),
        Ids.NutrientNumber_Magnesium_Mg: Note(
            text: "Over time, too little can cause loss of appetite, nausea, tiredness and weakness. Very low levels bring cramps, tingling and an irregular heartbeat.",
            source: factSheet("Magnesium")
        ),
        Ids.NutrientNumber_Manganese_Mn: Note(
            text: "A lack is very rare, but can cause skin rashes, loss of hair color, mood changes, and poor bone growth in children.",
            source: factSheet("Manganese")
        ),
        Ids.NutrientNumber_Phosphorus_P: Note(
            text: "A lack is rare, but can cause loss of appetite, anemia, muscle weakness, bone pain, and numbness or tingling in the arms and legs.",
            source: factSheet("Phosphorus")
        ),
        Ids.NutrientNumber_Potassium_K: Note(
            text: "Too little can raise blood pressure and the risk of kidney stones, and draw calcium out of your bones.",
            source: factSheet("Potassium")
        ),
        Ids.NutrientNumber_Selenium_Se: Note(
            text: "A lack is very rare, but can cause a type of heart disease, infertility in men and a painful joint disease.",
            source: factSheet("Selenium")
        ),
        Ids.NutrientNumber_Zinc_Zn: Note(
            text: "Too little can cause hair loss, loss of appetite, a weaker sense of taste, slow wound healing and skin sores.",
            source: factSheet("Zinc")
        ),
    ]
}
