//
//  OnboardingReviewCarousel.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 7/16/26.
//

import SwiftUI

/// Real 5-star App Store reviews, one at a time: swipe between them, or let them move on by
/// themselves after time to read each. Onboarding's only social proof since 4.8 dropped the hero
/// step, so it sits on the last step.
struct OnboardingReviewCarousel: View {

    struct Review: Identifiable {
        let quote: String
        let author: String
        var id: String { author }
    }

    /// Quoted word for word from App Store reviews (some cut to one sentence), with the
    /// reviewer's nickname as the App Store shows it.
    static let reviews: [Review] = [
        Review(quote: "I love this app, very user friendly and thorough!", author: "Kathrynnn G"),
        Review(quote: "The detailed vitamin and mineral breakdown is easy to understand, and I like that everything stays on the device without needing an account.", author: "Mpetrov900"),
        Review(quote: "Most comprehensive breakdown of foods I have seen.", author: "PeterWau"),
        Review(quote: "This is great for people who are trying to get the right nutrients into their diet.", author: "Njoynlife66"),
        Review(quote: "I like that it goes beyond calories to give a detailed micronutrient breakdown with vitamins and minerals too.", author: "Ghanshyam Khokhariya"),
        Review(quote: "I rely on this app because I trust that the information is accurate.", author: "songmeinv"),
        Review(quote: "I\u{2019}ve been using this app for a while now and love how detailed the nutrient info is.", author: "mario495"),
    ]

    /// Long enough to read the quote: about 15 characters a second, and never under 4 seconds.
    static func readingTime(for review: Review) -> Duration {
        .seconds(max(4, Double(review.quote.count) / 15))
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    @State private var index = 0

    /// Moves on to the next review once this one has been read. Swiping restarts the wait, the
    /// last review stays put, and nothing moves by itself for Reduce Motion or VoiceOver.
    private func advanceAfterReading() async {
        guard !reduceMotion, !voiceOverEnabled, index < Self.reviews.count - 1 else { return }
        try? await Task.sleep(for: Self.readingTime(for: Self.reviews[index]))
        guard !Task.isCancelled else { return }
        withAnimation(.easeInOut(duration: 0.5)) { index += 1 }
    }

    var body: some View {
        VStack(spacing: 10) {
            // Every review laid out unseen, so the card is as tall as the longest one and doesn't
            // change size as they turn.
            ZStack {
                ForEach(Self.reviews) { review in
                    ReviewContent(review)
                }
            }
            .hidden()
            .accessibilityHidden(true)
            .overlay {
                TabView(selection: $index) {
                    ForEach(Self.reviews.indices, id: \.self) { i in
                        ReviewContent(Self.reviews[i])
                            .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.primary.opacity(0.05))
            )

            PageDots()
        }
        .task(id: index) { await advanceAfterReading() }
    }

    @ViewBuilder private func ReviewContent(_ review: Review) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 3) {
                ForEach(0..<5, id: \.self) { _ in
                    Image(systemName: "star.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.yellow)
                }
            }

            Text("\u{201C}\(review.quote)\u{201D}")
                .font(.subheadline)
                .italic()
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)

            Text("\u{2014} \(review.author)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Five stars. \(review.quote) \(review.author)")
    }

    @ViewBuilder private func PageDots() -> some View {
        HStack(spacing: 6) {
            ForEach(Self.reviews.indices, id: \.self) { i in
                Circle()
                    .fill(Color.primary.opacity(i == index ? 0.6 : 0.2))
                    .frame(width: 6, height: 6)
            }
        }
        .animation(.snappy, value: index)
        .accessibilityHidden(true)
    }
}

#Preview {
    ZStack {
        Color(.systemBackground).ignoresSafeArea()
        OnboardingReviewCarousel()
            .padding()
    }
}
