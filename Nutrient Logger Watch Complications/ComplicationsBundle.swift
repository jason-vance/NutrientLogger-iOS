//
//  ComplicationsBundle.swift
//  Nutrient Logger Watch Complications
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import WidgetKit

/// The watch face complications and Smart Stack widgets. All free.
@main
struct NutrientLoggerComplications: WidgetBundle {
    var body: some Widget {
        CaloriesComplication()
        MacroRingsComplication()
        NutrientComplication()
        WaterComplication()
        LowestNutrientComplication()
    }
}
