import SwiftUI

struct ResponsibleRule: Identifiable {
    let id = UUID()
    let title: String
    let summary: String
    let details: String
    let symbol: String
    let color: Color
}

struct ResponsibleRulesView: View {
    @State private var selectedRule: ResponsibleRule?

    private let rules = [
        ResponsibleRule(title: "RTP & Volatility", summary: "How mathematics affects risk and session length.", details: "RTP is a long-term statistical measure, not a promise for one session. Higher volatility generally means less frequent and more variable outcomes. Size your stake so normal variance cannot consume the whole bankroll quickly.", symbol: "chart.bar", color: AppTheme.cyan),
        ResponsibleRule(title: "Chasing Losses", summary: "Why increasing bets after losses depletes bankroll.", details: "Past losses do not improve the probability of the next result. Increasing stakes to recover losses compounds risk and can turn a controlled session into an unaffordable one.", symbol: "arrow.triangle.2.circlepath", color: AppTheme.red),
        ResponsibleRule(title: "30 Minute Rule", summary: "How fatigue affects decision quality.", details: "Pause at least every 30 minutes. Check your balance, emotional state and whether you are still following the limits chosen before the session.", symbol: "timer", color: AppTheme.purple),
        ResponsibleRule(title: "Stop-Loss Shield", summary: "Why loss limits matter more than profit targets.", details: "A stop-loss protects money allocated for future sessions and everyday needs. Set it before starting and treat reaching it as the end of the planned session.", symbol: "shield", color: .orange),
        ResponsibleRule(title: "Tilt Detection", summary: "Recognize emotional play and stop early.", details: "Warning signs include urgency, anger, larger unplanned stakes and ignoring the timer. Stop immediately when decisions are driven by emotion instead of the plan.", symbol: "brain.head.profile", color: AppTheme.cyan),
        ResponsibleRule(title: "Slots Advice", summary: "Bonus buys do not change the math.", details: "Bonus purchases accelerate volatility but do not create a player advantage. Include their full cost in the stake and bankroll plan.", symbol: "rectangle.split.3x1", color: AppTheme.pink),
        ResponsibleRule(title: "Wheel Advice", summary: "Bonus segments are rare.", details: "Do not increase stakes simply because a bonus segment has not appeared recently. Each independent result remains governed by the same probabilities.", symbol: "circle.dotted", color: AppTheme.cyan),
        ResponsibleRule(title: "Crash Advice", summary: "Auto cashout protects against greed.", details: "Choose a cashout target before play. A higher target also means a higher chance of crashing first; no multiplier is due.", symbol: "bolt", color: .orange),
        ResponsibleRule(title: "Plinko Advice", summary: "High risk means longer losing streaks.", details: "High-risk layouts concentrate returns in rare outcomes. Use smaller stakes and expect many low multipliers between large results.", symbol: "circle.grid.cross", color: AppTheme.purple),
        ResponsibleRule(title: "Card Games Advice", summary: "The house edge does not disappear.", details: "Strategy may reduce mistakes and variance but does not guarantee profit. Learn the rules, avoid side bets you do not understand and keep fixed limits.", symbol: "suit.spade", color: AppTheme.green)
    ]

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(rules) { rule in
                        Button {
                            selectedRule = rule
                        } label: {
                            HStack(spacing: 16) {
                                Image(systemName: rule.symbol)
                                    .font(.title2)
                                    .frame(width: 56, height: 56)
                                    .background(rule.color.opacity(0.18))
                                    .foregroundStyle(rule.color)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(rule.title)
                                        .font(.headline)
                                    Text(rule.summary)
                                        .font(.subheadline)
                                        .foregroundStyle(AppTheme.secondaryText)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(AppTheme.secondaryText)
                            }
                            .padding()
                            .background(AppTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                        .foregroundStyle(.white)
                    }
                    Text("This tracker supports awareness and discipline. The house always has an edge. Track responsibly.")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .multilineTextAlignment(.center)
                        .padding(24)
                }
                .padding()
            }
        }
        .navigationTitle("Responsible Rules")
        .sheet(item: $selectedRule) { rule in
            NavigationStack {
                VStack(alignment: .leading, spacing: 24) {
                    Image(systemName: rule.symbol)
                        .font(.system(size: 46))
                        .foregroundStyle(rule.color)
                    Text(rule.details)
                        .font(.title3)
                        .lineSpacing(6)
                    Spacer()
                }
                .padding()
                .navigationTitle(rule.title)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { selectedRule = nil }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
}
