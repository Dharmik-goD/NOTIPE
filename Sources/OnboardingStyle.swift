import AppKit
import SwiftUI

// Visual building blocks for the Notype onboarding window.
// Black ink-on-night look: flat surfaces, white type, no gradients.
// Purely presentational; no setup logic lives here.

enum Onboarding {
    static let bg = Color(red: 0x0B / 255, green: 0x0B / 255, blue: 0x0C / 255)
    static let panel = Color(red: 0x13 / 255, green: 0x13 / 255, blue: 0x15 / 255)
    static let card = Color.white.opacity(0.05)
    static let cardActive = Color.white.opacity(0.09)
    static let line = Color.white.opacity(0.09)
    static let ink = Color(red: 0xFF / 255, green: 0xFF / 255, blue: 0xEB / 255)
    static let soft = Color(red: 0xA8 / 255, green: 0xA8 / 255, blue: 0x98 / 255)
    static let faint = Color.white.opacity(0.32)
    static let accent = Color(red: 0xFF / 255, green: 0xFF / 255, blue: 0xEB / 255)

    static let nsBackground = NSColor(srgbRed: 0x0B / 255, green: 0x0B / 255, blue: 0x0C / 255, alpha: 1)
}

// MARK: - Accent environment

private struct BrandAccentKey: EnvironmentKey {
    static let defaultValue: Color = .notype
}

extension EnvironmentValues {
    /// Accent used by shared components (shortcut rows). Settings keeps the
    /// coral default; onboarding sets white.
    var brandAccent: Color {
        get { self[BrandAccentKey.self] }
        set { self[BrandAccentKey.self] = newValue }
    }
}

// MARK: - Mascot

/// The Notype mascot. Drop a transparent PNG at `Resources/Mascot.png`
/// (bundled as `Mascot.png`); until then the app icon stands in.
struct MascotView: View {
    var size: CGFloat = 96
    var bobbing = true
    @State private var up = false

    private static let image: NSImage = {
        if let url = Bundle.main.url(forResource: "Mascot", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return NSApp.applicationIconImage
    }()

    var body: some View {
        Image(nsImage: Self.image)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
            .offset(y: bobbing && up ? -5 : 0)
            .onAppear {
                guard bobbing else { return }
                withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { up = true }
            }
    }
}

// MARK: - Handwritten "Welcome"

/// A script word that writes itself left to right, like a pen stroke.
struct HandwrittenWord: View {
    let text: String
    var size: CGFloat = 92
    var duration: Double = 1.6
    @State private var progress: CGFloat = 0

    private var font: Font { .notypeSerif(size, italic: true) }

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(Onboarding.ink)
            .fixedSize()
            .mask(
                GeometryReader { proxy in
                    Rectangle()
                        .frame(width: proxy.size.width * progress)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            )
            .onAppear {
                progress = 0
                withAnimation(.easeInOut(duration: duration).delay(0.25)) { progress = 1 }
            }
    }
}

// MARK: - Step chrome

/// Monochrome icon tile shown at the top of each step.
struct StepIcon: View {
    let systemName: String
    var size: CGFloat = 52
    @State private var appeared = false

    var body: some View {
        Image(systemName: systemName)
            .font(.notypeSans(size * 0.4, .medium))
            .foregroundStyle(Onboarding.ink)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(Onboarding.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .stroke(Onboarding.line, lineWidth: 1)
            )
            .scaleEffect(appeared ? 1 : 0.85)
            .opacity(appeared ? 1 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { appeared = true }
            }
    }
}

extension View {
    /// Step heading: white, medium weight, slightly tight.
    func onboardingTitle() -> some View {
        self
            .font(.notypeSerif(30))
            .tracking(-0.3)
            .foregroundStyle(Onboarding.ink)
            .multilineTextAlignment(.center)
    }

    /// Flat dark card with a hairline border.
    func onboardingCard(cornerRadius: CGFloat = 14) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Onboarding.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Onboarding.line, lineWidth: 1)
            )
    }
}

// MARK: - Checklist

enum ChecklistMark {
    case pending, active, done
}

/// One row of the left-hand checklist.
struct ChecklistRow: View {
    let icon: String
    let title: String
    let caption: String
    let mark: ChecklistMark

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(mark == .pending ? Onboarding.line : Onboarding.ink.opacity(mark == .done ? 0 : 0.9), lineWidth: 1.5)
                    .frame(width: 22, height: 22)
                if mark == .done {
                    Circle().fill(Onboarding.ink).frame(width: 22, height: 22)
                    Image(systemName: "checkmark")
                        .font(.notypeSans(10, .bold))
                        .foregroundStyle(Onboarding.bg)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Image(systemName: icon)
                        .font(.notypeSans(10, .semibold))
                        .foregroundStyle(mark == .active ? Onboarding.ink : Onboarding.faint)
                }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.notypeSans(13.5, .medium))
                    .foregroundStyle(mark == .pending ? Onboarding.soft : Onboarding.ink)
                Text(caption)
                    .font(.notypeSans(11.5))
                    .foregroundStyle(mark == .done ? Onboarding.soft : Onboarding.faint)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(height: 50)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(mark == .active ? Onboarding.cardActive : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .stroke(mark == .active ? Onboarding.line : Color.clear, lineWidth: 1)
        )
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: mark)
    }
}

// MARK: - Buttons

/// White pill with black text for the primary action.
struct NotypePrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PrimaryBody(configuration: configuration)
    }

    private struct PrimaryBody: View {
        let configuration: ButtonStyle.Configuration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.notypeSans(13.5, .semibold))
                .foregroundStyle(isEnabled ? Onboarding.bg : Onboarding.faint)
                .padding(.horizontal, 20)
                .padding(.vertical, 9)
                .background(Capsule().fill(isEnabled ? Onboarding.ink : Color.white.opacity(0.08)))
                .scaleEffect(configuration.isPressed ? 0.96 : 1)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
                .contentShape(Capsule())
        }
    }
}

/// Quiet text button for Back / Skip.
struct NotypeGhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.notypeSans(13.5, .medium))
            .foregroundStyle(Onboarding.soft.opacity(configuration.isPressed ? 0.6 : 1))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Capsule().fill(Color.white.opacity(configuration.isPressed ? 0.1 : 0.05)))
            .contentShape(Capsule())
    }
}
