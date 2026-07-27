import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct ProfileView: View {
    @ObservedObject var viewModel: TaskViewModel
    @Binding var showNotifications: Bool
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.colorScheme) var colorScheme

    @State private var showDeleteConfirm = false
    @State private var showChangeQuote = false
    @State private var quoteText = ""
    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var showExportShare = false
    @State private var exportURL: URL? = nil
    @State private var showImportPicker = false
    @State private var showImportError = false

    private var strings: AppStrings { localization.strings }

    private var completedCount: Int { viewModel.allTasks.filter { $0.isCompleted }.count }
    private var completionRate: Int {
        viewModel.allTasks.isEmpty ? 0 : Int(Double(completedCount) / Double(viewModel.allTasks.count) * 100)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Header
                    HStack {
                        Text(strings.profileTitle)
                            .font(.system(size: 22, weight: .bold))
                        Spacer()
                        Button { showNotifications = true } label: {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(Color.tfPrimaryContainer)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 16)

                    // Profile card
                    VStack(spacing: 16) {
                        // Avatar + info
                        HStack(spacing: 16) {
                            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                Group {
                                    if viewModel.userAvatarUrl.hasPrefix("/"),
                                       let uiImage = UIImage(contentsOfFile: viewModel.userAvatarUrl) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFill()
                                    } else if !viewModel.userAvatarUrl.isEmpty,
                                              let url = URL(string: viewModel.userAvatarUrl) {
                                        AsyncImage(url: url) { image in
                                            image.resizable().scaledToFill()
                                        } placeholder: {
                                            avatarFallback
                                        }
                                    } else {
                                        avatarFallback
                                    }
                                }
                                .frame(width: 80, height: 80)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.tfPrimaryContainer, lineWidth: 2))
                                .overlay(alignment: .bottomTrailing) {
                                    Circle()
                                        .fill(Color.tfPrimaryContainer)
                                        .frame(width: 24, height: 24)
                                        .overlay(
                                            Image(systemName: "camera.fill")
                                                .font(.system(size: 11))
                                                .foregroundStyle(.white)
                                        )
                                }
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(viewModel.userName.isEmpty ? strings.defaultUser : viewModel.userName)
                                    .font(.system(size: 18, weight: .semibold))
                                if !viewModel.userEmail.isEmpty {
                                    Text(viewModel.userEmail)
                                        .font(.subheadline)
                                        .foregroundStyle(Color.tfOutline)
                                }
                                Text(strings.profileGoalLabel(viewModel.dailyGoal))
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.tfPrimaryContainer.opacity(0.1))
                                    .foregroundStyle(Color.tfPrimaryContainer)
                                    .clipShape(Capsule())
                            }
                            Spacer()
                        }
                    }
                    .padding(16)
                    .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 2)
                    .padding(.horizontal)

                    // Stats
                    HStack(spacing: 12) {
                        StatCard(value: "\(viewModel.allTasks.count)", label: strings.statsTotal, icon: "list.bullet", color: .tfPrimaryContainer)
                        StatCard(value: "\(completedCount)", label: strings.statsCompleted, icon: "checkmark.circle.fill", color: .tfSuccess)
                        StatCard(value: "\(completionRate)%", label: strings.statsRate, icon: "chart.line.uptrend.xyaxis", color: .tfTertiary)
                    }
                    .padding(.horizontal)

                    // Settings
                    VStack(spacing: 0) {
                        settingRow(icon: "moon.fill", iconColor: .tfPrimary, title: strings.darkMode) {
                            Toggle("", isOn: Binding(get: { viewModel.isDarkMode }, set: { _ in viewModel.toggleDarkMode() }))
                                .tint(Color.tfPrimaryContainer)
                        }
                        Divider().padding(.leading, 52)

                        settingRow(icon: "bell.fill", iconColor: .tfWarning, title: strings.reminder) {
                            HStack(spacing: 8) {
                                Button {
                                    if viewModel.notificationOffset > 0 {
                                        viewModel.saveNotificationOffset(max(0, viewModel.notificationOffset - 5))
                                    }
                                } label: {
                                    Image(systemName: "minus.circle.fill").foregroundStyle(Color.tfOutline)
                                }
                                Text(strings.reminderMinutes(viewModel.notificationOffset))
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.tfPrimaryContainer)
                                    .frame(width: 60, alignment: .center)
                                Button {
                                    if viewModel.notificationOffset < 60 {
                                        viewModel.saveNotificationOffset(min(60, viewModel.notificationOffset + 5))
                                    }
                                } label: {
                                    Image(systemName: "plus.circle.fill").foregroundStyle(Color.tfPrimaryContainer)
                                }
                            }
                        }
                        Divider().padding(.leading, 52)

                        settingRow(icon: "globe", iconColor: .tfSecondary, title: strings.language) {
                            Button {
                                viewModel.toggleLanguage()
                            } label: {
                                Text(viewModel.language == "vi" ? "VI" : "EN")
                                    .font(.system(size: 13, weight: .semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.tfPrimaryContainer.opacity(0.1))
                                    .foregroundStyle(Color.tfPrimaryContainer)
                                    .clipShape(Capsule())
                            }
                        }
                        Divider().padding(.leading, 52)

                        settingRow(icon: "quote.bubble.fill", iconColor: .tfTertiary, title: strings.changeQuote) {
                            Image(systemName: "chevron.right").foregroundStyle(Color.tfOutline).font(.caption)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            quoteText = viewModel.userQuote
                            showChangeQuote = true
                        }
                        Divider().padding(.leading, 52)

                        settingRow(icon: "square.and.arrow.up.fill", iconColor: .tfPrimaryContainer, title: strings.exportTasks) {
                            Image(systemName: "chevron.right").foregroundStyle(Color.tfOutline).font(.caption)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { exportData() }
                        Divider().padding(.leading, 52)

                        settingRow(icon: "square.and.arrow.down.fill", iconColor: .tfSecondary, title: strings.importTasks) {
                            Image(systemName: "chevron.right").foregroundStyle(Color.tfOutline).font(.caption)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { showImportPicker = true }
                        Divider().padding(.leading, 52)

                        settingRow(icon: "trash.fill", iconColor: .tfError, title: strings.deleteAll) {
                            Image(systemName: "chevron.right").foregroundStyle(Color.tfOutline).font(.caption)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { showDeleteConfirm = true }
                    }
                    .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 2)
                    .padding(.horizontal)

                    Text(strings.version)
                        .font(.caption)
                        .foregroundStyle(Color.tfOutline)
                        .padding(.vertical, 8)

                    Color.clear.frame(height: 80)
                }
            }
            .background(colorScheme == .dark ? Color.tfBackgroundDark : Color.tfBackground)
            .navigationBarHidden(true)
            .alert(strings.changeQuote, isPresented: $showChangeQuote) {
                TextField(strings.quoteHint, text: $quoteText)
                Button(strings.confirm) { viewModel.saveQuote(quoteText) }
                Button(strings.cancel, role: .cancel) {}
            }
            .alert(strings.deleteAll, isPresented: $showDeleteConfirm) {
                Button(strings.delete, role: .destructive) { viewModel.deleteAllTasks() }
                Button(strings.cancel, role: .cancel) {}
            } message: {
                Text(strings.deleteAllConfirm)
            }
            .onChange(of: selectedPhoto) { _, item in
                _Concurrency.Task {
                    if let data = try? await item?.loadTransferable(type: Data.self),
                       let image = UIImage(data: data),
                       let savedPath = saveAvatarLocally(image) {
                        viewModel.saveProfile(
                            name: viewModel.userName,
                            email: viewModel.userEmail,
                            goal: viewModel.dailyGoal,
                            avatarUrl: savedPath
                        )
                    }
                }
            }
            .sheet(isPresented: $showExportShare) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
            }
            .fileImporter(isPresented: $showImportPicker, allowedContentTypes: [.json]) { result in
                switch result {
                case .success(let url):
                    let didStartScoping = url.startAccessingSecurityScopedResource()
                    defer { if didStartScoping { url.stopAccessingSecurityScopedResource() } }
                    if let data = try? Data(contentsOf: url),
                       let json = String(data: data, encoding: .utf8),
                       viewModel.importFromJSON(json) {
                        // imported successfully
                    } else {
                        showImportError = true
                    }
                case .failure:
                    showImportError = true
                }
            }
            .alert(strings.importError, isPresented: $showImportError) {
                Button(strings.confirm) {}
            }
        }
    }

    private var avatarFallback: some View {
        Circle()
            .fill(Color.tfPrimaryContainer.opacity(0.15))
            .overlay(
                Text(viewModel.userName.isEmpty ? "T" : String(viewModel.userName.prefix(1).uppercased()))
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Color.tfPrimaryContainer)
            )
    }

    @ViewBuilder
    private func settingRow(icon: String, iconColor: Color, title: String, @ViewBuilder trailing: () -> some View) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(iconColor)
            }
            .padding(.leading, 16)

            Text(title)
                .font(.system(size: 15))
                .frame(maxWidth: .infinity, alignment: .leading)

            trailing()
                .padding(.trailing, 16)
        }
        .padding(.vertical, 12)
    }

    private func saveAvatarLocally(_ image: UIImage) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("user_avatar.jpg")
        try? data.write(to: url)
        return url.path
    }

    private func exportData() {
        guard let json = viewModel.exportToJSON() else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("taskflow_export.json")
        try? json.write(to: url, atomically: true, encoding: .utf8)
        exportURL = url
        showExportShare = true
    }
}

struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(colorScheme == .dark ? .white : Color.tfOnSurface)
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.tfOutline)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 1)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
