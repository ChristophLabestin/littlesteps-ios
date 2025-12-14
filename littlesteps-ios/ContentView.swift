import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appViewModel: AppViewModel

    var body: some View {
        ZStack {
            AppBackground()
            Group {
                switch appViewModel.route {
                case .loading:
                    LoadingView()
                case .signedOut:
                    AuthView()
                case .needsFamily:
                    FamilyChoiceView()
                case .needsBaby:
                    CreateBabyProfileView()
                case .dashboard:
                    MainTabView()
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
        .preferredColorScheme(.dark)
    }
}

struct AppBackground: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(hex: "#0A1427"),
                Color(hex: "#0F1C33")
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(AppColors.primary.opacity(0.15))
                .frame(width: 220, height: 220)
                .offset(x: 90, y: -120)
        }
        .overlay(alignment: .bottomLeading) {
            Circle()
                .fill(AppColors.accent.opacity(0.08))
                .frame(width: 260, height: 260)
                .offset(x: -120, y: 150)
        }
    }
}
