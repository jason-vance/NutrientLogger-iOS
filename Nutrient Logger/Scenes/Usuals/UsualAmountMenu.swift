//
//  UsualAmountMenu.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI

/// The amount capsule on a usual food: one-tap amounts for its portion, and "Custom amount…" for
/// anything else (2½ eggs, 175 g), typed in the same unit. Used by Your Usual Day and by the
/// "Log your usual breakfast" checklist.
struct UsualAmountMenu: View {

    let foodName: String
    let portionName: String
    let amount: Double
    let options: [Double]
    /// A stronger capsule, for an amount changed from the usual one.
    var isHighlighted = false
    let onSelect: (Double) -> Void

    @State private var isEnteringCustom = false
    @State private var customText = ""

    private var customAmount: Double? { LogPortionDefaults.parseAmount(customText) }

    var body: some View {
        Menu {
            ForEach(options, id: \.self) { option in
                let summary = LogPortionDefaults.summary(amount: option, portionName: portionName)
                Button {
                    onSelect(option)
                } label: {
                    if option == amount {
                        Label(summary, systemImage: "checkmark")
                    } else {
                        Text(summary)
                    }
                }
            }
            Divider()
            Button {
                customText = LogPortionDefaults.editableText(for: amount)
                isEnteringCustom = true
            } label: {
                Label(Usuals.customAmountTitle, systemImage: "pencil")
            }
        } label: {
            Text(LogPortionDefaults.summary(amount: amount, portionName: portionName))
                .font(.caption.bold())
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.accentColor.opacity(isHighlighted ? 0.3 : 0.15)))
        }
        .accessibilityLabel("Amount for \(foodName)")
        .accessibilityValue(LogPortionDefaults.summary(amount: amount, portionName: portionName))
        .alert(Usuals.customAmountTitle, isPresented: $isEnteringCustom) {
            TextField("Amount", text: $customText)
                .keyboardType(.decimalPad)
            Button("Cancel", role: .cancel) { }
            Button("Done") {
                if let customAmount { onSelect(customAmount) }
            }
            .disabled(customAmount == nil)
        } message: {
            Text(Usuals.customAmountMessage(foodName: foodName, portionName: portionName))
        }
    }
}

#Preview {
    @Previewable @State var amount = 3.0
    UsualAmountMenu(
        foodName: "Eggs",
        portionName: "egg",
        amount: amount,
        options: [0.5, 1, 1.5, 2, 3],
        onSelect: { amount = $0 }
    )
}
