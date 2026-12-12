//
//  OnboardingNotificationView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 7/6/26.
//

import SwiftUI
import SwinjectAutoregistration

/// Onboarding's last step. The explanation names the user's biggest gap when their usual day had
/// one (see `UsualDayReport.reminderText`).
struct OnboardingNotificationView: View {

    let text: String
    let onContinue: () -> Void

    @Inject private var engagementAnalytics: EngagementAnalytics

    @State private var isRequesting = false

    private func requestPermission() {
        isRequesting = true
        Task {
            let granted = await NotificationManager().requestAuthorization()
            engagementAnalytics.notificationPermissionResult(granted ? .granted : .denied)
            isRequesting = false
            onContinue()
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(Color.accentColor.opacity(0.15))
                        .frame(width: 120, height: 120)
                    Image(systemName: "bell.badge.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 54, height: 54)
                        .foregroundStyle(Color.accentColor)
                }
                .padding(.bottom, 32)

                Text("LAST STEP")
                    .font(.caption.bold())
                    .foregroundStyle(Color.accentColor)
                    .padding(.bottom, 8)

                Text("Do you want a gentle reminder?")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 32)

                Text(text)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 32)
                    .padding(.top, 16)

                OnboardingReviewCarousel()
                    .padding(.horizontal, 24)
                    .padding(.top, 32)
            }
            .padding(.vertical, 16)
        }
        // Centered on screens tall enough to show it all; scrolls on short ones or at large text.
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
        .readableContentWidth()
        .onboardingActionBar {
            LogActionButton(
                title: "Yes, Please",
                detail: nil,
                isEnabled: !isRequesting,
                reservesDetailLine: true,
                action: requestPermission
            )
            // On glass like the button above it, so it stays readable over content scrolled under it.
            Button {
                engagementAnalytics.notificationPermissionResult(.dismissed)
                onContinue()
            } label: {
                Text("Not Now")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isRequesting)
        }
    }
}

#Preview {
    let _ = swinjectContainer.autoregister(EngagementAnalytics.self) { MockEngagementAnalytics() }

    ZStack {
        Color.black.ignoresSafeArea()
        OnboardingNotificationView(text: UsualDayReport(gaps: []).reminderText, onContinue: {})
    }
}
