//
//  PrivacyPolicyView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 9/24/25.
//

import SwiftUI

struct PrivacyPolicyView: View {
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("PRIVACY POLICY")
                    .font(.title2)
                    .bold()
                    .multilineTextAlignment(.center)
                Text("""
    Nutrient Logger does not require an account or sign-in, and does not operate any server that your food log is sent to or stored on. Everything you log - foods, meals, weight, goals - is stored locally in the app's data store on your device.

    We do not sell your personal information, and we do not share what you eat, your weight, or any other data you enter with advertisers or other third parties.

    Here is what does leave your device, and why:

    (1) Anonymous product analytics (Firebase Analytics). We log which screens and features are used - for example, that a food was logged, a barcode was scanned, or a premium feature was tapped - so we know what to improve. These events do not include the foods you log, your weight, or other personal details, and are not linked to your identity. Two things they do include: the words you type into food search, so we can improve search and add foods that are missing, and the diet, main focus, and number of meals a day you choose during setup or later in settings, so we can see what helps people on each diet.

    (2) Barcode lookups (Open Food Facts). When you scan a packaged food's barcode, the barcode number is sent to the Open Food Facts public database to retrieve its nutrition information. No other information about you is sent with that request.

    (3) Apple Health, only if you turn it on. If you enable Health sync, your daily nutrition totals (calories, macros, fiber, sugar, cholesterol, caffeine, vitamins, minerals, and water) and the weight, body fat, and waist measurements you log are written to Apple Health, and weight, body fat, and waist measurements are read from Health into the app. This stays within Apple's Health system on your device and is governed by Apple's own Health privacy protections, not sent to us.

    (4) Your Apple Watch, only if you install the watch app. Today's totals (calories, macros, water, vitamins and minerals) and the names and calories of your usual meals are sent from your iPhone to your own Apple Watch, so the watch app and its complications can show them, and water or meals you log on the watch are sent back to your iPhone. This goes between your own devices over Apple's connection between them, and is never sent to us.

    Nutrient Logger does not show ads. Free-tier users occasionally see a prompt suggesting Premium in a handful of screens throughout the app. It's not served by any ad network, and no information about you is sent anywhere to show it.

    You can request details about what analytics data has been collected, or ask us to stop collecting it, by contacting us via the feedback option in the app.

    If you believe at any point that we are not following this privacy policy as stated, please contact us via the feedback option in the app.
    """
                )
            }
            .padding()
        }
        .readableContentWidth()
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    PrivacyPolicyView()
}
