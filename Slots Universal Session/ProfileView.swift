import SwiftUI

enum EditableLimit: String, Identifiable {
    case bankroll = "Starting Bankroll"
    case takeProfit = "Take Profit"
    case stopLoss = "Stop Loss"
    case timer = "Session Timer"

    var id: String { rawValue }
}

struct ProfileView: View {
    @Environment(AppStore.self) private var store
    @State private var draft = PersonalSettings()
    @State private var editingLimit: EditableLimit?

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Profile & Settings")
                            .font(.largeTitle.bold())
                        Text("Manage limits, notifications and game library.")
                            .foregroundStyle(AppTheme.secondaryText)
                    }

                    sectionTitle("PERSONAL LIMITS")
                    SurfaceCard {
                        VStack(spacing: 0) {
                            limitRow(
                                .bankroll,
                                subtitle: "Default session balance",
                                icon: "dollarsign",
                                value: draft.startingBankroll.currencyText,
                                color: AppTheme.cyan
                            )
                            Divider()
                            limitRow(
                                .takeProfit,
                                subtitle: "Win target",
                                icon: "arrow.up.right",
                                value: "+" + draft.takeProfit.currencyText,
                                color: AppTheme.green
                            )
                            Divider()
                            limitRow(
                                .stopLoss,
                                subtitle: "Loss limit",
                                icon: "arrow.down.right",
                                value: "-" + draft.stopLoss.currencyText,
                                color: AppTheme.red
                            )
                            Divider()
                            limitRow(
                                .timer,
                                subtitle: "Max duration",
                                icon: "clock",
                                value: "\(draft.sessionDurationMinutes) min",
                                color: AppTheme.purple
                            )
                        }
                    }

                    sectionTitle("NOTIFICATIONS")
                    SurfaceCard {
                        VStack(spacing: 0) {
                            notificationRow(
                                title: "Push Notifications",
                                subtitle: "App alerts",
                                icon: "bell",
                                color: AppTheme.cyan,
                                isOn: $draft.pushNotifications
                            )
                            Divider()
                            notificationRow(
                                title: "Limit Alerts",
                                subtitle: "Bankroll warnings",
                                icon: "exclamationmark.circle",
                                color: .orange,
                                isOn: $draft.limitAlerts
                            )
                            Divider()
                            notificationRow(
                                title: "Session Reminder",
                                subtitle: "Time notifications",
                                icon: "timer",
                                color: AppTheme.purple,
                                isOn: $draft.sessionReminder
                            )
                        }
                    }
                    .onChange(of: draft) {
                        store.updateSettings(draft)
                    }
                }
                .padding()
                .padding(.top, store.activeSession == nil ? 0 : 44)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { draft = store.settings }
        .sheet(item: $editingLimit) { limit in
            LimitEditorView(limit: limit, settings: $draft) {
                store.updateSettings(draft)
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(AppTheme.secondaryText)
    }

    private func limitRow(
        _ limit: EditableLimit,
        subtitle: String,
        icon: String,
        value: String,
        color: Color
    ) -> some View {
        Button {
            editingLimit = limit
        } label: {
            HStack {
                Image(systemName: icon)
                    .frame(width: 36, height: 36)
                    .foregroundStyle(color)
                    .background(color.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 3) {
                    Text(limit.rawValue)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Spacer()
                Text(value)
                    .font(.body.monospaced())
                    .foregroundStyle(
                        limit == .takeProfit
                            ? AppTheme.green
                            : limit == .stopLoss ? AppTheme.red : .white
                    )
                Image(systemName: "chevron.right")
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .padding(.vertical, 10)
        }
        .foregroundStyle(.white)
    }

    private func notificationRow(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        isOn: Binding<Bool>
    ) -> some View {
        Toggle(isOn: isOn) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .frame(width: 36, height: 36)
                    .foregroundStyle(color)
                    .background(color.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
        }
        .tint(AppTheme.purple)
        .padding(.vertical, 10)
    }
}

struct LimitEditorView: View {
    @Environment(\.dismiss) private var dismiss
    let limit: EditableLimit
    @Binding var settings: PersonalSettings
    let onSave: () -> Void
    @State private var value = 0.0

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                VStack(spacing: 24) {
                    Text("CURRENT VALUE")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                    TextField("Value", value: $value, format: .number.precision(.fractionLength(0...2)))
                        .font(.largeTitle.monospaced())
                        .multilineTextAlignment(.center)
                        .keyboardType(.decimalPad)
                        .padding()
                        .background(AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    Button("Save") {
                        applyValue()
                        onSave()
                        dismiss()
                    }
                    .buttonStyle(GradientButtonStyle())
                    .disabled(value <= 0)
                }
                .padding()
            }
            .navigationTitle("Edit \(limit.rawValue)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .keyboardDismissToolbar()
            .onAppear { value = currentValue }
        }
        .presentationDetents([.medium])
    }

    private var currentValue: Double {
        switch limit {
        case .bankroll: settings.startingBankroll
        case .takeProfit: settings.takeProfit
        case .stopLoss: settings.stopLoss
        case .timer: Double(settings.sessionDurationMinutes)
        }
    }

    private func applyValue() {
        switch limit {
        case .bankroll: settings.startingBankroll = value
        case .takeProfit: settings.takeProfit = value
        case .stopLoss: settings.stopLoss = value
        case .timer: settings.sessionDurationMinutes = max(5, Int(value))
        }
    }
}
