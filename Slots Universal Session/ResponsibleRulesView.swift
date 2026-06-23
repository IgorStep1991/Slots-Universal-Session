import SwiftUI

private enum RuleKind {
    case rtp
    case martingale
    case timer
    case stopLoss
    case tilt
    case bankroll
    case analysis
    case goals
    case category
}

private struct CodeRule: Identifiable {
    let id: String
    let number: Int?
    let categoryLabel: String?
    let icon: String
    let title: String
    let subtitle: String
    let body: String
    let advice: String?
    let color: Color
    let kind: RuleKind
}

struct ResponsibleRulesView: View {
    @State private var expanded: Set<String> = ["rtp"]

    private let universalRules: [CodeRule] = [
        CodeRule(
            id: "rtp",
            number: 1,
            categoryLabel: nil,
            icon: "📊",
            title: "RTP & Volatility",
            subtitle: "Understand the mathematics before risking money.",
            body: "Return to Player (RTP) is the theoretical percentage a game pays back over millions of spins. Volatility defines payout rhythm: low volatility means frequent small wins, high volatility means rare but large wins. Match game volatility to your bankroll and risk tolerance.",
            advice: "Always check RTP before playing. Choose volatility that matches your session bankroll. Never bet high volatility with a short stack.",
            color: AppTheme.green,
            kind: .rtp
        ),
        CodeRule(
            id: "martingale",
            number: 2,
            categoryLabel: nil,
            icon: "📈",
            title: "Martingale Trap",
            subtitle: "Doubling after losses is mathematically dangerous.",
            body: "The Martingale strategy requires doubling your bet after each loss to recover. Just 8 losses in a row turns a $1 bet into a $256 bet. Table limits and bankroll limits make this mathematically unsustainable.",
            advice: "Never use Martingale. It feels safe short-term but leads to catastrophic loss events. Flat betting with proper stop-loss is always superior.",
            color: AppTheme.red,
            kind: .martingale
        ),
        CodeRule(
            id: "timer",
            number: 3,
            categoryLabel: nil,
            icon: "⏱",
            title: "30 Minute Rule",
            subtitle: "Long sessions reduce decision quality dramatically.",
            body: "Cognitive fatigue sets in after 30 minutes of focused gambling. Decision quality degrades, risk tolerance increases, and impulsive bets become more frequent. The 30-minute Pomodoro-style rule preserves discipline.",
            advice: "Set a hard 30-min timer. Take a 10-min break. Walk away, drink water, then decide if you continue. Never continue automatically.",
            color: AppTheme.cyan,
            kind: .timer
        ),
        CodeRule(
            id: "stop-loss",
            number: 4,
            categoryLabel: nil,
            icon: "🛡",
            title: "Stop Loss Shield",
            subtitle: "Protecting capital matters more than chasing wins.",
            body: "A 50% bankroll loss requires a 100% gain just to break even. The asymmetry is brutal. A pre-defined stop loss, set before play, is mechanical protection against emotional continuation.",
            advice: "Set stop loss at 20-30% of session bankroll before you start. It must be non-negotiable. Leave the app when triggered.",
            color: AppTheme.purple,
            kind: .stopLoss
        ),
        CodeRule(
            id: "tilt",
            number: 5,
            categoryLabel: nil,
            icon: "🧠",
            title: "Tilt Detection",
            subtitle: "Emotional control is the most profitable skill.",
            body: "Tilt means playing on emotional autopilot after a loss or a win. It is the single biggest bankroll killer. Recognizing early tilt signs and stopping immediately prevents compulsive, irrational betting.",
            advice: "If you notice irritation or an urge to recoup, stop immediately. Log your emotional state every session.",
            color: Color(red: 1, green: 0.36, blue: 0.18),
            kind: .tilt
        ),
        CodeRule(
            id: "bankroll",
            number: 6,
            categoryLabel: nil,
            icon: "💰",
            title: "Bankroll Management",
            subtitle: "Your bankroll is your tool. Protect it.",
            body: "Professional bankroll management means never risking more than 1-2% per bet, keeping 80% of total funds off-limits for any single session, and never re-depositing in the same day after hitting stop loss.",
            advice: "Divide your total bankroll into 10-20 session units. Never play with more than 1 unit per session.",
            color: AppTheme.green,
            kind: .bankroll
        ),
        CodeRule(
            id: "analysis",
            number: 7,
            categoryLabel: nil,
            icon: "📋",
            title: "Session Analysis",
            subtitle: "Track everything. Improve systematically.",
            body: "Every session should be logged with objective metrics and subjective notes. Patterns only become visible when data accumulates. This app does the tracking, but your job is to be honest.",
            advice: "Never skip the end-of-session log. Five minutes of reflection after every session will compound into better decisions over time.",
            color: AppTheme.cyan,
            kind: .analysis
        ),
        CodeRule(
            id: "goals",
            number: 8,
            categoryLabel: nil,
            icon: "🎯",
            title: "Goal Setting",
            subtitle: "Define success before you start, not after.",
            body: "Goals transform gambling from reactive to strategic. Define monthly targets for each category: discipline, time, bankroll growth, and learning. Review weekly.",
            advice: "Set one primary and one secondary goal per session before starting. Win or lose based on meeting your goals, not just profit.",
            color: AppTheme.pink,
            kind: .goals
        )
    ]

    private let categoryRules: [CodeRule] = [
        CodeRule(
            id: "slots",
            number: nil,
            categoryLabel: "Slots",
            icon: "🎰",
            title: "Bonus Buy Myth",
            subtitle: "",
            body: "Bonus buys cost 80-100x the base bet and have the same RTP as natural triggers. They accelerate variance, not profit.",
            advice: nil,
            color: AppTheme.red,
            kind: .category
        ),
        CodeRule(
            id: "wheel",
            number: nil,
            categoryLabel: "Wheel",
            icon: "🎡",
            title: "Bonus Hunting Costs Money",
            subtitle: "",
            body: "Chasing wheel bonus segments creates a psychological trap. The house edge on bonus segments is often higher than the base game.",
            advice: nil,
            color: AppTheme.purple,
            kind: .category
        ),
        CodeRule(
            id: "crash",
            number: nil,
            categoryLabel: "Crash",
            icon: "💥",
            title: "Greed Kills Profit",
            subtitle: "",
            body: "Set auto cashout before every round. Manual cashout is defeated by greed. The dopamine spike at 2x is engineered to make you wait for 10x.",
            advice: nil,
            color: Color(red: 1, green: 0.36, blue: 0.18),
            kind: .category
        ),
        CodeRule(
            id: "plinko",
            number: nil,
            categoryLabel: "Plinko",
            icon: "🎱",
            title: "Risk vs Reward",
            subtitle: "",
            body: "High risk Plinko pays 1000x but hits less than 0.1% of drops. Only play high risk with max 0.5% of your bankroll per drop.",
            advice: nil,
            color: AppTheme.pink,
            kind: .category
        ),
        CodeRule(
            id: "cards",
            number: nil,
            categoryLabel: "Cards",
            icon: "🃏",
            title: "The House Always Has an Edge",
            subtitle: "",
            body: "Blackjack with basic strategy has about 0.5% house edge. Without it: 2-4%. Learn the math before you sit down.",
            advice: nil,
            color: AppTheme.green,
            kind: .category
        )
    ]

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header

                    sectionTitle("UNIVERSAL RULES")
                    LazyVStack(spacing: 12) {
                        ForEach(universalRules) { rule in
                            CodeRuleCard(
                                rule: rule,
                                isExpanded: expanded.contains(rule.id),
                                toggle: { toggle(rule.id) }
                            )
                        }
                    }

                    sectionTitle("GAME SPECIFIC GUIDELINES")
                    LazyVStack(spacing: 12) {
                        ForEach(categoryRules) { rule in
                            CodeRuleCard(
                                rule: rule,
                                isExpanded: expanded.contains(rule.id),
                                toggle: { toggle(rule.id) }
                            )
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 34)
                .padding(.bottom, 32)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("EDUCATION HUB")
                .font(.caption.weight(.medium))
                .tracking(3)
                .foregroundStyle(AppTheme.secondaryText)
            Text("Gambler's Code")
                .font(.title.bold())
                .foregroundStyle(.white)
            Text("Responsible Rules · Discipline Guide")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.medium))
            .tracking(3)
            .foregroundStyle(AppTheme.secondaryText)
            .padding(.top, 4)
    }

    private func toggle(_ id: String) {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            if expanded.contains(id) {
                expanded.remove(id)
            } else {
                expanded.insert(id)
            }
        }
    }
}

private struct CodeRuleCard: View {
    let rule: CodeRule
    let isExpanded: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 14) {
                    Text(rule.icon)
                        .font(.title3)
                        .frame(width: 48, height: 48)
                        .background(rule.color.opacity(0.18))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(alignment: .leading, spacing: 5) {
                        if let number = rule.number {
                            Text("RULE \(number)")
                                .font(.caption2.weight(.bold))
                                .tracking(1.4)
                                .foregroundStyle(rule.color)
                        } else if let categoryLabel = rule.categoryLabel {
                            Text(categoryLabel)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(rule.color)
                        }

                        Text(rule.title)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)

                        if !rule.subtitle.isEmpty {
                            Text(rule.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                                .multilineTextAlignment(.leading)
                        }
                    }

                    Spacer(minLength: 8)

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                        .padding(.top, 5)
                }
                .padding(16)

                if isExpanded {
                    Divider()
                        .overlay(.white.opacity(0.04))

                    VStack(alignment: .leading, spacing: 16) {
                        Text(rule.body)
                            .font(.subheadline)
                            .lineSpacing(5)
                            .foregroundStyle(.white.opacity(0.72))
                            .multilineTextAlignment(.leading)

                        detailBlock(for: rule)

                        if let advice = rule.advice {
                            AdviceBox(text: advice)
                        }
                    }
                    .padding(16)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .background(rule.color.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(rule.color.opacity(0.22))
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func detailBlock(for rule: CodeRule) -> some View {
        switch rule.kind {
        case .rtp:
            HStack(spacing: 10) {
                VolatilityTile(title: "Low", subtitle: "High Freq", value: "20x", footnote: "RTP 97%", color: AppTheme.green)
                VolatilityTile(title: "Medium", subtitle: "Mid Freq", value: "100x", footnote: "RTP 96%", color: .yellow)
                VolatilityTile(title: "High", subtitle: "Low Freq", value: "5000x", footnote: "RTP 95%", color: AppTheme.red)
            }
        case .martingale:
            VStack(spacing: 8) {
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(Array(["1x", "2x", "4x", "8x", "16x", "32x", "64x", "128x", "256x"].enumerated()), id: \.offset) { index, label in
                        VStack(spacing: 5) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(AppTheme.red.opacity(0.42 + Double(index) * 0.06))
                                .frame(height: CGFloat(5 + index * 8))
                            Text(label)
                                .font(.caption2)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                }
                Text("8 consecutive losses = 256x original bet")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        case .timer:
            VStack(spacing: 8) {
                HStack(spacing: 0) {
                    TimerSegment(text: "0-30 min ✓", color: AppTheme.green)
                    TimerSegment(text: "30-60 min ⚠", color: AppTheme.red)
                    TimerSegment(text: "60+ min ×", color: AppTheme.red.opacity(0.9))
                }
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                HStack {
                    Text("Peak Focus")
                    Spacer()
                    Text("30 min")
                    Spacer()
                    Text("Tilt Zone")
                }
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
            }
        case .stopLoss:
            HStack(spacing: 12) {
                StatBox(value: "-50%", title: "You lose", subtitle: "$1000 → $500", color: AppTheme.red)
                Image(systemName: "arrow.right")
                    .foregroundStyle(AppTheme.secondaryText)
                StatBox(value: "+100%", title: "Needed", subtitle: "$500 → $1000", color: .yellow)
            }
        case .tilt:
            VStack(spacing: 12) {
                TiltLevel(name: "Calm", detail: "Disciplined decisions", progress: 0.2, color: AppTheme.green)
                TiltLevel(name: "Mild Irritation", detail: "Still rational", progress: 0.45, color: .yellow)
                TiltLevel(name: "Frustration", detail: "Bet size increases", progress: 0.7, color: Color(red: 1, green: 0.42, blue: 0.22))
                TiltLevel(name: "Full Tilt", detail: "Reckless bets", progress: 1, color: AppTheme.red)
            }
        case .bankroll:
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                MiniMetric(value: "1-2%", title: "Per bet", subtitle: "of session bank", color: AppTheme.green)
                MiniMetric(value: "20%", title: "Session limit", subtitle: "of total bankroll", color: AppTheme.cyan)
                MiniMetric(value: "5-10", title: "Min sessions", subtitle: "per month target", color: AppTheme.purple)
                MiniMetric(value: "Never", title: "Re-deposit", subtitle: "same day rule", color: AppTheme.red)
            }
        case .analysis:
            VStack(alignment: .leading, spacing: 8) {
                ForEach(["Start Bankroll", "End Result", "Session Duration", "Biggest Win", "Biggest Loss", "Emotional State", "Key Mistakes", "Key Successes"], id: \.self) { item in
                    Label(item, systemImage: "checkmark")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                        .labelStyle(CodeChecklistStyle())
                }
            }
        case .goals:
            VStack(alignment: .leading, spacing: 10) {
                GoalRow(icon: "🛡", title: "Discipline", subtitle: "Stop loss respected 100%", color: AppTheme.purple)
                GoalRow(icon: "⏱", title: "Time", subtitle: "Max 90 min / day", color: AppTheme.cyan)
                GoalRow(icon: "💰", title: "Bankroll", subtitle: "+5% monthly target", color: AppTheme.green)
                GoalRow(icon: "📚", title: "Learning", subtitle: "1 new strategy / week", color: .yellow)
            }
        case .category:
            HStack(spacing: 8) {
                DoDontBox(title: "DO", subtitle: "Play with discipline", color: AppTheme.green)
                DoDontBox(title: "DON'T", subtitle: "Chase, tilt, or rebuy", color: AppTheme.red)
            }
        }
    }
}

private struct AdviceBox: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("💡 PRACTICAL ADVICE")
                .font(.caption2.weight(.medium))
                .tracking(1.6)
                .foregroundStyle(AppTheme.secondaryText)
            Text(text)
                .font(.subheadline)
                .lineSpacing(4)
                .foregroundStyle(.white.opacity(0.78))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.white.opacity(0.06))
        }
    }
}

private struct VolatilityTile: View {
    let title: String
    let subtitle: String
    let value: String
    let footnote: String
    let color: Color

    var body: some View {
        VStack(spacing: 5) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(color)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
            Text(value)
                .font(.headline.monospaced().weight(.bold))
                .foregroundStyle(.white)
            Text(footnote)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(color.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(color.opacity(0.22))
        }
    }
}

private struct TimerSegment: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .background(color)
    }
}

private struct StatBox: View {
    let value: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2.monospaced().weight(.bold))
                .foregroundStyle(color)
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 15)
        .background(color.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(color.opacity(0.22))
        }
    }
}

private struct TiltLevel: View {
    let name: String
    let detail: String
    let progress: Double
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(color)
                        .frame(width: 9, height: 9)
                    Text(name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                }
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .frame(width: 110, alignment: .leading)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.1))
                    Capsule()
                        .fill(color)
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 5)
        }
    }
}

private struct MiniMetric: View {
    let value: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(value)
                .font(.headline.monospaced().weight(.bold))
                .foregroundStyle(color)
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(color.opacity(0.18))
        }
    }
}

private struct GoalRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Text(icon)
                .frame(width: 34, height: 34)
                .background(color.opacity(0.18))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(color)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
    }
}

private struct DoDontBox: View {
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption.monospaced().weight(.bold))
                .foregroundStyle(color)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(color.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(color.opacity(0.18))
        }
    }
}

private struct CodeChecklistStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon
                .font(.caption2.weight(.bold))
                .foregroundStyle(AppTheme.green)
                .frame(width: 18, height: 18)
                .background(AppTheme.green.opacity(0.18))
                .clipShape(RoundedRectangle(cornerRadius: 5))
            configuration.title
        }
    }
}
