import AudioToolbox
import Combine
import SwiftUI

struct LiveSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store
    @State private var now = Date()
    @State private var stake = 0.0
    @State private var payout = 0.0
    @State private var note = ""
    @State private var selectedEvent = ""
    @State private var showFinishConfirmation = false
    @State private var lastAlertedReason: SessionEndReason?

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                if let session = store.activeSession {
                    ScrollView {
                        VStack(spacing: 20) {
                            sessionIdentity(session)
                            sessionHeader(session)
                            metrics(session)
                            limitMetrics(session)
                            eventEntry(session)
                            eventHistory(session)
                            Button("Cash Out") {
                                showFinishConfirmation = true
                            }
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(AppTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay {
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(.white.opacity(0.1))
                            }
                        }
                        .padding(24)
                    }
                    .safeAreaInset(edge: .bottom) {
                        if let reason = session.triggeredReason, !session.limitAcknowledged {
                            limitPanel(reason: reason)
                        }
                    }
                } else {
                    ContentUnavailableView("Session Finished", systemImage: "checkmark.circle")
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .onReceive(timer) { date in
                now = date
                alertForLimitIfNeeded()
            }
            .confirmationDialog(
                "Finish this session?",
                isPresented: $showFinishConfirmation,
                titleVisibility: .visible
            ) {
                Button("Finish Session", role: .destructive) {
                    store.finishActiveSession()
                    dismiss()
                }
                Button("Keep Tracking", role: .cancel) {}
            } message: {
                Text("The current result will be saved to History.")
            }
        }
        .keyboardDismissToolbar()
        .interactiveDismissDisabled(store.activeSession != nil)
    }

    private func sessionIdentity(_ session: GamingSession) -> some View {
        HStack(spacing: 14) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 42, height: 42)
                    .background(AppTheme.surface)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(AppTheme.secondaryText)
            .accessibilityLabel("Close live session")

            VStack(alignment: .leading, spacing: 8) {
                Text(session.gameName)
                    .font(.title2.bold())
                    .lineLimit(1)
                HStack(spacing: 7) {
                    if UIImage(named: session.category.assetName) != nil {
                        Image(session.category.assetName)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 22, height: 22)
                    } else {
                        Image(systemName: session.category.symbol)
                    }
                    Text(session.category.title)
                        .font(.caption)
                }
                .foregroundStyle(AppTheme.categoryColor(session.category))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppTheme.categoryColor(session.category).opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 9))
            }
            Spacer()
        }
    }

    private func sessionHeader(_ session: GamingSession) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(
                    LinearGradient(
                        colors: [
                            AppTheme.purple.opacity(0.18),
                            AppTheme.cyan.opacity(0.12),
                            AppTheme.surface
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: 24)
                .stroke(.white.opacity(0.1))

            ZStack {
                Circle()
                    .stroke(.white.opacity(0.08), lineWidth: 11)
                Circle()
                    .trim(from: 0, to: sessionProgress(session))
                    .stroke(
                        AngularGradient(
                            colors: [AppTheme.cyan, AppTheme.purple, AppTheme.pink, AppTheme.cyan],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 11, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 7) {
                    Text("Session Time")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                    Text(remainingTimeText(for: session))
                        .font(.system(size: 38, weight: .medium, design: .monospaced))
                    Text("of \(session.plannedDurationMinutes):00")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .frame(width: 184, height: 184)
        }
        .frame(height: 240)
    }

    private func metrics(_ session: GamingSession) -> some View {
        HStack(spacing: 12) {
            metric(title: "Balance", value: session.currentBalance.currencyText, color: .white)
            metric(
                title: "P/L",
                value: session.profit.signedCurrencyText,
                color: session.profit >= 0 ? AppTheme.green : AppTheme.red
            )
            metric(
                title: "ROI",
                value: session.roi.formatted(.number.precision(.fractionLength(1))) + "%",
                color: session.roi >= 0 ? AppTheme.green : AppTheme.red
            )
        }
    }

    private func limitMetrics(_ session: GamingSession) -> some View {
        HStack(spacing: 12) {
            limitMetric(
                title: "Take Profit",
                icon: "target",
                value: "+" + session.takeProfit.currencyText,
                progress: min(max(session.profit, 0) / max(session.takeProfit, 1), 1),
                color: AppTheme.green
            )
            limitMetric(
                title: "Stop Loss",
                icon: "shield",
                value: "-" + session.stopLoss.currencyText,
                progress: min(max(-session.profit, 0) / max(session.stopLoss, 1), 1),
                color: AppTheme.red
            )
        }
    }

    private func limitMetric(
        title: String,
        icon: String,
        value: String,
        progress: Double,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            Text(value)
                .font(.title3.monospaced())
                .foregroundStyle(color)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.07))
                    Capsule()
                        .fill(color)
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(color.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(color.opacity(0.25))
        }
    }

    private func metric(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            Text(value)
                .font(.headline.monospaced())
                .foregroundStyle(color)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func eventEntry(_ session: GamingSession) -> some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 14) {
                Label("Session Event", systemImage: "sparkles")
                    .font(.headline)
                eventButtons(for: session.category)

                HStack {
                    MoneyTextField(title: "Stake", value: $stake)
                    MoneyTextField(title: "Payout", value: $payout)
                }
                TextField("Optional note", text: $note, axis: .vertical)
                    .padding()
                    .background(AppTheme.elevated)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                Button("Add Event") {
                    store.addEvent(
                        kind: selectedEvent.isEmpty ? eventNames(for: session.category)[0] : selectedEvent,
                        stake: stake,
                        payout: payout,
                        note: note
                    )
                    stake = 0
                    payout = 0
                    note = ""
                    alertForLimitIfNeeded()
                }
                .buttonStyle(GradientButtonStyle())
                .disabled(
                    stake < 0 ||
                    payout < 0 ||
                    (session.triggeredReason != nil && !session.limitAcknowledged)
                )

                Text("Balance change: \((payout - stake).signedCurrencyText)")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
    }

    private func eventButtons(for category: GameCategory) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())]) {
            ForEach(eventNames(for: category), id: \.self) { event in
                Button {
                    selectedEvent = event
                } label: {
                    Text(event)
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .background(
                            selectedEvent == event
                                ? AppTheme.categoryColor(category).opacity(0.35)
                                : AppTheme.elevated
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .foregroundStyle(.white)
            }
        }
    }

    private func eventHistory(_ session: GamingSession) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent Events").font(.headline)
            if session.events.isEmpty {
                Text("No events recorded yet.")
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 80)
                    .background(AppTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                ForEach(session.events.reversed().prefix(5)) { event in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(event.kind)
                            Text(event.date, style: .time)
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                        Spacer()
                        Text(event.change.signedCurrencyText)
                            .font(.body.monospaced())
                            .foregroundStyle(event.change >= 0 ? AppTheme.green : AppTheme.red)
                    }
                    .padding()
                    .background(AppTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }

    private func limitPanel(reason: SessionEndReason) -> some View {
        VStack(spacing: 12) {
            Label(limitTitle(reason), systemImage: "exclamationmark.shield.fill")
                .font(.headline)
            Text("New events are paused. Finish now or deliberately continue this session.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
            HStack {
                Button("Finish") {
                    store.finishActiveSession(reason: reason)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.red)
                Button("Continue Mindfully") {
                    store.acknowledgeLimit()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(.ultraThinMaterial)
    }

    private func eventNames(for category: GameCategory) -> [String] {
        switch category {
        case .slots: ["Basic Spin", "Bonus Game", "Buy Bonus", "Jackpot"]
        case .wheel: ["Base Segment", "Multiplier", "Bonus Round", "Jackpot"]
        case .crash: ["Successful Cashout", "Crashed Early"]
        case .plinko: ["x0.2–x1", "x1–x10", "x10+"]
        case .cards: ["Win", "Loss", "Push"]
        }
    }

    private func sessionProgress(_ session: GamingSession) -> Double {
        let total = max(Double(session.plannedDurationMinutes * 60), 1)
        return min(max(session.duration / total, 0), 1)
    }

    private func remainingTimeText(for session: GamingSession) -> String {
        let total = session.plannedDurationMinutes * 60
        let elapsed = max(0, Int(now.timeIntervalSince(session.startedAt)))
        let remaining = max(0, total - elapsed)
        return String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    private func limitTitle(_ reason: SessionEndReason) -> String {
        switch reason {
        case .takeProfit: "Take-Profit Reached"
        case .stopLoss: "Stop-Loss Reached"
        case .timer: "Session Timer Finished"
        case .manual: "Session Limit Reached"
        }
    }

    private func alertForLimitIfNeeded() {
        guard let reason = store.activeSession?.triggeredReason,
              store.activeSession?.limitAcknowledged == false,
              lastAlertedReason != reason
        else { return }
        lastAlertedReason = reason
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        if store.settings.limitAlerts {
            AudioServicesPlaySystemSound(1005)
        }
    }
}
