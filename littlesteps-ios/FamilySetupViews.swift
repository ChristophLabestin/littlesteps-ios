import SwiftUI

struct FamilyChoiceView: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    @State private var showCreate = false
    @State private var showJoin = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                VStack(spacing: 10) {
                    Text("Let's get started")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("Create a new space for your baby's journey or join an existing family partner.")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundColor(AppColors.muted)
                        .multilineTextAlignment(.center)
                }
                VStack(spacing: 14) {
                    ActionCard(
                        title: "Create a Family",
                        subtitle: "I'm setting this up for the first time",
                        icon: "house.fill",
                        tint: AppColors.primary
                    ) {
                        showCreate = true
                    }
                    ActionCard(
                        title: "Join a Family",
                        subtitle: "Someone already started it",
                        icon: "person.2.fill",
                        tint: AppColors.accent
                    ) {
                        showJoin = true
                    }
                }
                if let error = appViewModel.errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(24)
            .cardBackground()
            .elevatedShadow()
            .padding(.vertical, 40)
        }
        .sheet(isPresented: $showCreate) {
            CreateFamilySheet(isPresented: $showCreate)
                .environmentObject(appViewModel)
        }
        .sheet(isPresented: $showJoin) {
            JoinFamilySheet(isPresented: $showJoin)
                .environmentObject(appViewModel)
        }
    }
}

struct ActionCard: View {
    var title: String
    var subtitle: String
    var icon: String
    var tint: Color
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(tint.opacity(0.15)).frame(width: 52, height: 52)
                    Image(systemName: icon)
                        .foregroundColor(tint)
                        .font(.system(size: 22, weight: .semibold))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(subtitle)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(AppColors.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(AppColors.muted)
            }
            .padding()
            .background(AppColors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(AppColors.outline, lineWidth: 1)
            )
            .cornerRadius(16)
        }
    }
}

struct CreateFamilySheet: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    @Binding var isPresented: Bool
    @State private var familyName = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                FloatingField(title: "Family Name", icon: "house.fill", text: $familyName)
                PrimaryButton(title: "Create", isLoading: appViewModel.isWorking) {
                    Task {
                        await appViewModel.createFamily(name: familyName)
                        if appViewModel.family != nil {
                            isPresented = false
                        }
                    }
                }
                Spacer()
            }
            .padding(20)
            .background(AppColors.background.ignoresSafeArea())
            .navigationTitle("Create Family")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { isPresented = false }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct JoinFamilySheet: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    @Binding var isPresented: Bool
    @State private var inviteCode = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                FloatingField(title: "Invite Code", icon: "rectangle.and.pencil.and.ellipsis", text: $inviteCode, keyboard: .asciiCapable)
                PrimaryButton(title: "Join", isLoading: appViewModel.isWorking) {
                    Task {
                        await appViewModel.joinFamily(inviteCode: inviteCode)
                        if appViewModel.family != nil {
                            isPresented = false
                        }
                    }
                }
                Spacer()
            }
            .padding(20)
            .background(AppColors.background.ignoresSafeArea())
            .navigationTitle("Join Family")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { isPresented = false }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
