import SwiftUI

struct CircularProgressView: View {
    let progress: Double
    let done: Int
    let total: Int
    let badge: String
    @EnvironmentObject var localization: LocalizationManager

    private var strings: AppStrings { localization.strings }

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(strings.tasksToday)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)

                Text(strings.progressDescription(done, total))
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.9))

                Text(badge)
                    .font(.system(size: 11, weight: .medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.2))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.25), lineWidth: 8)
                    .frame(width: 80, height: 80)

                Circle()
                    .trim(from: 0, to: min(CGFloat(progress), 1))
                    .stroke(Color.white, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)

                Text("\(Int(progress * 100))%")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .padding(20)
        .background(Color.tfPrimaryContainer)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.tfPrimaryContainer.opacity(0.4), radius: 10, x: 0, y: 4)
    }
}
