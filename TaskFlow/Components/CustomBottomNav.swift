import SwiftUI

struct CustomBottomNav: View {
    @Binding var selectedTab: Int
    @ObservedObject var viewModel: TaskViewModel
    @EnvironmentObject var localization: LocalizationManager
    @Environment(\.colorScheme) var colorScheme

    private var strings: AppStrings { localization.strings }

    private let items: [(icon: String, label: KeyPath<AppStrings, String>)] = [
        ("house.fill", \.navHome),
        ("checkmark.square.fill", \.navTasks),
        ("calendar", \.navCalendar),
        ("person.fill", \.navProfile)
    ]

    var body: some View {
        VStack(spacing: 0) {
            Divider().opacity(0.3)
            HStack(spacing: 0) {
                ForEach(0..<4) { index in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedTab = index
                        }
                    } label: {
                        VStack(spacing: 4) {
                            ZStack {
                                if selectedTab == index {
                                    Capsule()
                                        .fill(Color.tfPrimaryContainer.opacity(0.15))
                                        .frame(width: 56, height: 32)
                                }
                                Image(systemName: items[index].icon)
                                    .font(.system(size: 20, weight: selectedTab == index ? .semibold : .regular))
                                    .foregroundStyle(selectedTab == index ? Color.tfPrimaryContainer : Color.gray)
                            }
                            Text(strings[keyPath: items[index].label])
                                .font(.system(size: 10, weight: selectedTab == index ? .semibold : .regular))
                                .foregroundStyle(selectedTab == index ? Color.tfPrimaryContainer : Color.gray)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.bottom, 8)
            .background(colorScheme == .dark ? Color.tfSurfaceDark : Color.white)
        }
    }
}
