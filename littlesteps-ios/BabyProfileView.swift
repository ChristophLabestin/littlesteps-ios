import SwiftUI
import PhotosUI

struct CreateBabyProfileView: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    @State private var name = ""
    @State private var birthDate = Date()
    @State private var avatarItem: PhotosPickerItem?
    @State private var avatarData: Data?
    @State private var location = ""
    @State private var notes = ""
    @State private var selectedSex: String = "Prefer not to say"

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                VStack(spacing: 12) {
                    Text("New Profile")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    PhotosPicker(selection: $avatarItem, matching: .images) {
                        ZStack(alignment: .bottomTrailing) {
                            Circle()
                                .fill(
                                    RadialGradient(colors: [AppColors.surfaceLight, AppColors.surface], center: .center, startRadius: 10, endRadius: 140)
                                )
                                .frame(width: 180, height: 180)
                                .overlay {
                                    if let data = avatarData, let image = UIImage(data: data) {
                                        Image(uiImage: image)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 180, height: 180)
                                            .clipShape(Circle())
                                    } else {
                                        Image(systemName: "person.crop.circle.fill")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 110, height: 110)
                                            .foregroundColor(AppColors.muted)
                                    }
                                }
                                .shadow(color: .black.opacity(0.4), radius: 18, y: 12)
                            Circle()
                                .fill(AppColors.accent)
                                .frame(width: 46, height: 46)
                                .overlay(Image(systemName: "pencil").foregroundColor(.black))
                                .offset(x: 8, y: 8)
                        }
                    }
                    Text("Add Photo")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Capture a moment or choose from gallery")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(AppColors.muted)
                }
                VStack(spacing: 16) {
                    FloatingField(title: "Baby’s Name", icon: "face.smiling.fill", text: $name, placeholder: "e.g. Leo")
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Date of Birth")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                        DatePicker("", selection: $birthDate, displayedComponents: [.date])
                            .labelsHidden()
                            .datePickerStyle(.compact)
                            .padding()
                            .background(AppColors.surfaceLight)
                            .overlay(
                                RoundedRectangle(cornerRadius: 22)
                                    .stroke(AppColors.outline, lineWidth: 1.2)
                            )
                            .cornerRadius(22)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Biological Sex (Optional)")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(AppColors.muted)
                        HStack(spacing: 10) {
                            SexPill(title: "Boy", symbol: "figure.and.child.holdinghands", isSelected: selectedSex == "Boy") { selectedSex = "Boy" }
                            SexPill(title: "Girl", symbol: "figure.dress.line.vertical.figure", isSelected: selectedSex == "Girl") { selectedSex = "Girl" }
                            SexPill(title: "Prefer not to say", symbol: "person.crop.circle.badge.questionmark", isSelected: selectedSex == "Prefer not to say") { selectedSex = "Prefer not to say" }
                        }
                    }
                    FloatingField(title: "Location", icon: "location.fill", text: $location, placeholder: "City, Region")
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Notes")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(AppColors.muted)
                        TextField("Add any allergies, special needs, or sweet memories...", text: $notes, axis: .vertical)
                            .padding()
                            .frame(minHeight: 120, alignment: .topLeading)
                            .background(AppColors.surfaceLight)
                            .overlay(
                                RoundedRectangle(cornerRadius: 22)
                                    .stroke(AppColors.outline, lineWidth: 1.2)
                            )
                            .cornerRadius(22)
                    }
                }
                PrimaryButton(title: "Start Tracking", isLoading: appViewModel.isWorking, background: AppColors.accent, foreground: .black) {
                    Task {
                        await appViewModel.createBaby(name: name, birthDate: birthDate, photoData: avatarData)
                    }
                }
                .padding(.bottom, 16)
                if let error = appViewModel.errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 32)
        }
        .onChange(of: avatarItem) { newValue in
            guard let newValue else { return }
            Task {
                if let data = try? await newValue.loadTransferable(type: Data.self) {
                    avatarData = data
                }
            }
        }
    }
}

struct SexPill: View {
    var title: String
    var symbol: String
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                Text(title)
            }
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .padding(.vertical, 12)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .background(isSelected ? AppColors.primary.opacity(0.25) : AppColors.surfaceLight)
            .foregroundColor(isSelected ? .white : AppColors.muted)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(isSelected ? AppColors.primary : AppColors.outline, lineWidth: 1.2)
            )
            .cornerRadius(18)
        }
    }
}
