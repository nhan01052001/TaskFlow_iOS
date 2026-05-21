import SwiftUI
import PhotosUI

struct ProfileSetupView: View {
    @ObservedObject var viewModel: TaskViewModel
    let onComplete: () -> Void
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.colorScheme) var colorScheme

    @State private var name = ""
    @State private var emailPhone = ""
    @State private var selectedGoal = 5
    @State private var showCustomGoal = false
    @State private var customGoalText = ""
    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var avatarImage: UIImage? = nil

    private var strings: AppStrings { localization.strings }
    private let goals = [3, 5, 8]

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                Color.clear.frame(height: 1)
                // Header
                VStack(spacing: 8) {
                    Text(strings.setupTitle)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
                    Text(strings.setupSubtitle)
                        .font(.system(size: 14))
                        .foregroundStyle(Color.tfOnSurfaceVariant)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 48)
                .padding(.horizontal, 24)

                // Avatar with edit button
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    ZStack(alignment: .bottomTrailing) {
                        Group {
                            if let img = avatarImage {
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                avatarPlaceholder
                            }
                        }
                        .frame(width: 128, height: 128)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.tfSurfaceVariant, lineWidth: 3))

                        Circle()
                            .fill(Color.tfPrimaryContainer)
                            .frame(width: 36, height: 36)
                            .overlay(
                                Image(systemName: "pencil")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(.white)
                            )
                            .shadow(color: Color.black.opacity(0.15), radius: 4, x: 0, y: 2)
                    }
                }

                // Form fields
                VStack(spacing: 16) {
                    // Name
                    VStack(alignment: .leading, spacing: 6) {
                        Text(strings.yourName)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.tfOutline)
                            .padding(.leading, 4)
                        HStack(spacing: 12) {
                            TextField(strings.namePlaceholder, text: $name)
                                .font(.system(size: 16))
                            Image(systemName: "person")
                                .foregroundStyle(Color.tfOutline)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.tfOutline.opacity(0.3), lineWidth: 1)
                        )
                    }

                    // Email / Phone
                    VStack(alignment: .leading, spacing: 6) {
                        Text(strings.emailPhone)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.tfOutline)
                            .padding(.leading, 4)
                        HStack(spacing: 12) {
                            TextField(strings.emailPhonePlaceholder, text: $emailPhone)
                                .font(.system(size: 16))
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                            Image(systemName: "envelope")
                                .foregroundStyle(Color.tfOutline)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.tfOutline.opacity(0.3), lineWidth: 1)
                        )
                    }
                }
                .padding(.horizontal)

                // Daily goal
                VStack(spacing: 12) {
                    HStack {
                        Text(strings.dailyGoal)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.tfOutline)
                            .padding(.leading, 4)
                        Spacer()
                        Text("\(selectedGoal) công việc")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color.tfPrimaryContainer)
                    }

                    HStack(spacing: 10) {
                        ForEach(goals, id: \.self) { goal in
                            goalButton(label: "\(goal)", selected: selectedGoal == goal) {
                                selectedGoal = goal
                            }
                        }
                        goalButton(
                            label: selectedGoal > 8 ? "\(selectedGoal)" : strings.custom,
                            selected: selectedGoal > 8
                        ) {
                            showCustomGoal = true
                        }
                    }

                    Text("Lựa chọn số lượng nhiệm vụ bạn muốn hoàn thành mỗi ngày.")
                        .font(.system(size: 12))
                        .italic()
                        .foregroundStyle(Color.tfOutline)
                        .padding(.leading, 4)
                }
                .padding(.horizontal)

                // Quote card
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(colorScheme == .dark ? Color.tfSurfaceDark : Color.tfSurfaceVariant.opacity(0.5))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.tfOutline.opacity(0.2), lineWidth: 1)
                        )

                    Text(viewModel.userQuote.isEmpty
                         ? "\"Hành trình ngàn dặm bắt đầu từ một bước chân.\""
                         : viewModel.userQuote)
                        .font(.system(size: 13))
                        .italic()
                        .foregroundStyle(Color.tfOnSurfaceVariant)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(16)

                    Image(systemName: "quote.opening")
                        .font(.system(size: 28))
                        .foregroundStyle(Color.tfPrimaryContainer.opacity(0.4))
                        .offset(x: 8, y: -12)
                }
                .padding(.horizontal)

                // Get started button
                Button {
                    guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    let finalUrl: String
                    if let img = avatarImage {
                        finalUrl = saveAvatarLocally(img) ?? ""
                    } else {
                        finalUrl = ""
                    }
                    viewModel.saveProfile(name: name, email: emailPhone, goal: selectedGoal, avatarUrl: finalUrl)
                    onComplete()
                } label: {
                    HStack(spacing: 8) {
                        Text(strings.getStarted)
                            .font(.system(size: 17, weight: .semibold))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .primaryButton()
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                .opacity(name.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
                .padding(.horizontal)
                .padding(.bottom, 48)
            }
        }
        .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
        .scrollDismissesKeyboard(.interactively)
        .onTapGesture { hideKeyboard() }
        .alert(strings.customGoalTitle, isPresented: $showCustomGoal) {
            TextField(strings.customGoalHint, text: $customGoalText)
                .keyboardType(.numberPad)
            Button(strings.confirm) {
                if let val = Int(customGoalText), val >= 1, val <= 99 {
                    selectedGoal = val
                }
                customGoalText = ""
            }
            Button(strings.cancel, role: .cancel) { customGoalText = "" }
        }
        .onChange(of: selectedPhoto) { _, item in
            _Concurrency.Task {
                if let data = try? await item?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    avatarImage = image
                }
            }
        }
    }

    @ViewBuilder
    private func goalButton(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 15, weight: selected ? .bold : .regular))
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    selected
                        ? Color.tfPrimaryContainer.opacity(0.1)
                        : (colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                )
                .foregroundStyle(selected ? Color.tfPrimaryContainer : Color.tfOnSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(
                            selected ? Color.tfPrimaryContainer : Color.tfOutline.opacity(0.3),
                            lineWidth: selected ? 2 : 1
                        )
                )
        }
    }

    private var avatarPlaceholder: some View {
        Circle()
            .fill(Color.tfSurfaceVariant)
            .overlay(
                Text(name.isEmpty ? "?" : String(name.prefix(1).uppercased()))
                    .font(.system(size: 44, weight: .bold))
                    .foregroundStyle(Color.tfPrimaryContainer)
            )
    }

    private func saveAvatarLocally(_ image: UIImage) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("user_avatar.jpg")
        try? data.write(to: url)
        return url.path
    }
}
