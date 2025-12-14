import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    @State private var isLogin = true
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                VStack(spacing: 16) {
                    Circle()
                        .fill(AppColors.surfaceLight)
                        .frame(width: 110, height: 110)
                        .overlay(Image(systemName: "footprints")
                            .font(.system(size: 44, weight: .bold))
                            .foregroundColor(AppColors.primary))
                    Text("Start your journey")
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("Track every step of your baby’s growth and milestones.")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .foregroundColor(AppColors.muted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                }
                VStack(spacing: 16) {
                    if !isLogin {
                        FloatingField(title: "Full Name", icon: "person.fill", text: $name)
                    }
                    FloatingField(title: "Email Address", icon: "envelope.fill", text: $email, keyboard: .emailAddress)
                    FloatingField(title: "Password", icon: "lock.fill", text: $password, isSecure: true, placeholder: "At least 8 characters")
                }
                PrimaryButton(title: isLogin ? "Log In" : "Create Account", isLoading: appViewModel.isWorking, background: AppColors.accent, foreground: .black) {
                    Task {
                        if isLogin {
                            await appViewModel.signIn(email: email, password: password)
                        } else {
                            await appViewModel.signUp(name: name, email: email, password: password)
                        }
                    }
                }
                Divider()
                    .overlay(AppColors.surfaceLight)
                HStack(spacing: 14) {
                    SocialButton(title: "Google", icon: "g.circle.fill")
                    SocialButton(title: "Apple", icon: "apple.logo")
                }
                Button(action: { withAnimation { isLogin.toggle() } }) {
                    Text(isLogin ? "New here? Create an account" : "Already have an account? Log in")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(AppColors.primary)
                }
                if let error = appViewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.top, 6)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 40)
        }
    }
}

struct FloatingField: View {
    var title: String
    var icon: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var isSecure: Bool = false
    var placeholder: String? = nil

    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(AppColors.muted)
                .padding(.leading, 4)
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundColor(AppColors.muted)
                    .frame(width: 24)
                if isSecure {
                    SecureField(placeholder ?? title, text: $text)
                        .keyboardType(keyboard)
                        .focused($focused)
                } else {
                    TextField(placeholder ?? title, text: $text)
                        .keyboardType(keyboard)
                        .autocapitalization(.none)
                        .textInputAutocapitalization(.never)
                        .focused($focused)
                }
            }
            .padding(16)
            .background(AppColors.surfaceLight)
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(focused ? AppColors.primary : AppColors.outline, lineWidth: 1.2)
            )
            .cornerRadius(22)
        }
    }
}

struct PrimaryButton: View {
    var title: String
    var isLoading: Bool = false
    var background: Color = AppColors.accent
    var foreground: Color = Color.black
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: foreground))
                }
                Text(title)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(background)
            .foregroundColor(foreground)
            .cornerRadius(24)
            .shadow(color: background.opacity(0.35), radius: 12, y: 8)
        }
        .disabled(isLoading)
    }
}

struct SocialButton: View {
    var title: String
    var icon: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(AppColors.surfaceLight)
        .foregroundColor(.white)
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(AppColors.outline, lineWidth: 1)
        )
    }
}
