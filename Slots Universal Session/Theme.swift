import Combine
import SwiftUI
import UIKit

enum AppTheme {
    static let background = Color(red: 0.035, green: 0.035, blue: 0.06)
    static let surface = Color(red: 0.08, green: 0.085, blue: 0.12)
    static let elevated = Color(red: 0.11, green: 0.115, blue: 0.15)
    static let secondaryText = Color(red: 0.58, green: 0.6, blue: 0.68)
    static let cyan = Color(red: 0, green: 0.76, blue: 0.94)
    static let purple = Color(red: 0.61, green: 0.13, blue: 1)
    static let pink = Color(red: 0.94, green: 0.04, blue: 0.55)
    static let green = Color(red: 0, green: 0.82, blue: 0.48)
    static let red = Color(red: 1, green: 0.25, blue: 0.3)

    static let primaryGradient = LinearGradient(
        colors: [cyan, purple, pink],
        startPoint: .leading,
        endPoint: .trailing
    )

    static func categoryColor(_ category: GameCategory) -> Color {
        switch category {
        case .slots: pink
        case .wheel: cyan
        case .crash: .orange
        case .plinko: purple
        case .cards: green
        }
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack {
            AppTheme.background
            RadialGradient(
                colors: [AppTheme.purple.opacity(0.16), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 420
            )
            RadialGradient(
                colors: [AppTheme.cyan.opacity(0.1), .clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 360
            )
        }
        .ignoresSafeArea()
    }
}

struct GradientButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 54)
            .background(AppTheme.primaryGradient.opacity(configuration.isPressed ? 0.7 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct EmptyStateButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .frame(minWidth: 168, minHeight: 52)
            .background(AppTheme.primaryGradient.opacity(configuration.isPressed ? 0.72 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct SurfaceCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding()
            .background(AppTheme.surface.opacity(0.96))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(.white.opacity(0.08))
            }
    }
}

enum AssetContentMode {
    case cover
    case contain
    case fill
}

struct SafeAssetImage: View {
    let name: String
    var mode: AssetContentMode = .contain

    var body: some View {
        Group {
            if UIImage(named: name) != nil {
                Image(name)
                    .resizable()
                    .aspectRatio(contentMode: mode == .cover ? .fill : .fit)
                    .scaleEffect(mode == .fill ? 1.05 : 1)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppTheme.elevated)
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(
                            AppTheme.primaryGradient,
                            style: StrokeStyle(lineWidth: 1, dash: [6, 5])
                        )
                    VStack(spacing: 8) {
                        Image(systemName: "photo")
                            .font(.title2)
                            .foregroundStyle(AppTheme.cyan)
                        Text(name)
                            .font(.caption2.monospaced())
                            .foregroundStyle(AppTheme.secondaryText)
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                            .minimumScaleFactor(0.65)
                            .padding(.horizontal, 8)
                    }
                }
            }
        }
        .clipped()
        .accessibilityLabel("Image: \(name)")
    }
}

struct MoneyTextField: View {
    let title: String
    @Binding var value: Double

    var body: some View {
        TextField(title, value: $value, format: .number.precision(.fractionLength(0...2)))
            .keyboardType(.decimalPad)
            .textFieldStyle(.plain)
            .padding()
            .background(AppTheme.elevated)
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

extension View {
    func keyboardDismissToolbar() -> some View {
        modifier(KeyboardDismissToolbarModifier())
    }
}

private struct KeyboardDismissToolbarModifier: ViewModifier {
    @State private var isKeyboardVisible = false

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if isKeyboardVisible {
                    HStack {
                        Spacer()
                        Button("Done") {
                            dismissKeyboard()
                        }
                        .font(.body.weight(.semibold))
                        .foregroundStyle(AppTheme.cyan)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                    }
                    .background(.bar)
                    .overlay(alignment: .top) {
                        Divider()
                    }
                }
            }
            .onReceive(
                NotificationCenter.default.publisher(
                    for: UIResponder.keyboardWillShowNotification
                )
            ) { _ in
                isKeyboardVisible = true
            }
            .onReceive(
                NotificationCenter.default.publisher(
                    for: UIResponder.keyboardWillHideNotification
                )
            ) { _ in
                isKeyboardVisible = false
            }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}

extension Double {
    var currencyText: String {
        "$\(Self.amountFormatter.string(from: NSNumber(value: abs(self))) ?? "0")"
    }

    var signedCurrencyText: String {
        let prefix = self > 0 ? "+" : ""
        return prefix + currencyText
    }

    private static let amountFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.usesGroupingSeparator = true
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()
}
