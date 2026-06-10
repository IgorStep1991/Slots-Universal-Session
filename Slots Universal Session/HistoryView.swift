import SwiftUI

struct HistoryView: View {
    @Environment(AppStore.self) private var store
    @State private var editingSession: GamingSession?
    @State private var note = ""

    var body: some View {
        ZStack {
            AppBackground()
            if store.sessions.isEmpty {
                ContentUnavailableView {
                    Label("No Sessions Yet", systemImage: "clock")
                } description: {
                    Text("Complete your first gaming session to build a history.")
                } actions: {
                    Button("Open Library") { store.selectedTab = .library }
                        .buttonStyle(EmptyStateButtonStyle())
                }
            } else {
                List {
                    ForEach(store.sessions) { session in
                        SessionHistoryCard(session: session)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .swipeActions {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    store.deleteSession(session)
                                }
                                Button("Note", systemImage: "square.and.pencil") {
                                    note = session.note
                                    editingSession = session
                                }
                                .tint(AppTheme.purple)
                            }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("Session History")
        .sheet(item: $editingSession) { session in
            NavigationStack {
                Form {
                    TextField("Session note", text: $note, axis: .vertical)
                        .lineLimit(5...10)
                }
                .navigationTitle("Edit Note")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { editingSession = nil }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            store.updateSessionNote(id: session.id, note: note)
                            editingSession = nil
                        }
                    }
                }
                .keyboardDismissToolbar()
            }
        }
    }
}

struct SessionHistoryCard: View {
    let session: GamingSession

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(AppTheme.categoryColor(session.category))
                    if UIImage(named: session.category.assetName) != nil {
                        Image(session.category.assetName)
                            .resizable()
                            .scaledToFit()
                            .padding(9)
                    } else {
                        Image(systemName: session.category.symbol)
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 56, height: 56)
                .fixedSize()

                VStack(alignment: .leading, spacing: 6) {
                    Text(session.gameName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(session.category.title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(AppTheme.categoryColor(session.category))
                        .clipShape(Capsule())

                    HStack(spacing: 6) {
                        Text(session.startedAt.formatted(.dateTime.month(.abbreviated).day().year()))
                            .lineLimit(1)
                        Text("•")
                        Image(systemName: "clock")
                        Text(durationText)
                            .lineLimit(1)
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: true, vertical: false)
                }
                .layoutPriority(1)

                Spacer(minLength: 6)

                VStack(spacing: 3) {
                    Text(session.profit.signedCurrencyText)
                        .font(.headline.monospaced())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("Result")
                        .font(.caption2)
                }
                .foregroundStyle(session.profit >= 0 ? AppTheme.green : AppTheme.red)
                .frame(width: 76, height: 58)
                .background(
                    (session.profit >= 0 ? AppTheme.green : AppTheme.red)
                        .opacity(0.15)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            (session.profit >= 0 ? AppTheme.green : AppTheme.red)
                                .opacity(0.55)
                        )
                }
            }

            if !session.note.isEmpty {
                Text("“\(session.note)”")
                    .font(.system(size: 12).italic())
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineLimit(2)
            } else {
                Text("No session note")
                    .font(.system(size: 12).italic())
                    .foregroundStyle(AppTheme.secondaryText.opacity(0.55))
                    .lineLimit(1)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 142, alignment: .topLeading)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(.white.opacity(0.08))
        }
    }

    private var durationText: String {
        let minutes = max(1, Int(session.duration / 60))
        return "\(minutes) min"
    }
}
