import SwiftUI

struct SplashView: View {
    let isSetupComplete: Bool
    let onFinish: () -> Void

    @EnvironmentObject var localization: LocalizationManager
    @State private var logoOpacity: Double = 0
    @State private var logoScale: CGFloat = 0.95
    @State private var sloganOpacity: Double = 0
    @State private var sloganOffset: CGFloat = 20
    @State private var progressWidth: CGFloat = 0

    var body: some View {
        ZStack {
            Color.tfPrimaryContainer.ignoresSafeArea()

            // Decorative blur blobs
            GeometryReader { geo in
                Circle()
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 320, height: 320)
                    .blur(radius: 60)
                    .offset(x: -100, y: -100)

                Circle()
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 320, height: 320)
                    .blur(radius: 60)
                    .offset(x: geo.size.width - 220, y: geo.size.height - 220)
            }
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Logo + App name
                VStack(spacing: 24) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 22)
                            .fill(Color.white)
                            .frame(width: 96, height: 96)
                            .shadow(color: Color.black.opacity(0.25), radius: 24, x: 0, y: 8)

                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 56, weight: .bold))
                            .foregroundStyle(Color.tfPrimaryContainer)
                    }

                    Text("TaskFlow")
                        .font(.system(size: 42, weight: .bold))
                        .foregroundStyle(.white)
                        .tracking(-0.5)
                }
                .opacity(logoOpacity)
                .scaleEffect(logoScale)

                Spacer()

                // Slogan + progress bar
                VStack(spacing: 20) {
                    Text(localization.strings.sloganText)
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.8))
                        .tracking(0.2)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.25))
                                .frame(height: 3)
                            Capsule()
                                .fill(Color.white)
                                .frame(width: progressWidth * geo.size.width, height: 3)
                        }
                    }
                    .frame(width: 128, height: 3)
                }
                .opacity(sloganOpacity)
                .offset(y: sloganOffset)
                .padding(.bottom, 64)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.4)) {
                logoOpacity = 1
                logoScale = 1
            }
            withAnimation(.easeOut(duration: 0.4).delay(0.3)) {
                sloganOpacity = 1
                sloganOffset = 0
            }
            withAnimation(.linear(duration: 1.0).delay(0.3)) {
                progressWidth = 1
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                onFinish()
            }
        }
    }
}
