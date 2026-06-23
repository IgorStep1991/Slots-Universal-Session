import PhotosUI
import SwiftUI

struct LibraryView: View {
    @Environment(AppStore.self) private var store
    @State private var gameToDelete: GameProfile?

    var body: some View {
        ZStack {
            AppBackground()
            if store.games.isEmpty {
                ContentUnavailableView {
                    Label("No Games Yet", systemImage: "gamecontroller")
                } description: {
                    Text("Add your first game and start tracking sessions.")
                } actions: {
                    Button("Create Game") {
                        store.beginCreatingGame()
                    }
                    .buttonStyle(EmptyStateButtonStyle())
                }
            } else {
                GeometryReader { geometry in
                    let horizontalPadding: CGFloat = 16
                    let columnSpacing: CGFloat = 12
                    let cardWidth = max(
                        (geometry.size.width - horizontalPadding * 2 - columnSpacing) / 2,
                        0
                    )
                    let columns = [
                        GridItem(.fixed(cardWidth), spacing: columnSpacing),
                        GridItem(.fixed(cardWidth), spacing: columnSpacing)
                    ]

                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(store.games) { game in
                                NavigationLink(value: game) {
                                    GameCard(game: game, width: cardWidth)
                                }
                                .frame(width: cardWidth)
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("Delete", systemImage: "trash", role: .destructive) {
                                        gameToDelete = game
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, horizontalPadding)
                        .padding(.vertical, 16)
                        .padding(.top, store.activeSession == nil ? 0 : 44)
                    }
                }
            }
        }
        .navigationTitle("My Library")
        .sheet(isPresented: Binding(
            get: { store.isCreatingGame },
            set: { store.isCreatingGame = $0 }
        )) {
            NavigationStack {
                GameEditorView()
                    .id(store.createRequestID)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    store.beginCreatingGame()
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Create game")
            }
        }
        .navigationDestination(for: GameProfile.self) { game in
            GameDetailView(gameID: game.id)
        }
        .confirmationDialog(
            "Delete this game?",
            isPresented: Binding(
                get: { gameToDelete != nil },
                set: { if !$0 { gameToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete Game", role: .destructive) {
                if let gameToDelete { store.delete(game: gameToDelete) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its session history will remain available.")
        }
    }
}

struct GameCard: View {
    @Environment(AppStore.self) private var store
    let game: GameProfile
    let width: CGFloat

    private var gameSessions: [GamingSession] {
        store.sessions.filter { $0.gameID == game.id }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            GameCover(game: game)
                .frame(height: 148)
                .frame(maxWidth: .infinity)
                .clipped()

            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 7) {
                    if UIImage(named: game.category.assetName) != nil {
                        Image(game.category.assetName)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 18, height: 18)
                    } else {
                        Image(systemName: game.category.symbol)
                    }
                    Text(game.category.title)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(AppTheme.categoryColor(game.category))
                .clipShape(RoundedRectangle(cornerRadius: 9))

                HStack(alignment: .bottom, spacing: 8) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Sessions")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.secondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Text("\(gameSessions.count)")
                            .font(.body.monospaced())
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .trailing, spacing: 5) {
                        Text("Last Result")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.secondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        let result = gameSessions.first?.profit ?? 0
                        Text(result.signedCurrencyText)
                            .font(.body.monospaced())
                            .foregroundStyle(result >= 0 ? AppTheme.green : AppTheme.red)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .frame(width: width, height: 278, alignment: .topLeading)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(.white.opacity(0.08))
        }
        .clipped()
    }
}

struct GameCover: View {
    @Environment(AppStore.self) private var store
    let game: GameProfile

    var body: some View {
        if let data = store.coverData(filename: game.coverFilename),
           let image = UIImage(data: data) {
            GeometryReader { geometry in
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(
                        width: geometry.size.width,
                        height: geometry.size.height
                    )
                    .clipped()
            }
        } else {
            ZStack {
                LinearGradient(
                    colors: [
                        AppTheme.categoryColor(game.category).opacity(0.65),
                        AppTheme.surface
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Image(systemName: game.category.symbol)
                    .font(.system(size: 46))
                    .foregroundStyle(.white)
                Text(game.category.assetName)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(8)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
    }
}

struct GameEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store
    @State private var draft: GameProfile
    @State private var photoItem: PhotosPickerItem?
    @State private var selectedPhotoData: Data?
    @State private var validationMessage: String?
    @State private var showingCategorySettings = false

    private let editing: Bool

    init(game: GameProfile? = nil) {
        let initial = game ?? GameProfile(name: "", category: .slots)
        _draft = State(initialValue: initial)
        editing = game != nil
    }

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    Text(editing ? "Edit Game" : "Create Game")
                        .font(.largeTitle.bold())

                    Text("Cover Art")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)

                    PhotosPicker(selection: $photoItem, matching: .images) {
                        ZStack {
                            if let selectedPhotoData,
                               let image = UIImage(data: selectedPhotoData) {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                            } else if draft.coverFilename != nil {
                                GameCover(game: draft)
                            } else {
                                RoundedRectangle(cornerRadius: 22)
                                    .fill(AppTheme.elevated)
                                RoundedRectangle(cornerRadius: 22)
                                    .strokeBorder(
                                        .white.opacity(0.25),
                                        style: StrokeStyle(lineWidth: 2, dash: [5, 4])
                                    )
                                VStack(spacing: 12) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 32))
                                        .frame(width: 64, height: 64)
                                        .background(.white.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                    Text("Upload Cover")
                                        .foregroundStyle(AppTheme.secondaryText)
                                    Text("Choose from gallery")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.secondaryText.opacity(0.7))
                                }
                            }
                        }
                        .frame(height: 190)
                        .clipShape(RoundedRectangle(cornerRadius: 22))
                    }

                    editorField(title: "Game Name") {
                        TextField("Sweet Bonanza", text: $draft.name)
                            .textInputAutocapitalization(.words)
                            .onChange(of: draft.name) {
                                if draft.name.count > 40 {
                                    draft.name = String(draft.name.prefix(40))
                                }
                            }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Select Category")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                        LazyVGrid(
                            columns: [GridItem(.flexible()), GridItem(.flexible())],
                            spacing: 12
                        ) {
                            ForEach(GameCategory.allCases) { category in
                                categoryButton(category)
                            }
                        }
                    }

                    editorField(title: "Description (Optional)") {
                        TextField(
                            "Add notes about this game profile...",
                            text: $draft.gameDescription,
                            axis: .vertical
                        )
                        .lineLimit(5...8)
                    }

                    if let validationMessage {
                        Label(validationMessage, systemImage: "exclamationmark.triangle")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.red)
                    }

                    Button("Save Game") {
                        saveGame()
                    }
                    .buttonStyle(GradientButtonStyle())
                }
                .padding(24)
                .padding(.bottom, 24)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .keyboardDismissToolbar()
        .navigationDestination(isPresented: $showingCategorySettings) {
            CategorySettingsView(
                category: draft.category,
                gameName: draft.name,
                configuration: $draft.configuration
            )
        }
        .onChange(of: photoItem) {
            Task {
                selectedPhotoData = try? await photoItem?.loadTransferable(type: Data.self)
            }
        }
    }

    private func editorField<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            content()
                .padding()
                .background(AppTheme.elevated)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private func categoryButton(_ category: GameCategory) -> some View {
        Button {
            draft.category = category
            showingCategorySettings = true
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13)
                        .fill(AppTheme.categoryColor(category).opacity(0.22))
                    if UIImage(named: category.assetName) != nil {
                        Image(category.assetName)
                            .resizable()
                            .scaledToFit()
                            .padding(7)
                    } else {
                        Image(systemName: category.symbol)
                            .font(.title2)
                            .foregroundStyle(AppTheme.categoryColor(category))
                    }
                }
                .frame(width: 50, height: 50)
                Text(category.title)
                    .font(.subheadline.weight(.medium))
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 76)
            .background(AppTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        draft.category == category
                            ? AppTheme.categoryColor(category)
                            : .white.opacity(0.08),
                        lineWidth: draft.category == category ? 1.5 : 1
                    )
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .accessibilityLabel("\(category.title) settings")
    }

    private func saveGame() {
        validationMessage = nil
        let trimmed = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            validationMessage = "Enter a game name."
            return
        }
        draft.name = trimmed
        do {
            if let selectedPhotoData {
                draft.coverFilename = try store.storeCover(
                    data: selectedPhotoData,
                    previousFilename: draft.coverFilename
                )
            }
            store.save(game: draft)
            if editing {
                dismiss()
            } else {
                store.createRequestID = UUID()
                store.selectedTab = .library
                store.isCreatingGame = false
                dismiss()
            }
        } catch {
            validationMessage = "The cover image could not be saved."
        }
    }
}

struct CategorySettingsView: View {
    @Environment(\.dismiss) private var dismiss
    let category: GameCategory
    let gameName: String
    @Binding var configuration: CategoryConfiguration

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    switch category {
                    case .slots:
                        slotsSettings
                    case .crash:
                        crashSettings
                    case .wheel:
                        simpleSettings(
                            fields: AnyView(
                                VStack(spacing: 16) {
                                    OptionalIntField(title: "Segment Count", value: $configuration.segmentCount)
                                    OptionalDoubleField(title: "Estimated Bonus Chance (%)", value: $configuration.bonusChance)
                                    settingsTextField(title: "Bonus Types", text: bonusTypesBinding)
                                }
                            )
                        )
                    case .plinko:
                        simpleSettings(
                            fields: AnyView(
                                VStack(spacing: 16) {
                                    OptionalIntField(title: "Rows / Lines", value: $configuration.rowCount)
                                    volatilityPicker(title: "Risk Level", selection: $configuration.riskLevel)
                                    OptionalDoubleField(title: "Maximum Multiplier", value: $configuration.maximumMultiplier)
                                }
                            )
                        )
                    case .cards:
                        simpleSettings(
                            fields: AnyView(
                                VStack(spacing: 16) {
                                    settingsCard {
                                        Picker("Game Type", selection: $configuration.cardGameType) {
                                            ForEach(["Blackjack", "Roulette", "Baccarat", "Poker"], id: \.self) {
                                                Text($0)
                                            }
                                        }
                                    }
                                    OptionalDoubleField(title: "House Edge (%)", value: $configuration.houseEdge)
                                    settingsTextField(title: "Rule Notes", text: $configuration.rulesNotes)
                                }
                            )
                        )
                    }

                    Button("Save Settings") {
                        dismiss()
                    }
                    .buttonStyle(GradientButtonStyle())
                }
                .padding(24)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("\(category.title) Settings")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                }
                .accessibilityLabel("Save settings and go back")
            }
        }
        .keyboardDismissToolbar()
    }

    private var slotsSettings: some View {
        VStack(alignment: .leading, spacing: 22) {
            settingsSubtitle
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("RTP (Return to Player)")
                    Spacer()
                    Text("\(Int(configuration.rtp ?? 96))%")
                        .font(.title3.monospaced())
                }
                Slider(
                    value: Binding(
                        get: { configuration.rtp ?? 96 },
                        set: { configuration.rtp = $0 }
                    ),
                    in: 85...99,
                    step: 1
                )
                .tint(AppTheme.green)
                HStack {
                    Text("85%")
                    Spacer()
                    Text("Excellent").foregroundStyle(AppTheme.green)
                    Spacer()
                    Text("99%")
                }
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            }
            .padding()
            .background(AppTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18))

            infoStrip("Higher RTP means better long-term returns for players")
            volatilityPicker(title: "Volatility", selection: $configuration.volatility)

            VStack(alignment: .leading, spacing: 10) {
                Text("Bet Range").foregroundStyle(AppTheme.secondaryText)
                HStack {
                    OptionalDoubleField(title: "Minimum Bet", value: $configuration.minimumBet)
                    OptionalDoubleField(title: "Maximum Bet", value: $configuration.maximumBet)
                }
                spreadStrip(
                    title: "Bet Spread",
                    value: "\(configuration.minimumBet?.currencyText ?? "$0") – \(configuration.maximumBet?.currencyText ?? "$0")"
                )
            }

            settingsTextField(title: "Paylines / Mechanic", text: $configuration.payoutMechanic)
        }
    }

    private var crashSettings: some View {
        VStack(alignment: .leading, spacing: 22) {
            settingsSubtitle
            VStack(alignment: .leading, spacing: 10) {
                Text("Multiplier Range").foregroundStyle(AppTheme.secondaryText)
                HStack {
                    OptionalDoubleField(title: "Minimum", value: $configuration.minimumMultiplier)
                    OptionalDoubleField(title: "Maximum", value: $configuration.maximumMultiplier)
                }
                spreadStrip(
                    title: "Multiplier Spread",
                    value: "\(multiplier(configuration.minimumMultiplier)) – \(multiplier(configuration.maximumMultiplier))"
                )
            }

            VStack(alignment: .leading, spacing: 12) {
                Toggle("Auto Cashout", isOn: autoCashoutEnabled)
                    .tint(AppTheme.purple)
                if configuration.autoCashout != nil {
                    settingsCard {
                        VStack(spacing: 14) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 36))
                                .frame(width: 80, height: 80)
                                .foregroundStyle(.white)
                                .background(
                                    LinearGradient(
                                        colors: [.orange, .red],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                            Text("Auto Cashout At")
                                .foregroundStyle(AppTheme.secondaryText)
                            TextField(
                                "2.00",
                                value: $configuration.autoCashout,
                                format: .number.precision(.fractionLength(2))
                            )
                            .font(.system(size: 40, design: .monospaced))
                            .multilineTextAlignment(.center)
                            .keyboardType(.decimalPad)
                            Text("Automatically cash out when reached")
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            infoStrip("Auto cashout helps you secure wins at your target multiplier")
            volatilityPicker(title: "Volatility", selection: $configuration.volatility)
        }
    }

    private var settingsSubtitle: some View {
        Text(gameName.isEmpty ? "New Game" : gameName)
            .font(.subheadline)
            .foregroundStyle(AppTheme.secondaryText)
    }

    private func simpleSettings(fields: AnyView) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            settingsSubtitle
            fields
        }
    }

    private var bonusTypesBinding: Binding<String> {
        Binding(
            get: { configuration.bonusTypes.sorted().joined(separator: ", ") },
            set: {
                configuration.bonusTypes = Set(
                    $0.split(separator: ",").map {
                        $0.trimmingCharacters(in: .whitespacesAndNewlines)
                    }.filter { !$0.isEmpty }
                )
            }
        )
    }

    private var autoCashoutEnabled: Binding<Bool> {
        Binding(
            get: { configuration.autoCashout != nil },
            set: { configuration.autoCashout = $0 ? (configuration.autoCashout ?? 2) : nil }
        )
    }

    private func volatilityPicker(title: String, selection: Binding<Volatility>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).foregroundStyle(AppTheme.secondaryText)
            HStack(spacing: 12) {
                ForEach(Volatility.allCases) { value in
                    Button {
                        selection.wrappedValue = value
                    } label: {
                        VStack(spacing: 10) {
                            Circle()
                                .fill(volatilityColor(value))
                                .frame(width: 40, height: 40)
                                .overlay {
                                    Circle()
                                        .fill(.white)
                                        .frame(width: 12, height: 12)
                                }
                            Text(value.title)
                                .font(.subheadline)
                        }
                        .frame(maxWidth: .infinity, minHeight: 94)
                        .background(
                            selection.wrappedValue == value
                                ? volatilityColor(value).opacity(0.28)
                                : AppTheme.surface
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay {
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(
                                    selection.wrappedValue == value
                                        ? volatilityColor(value)
                                        : .white.opacity(0.08)
                                )
                        }
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                }
            }
        }
    }

    private func settingsTextField(title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).foregroundStyle(AppTheme.secondaryText)
            TextField(title, text: text, axis: .vertical)
                .lineLimit(2...5)
                .padding()
                .background(AppTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding()
            .background(AppTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(.white.opacity(0.08))
            }
    }

    private func spreadStrip(title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).font(.subheadline.monospaced())
        }
        .font(.caption)
        .padding()
        .background(AppTheme.primaryGradient.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppTheme.purple.opacity(0.35))
        }
    }

    private func infoStrip(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(AppTheme.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(AppTheme.primaryGradient.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func multiplier(_ value: Double?) -> String {
        guard let value else { return "—" }
        return value.formatted(.number.precision(.fractionLength(0...2))) + "x"
    }

    private func volatilityColor(_ value: Volatility) -> Color {
        switch value {
        case .low: AppTheme.green
        case .medium: .orange
        case .high: .red
        }
    }
}

struct OptionalDoubleField: View {
    let title: String
    @Binding var value: Double?

    var body: some View {
        TextField(title, value: $value, format: .number.precision(.fractionLength(0...2)))
            .keyboardType(.decimalPad)
            .padding()
            .background(AppTheme.elevated)
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct OptionalIntField: View {
    let title: String
    @Binding var value: Int?

    var body: some View {
        TextField(title, value: $value, format: .number)
            .keyboardType(.numberPad)
            .padding()
            .background(AppTheme.elevated)
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct GameDetailView: View {
    @Environment(AppStore.self) private var store
    let gameID: UUID
    @State private var showEditor = false
    @State private var showSetup = false

    var body: some View {
        ZStack {
            AppBackground()
            if let game = store.game(withID: gameID) {
                ScrollView {
                    VStack(spacing: 20) {
                        GameCover(game: game)
                            .frame(height: 250)
                            .clipShape(RoundedRectangle(cornerRadius: 24))

                        VStack(alignment: .leading, spacing: 10) {
                            Label(game.category.title, systemImage: game.category.symbol)
                                .foregroundStyle(AppTheme.categoryColor(game.category))
                            if !game.gameDescription.isEmpty {
                                Text(game.gameDescription)
                                    .foregroundStyle(AppTheme.secondaryText)
                            }
                            if let url = URL(string: game.link), !game.link.isEmpty {
                                Link("Open Game Link", destination: url)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Button("Start Session") {
                            showSetup = true
                        }
                        .buttonStyle(GradientButtonStyle())
                        .disabled(store.activeSession != nil)

                        if store.activeSession != nil {
                            Text("Finish the active session before starting another one.")
                                .font(.footnote)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    .padding()
                }
                .navigationTitle(game.name)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Edit") { showEditor = true }
                    }
                }
                .sheet(isPresented: $showEditor) {
                    NavigationStack { GameEditorView(game: game) }
                }
                .sheet(isPresented: $showSetup) {
                    SessionSetupView(game: game)
                }
            } else {
                ContentUnavailableView("Game Not Found", systemImage: "questionmark.folder")
            }
        }
    }
}

struct SessionSetupView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store
    let game: GameProfile
    @State private var bankroll: Double
    @State private var takeProfit: Double
    @State private var stopLoss: Double
    @State private var duration: Int
    @State private var showSession = false

    init(game: GameProfile) {
        self.game = game
        _bankroll = State(initialValue: game.sessionDefaults.startingBankroll ?? 500)
        _takeProfit = State(initialValue: game.sessionDefaults.takeProfit ?? 100)
        _stopLoss = State(initialValue: game.sessionDefaults.stopLoss ?? 50)
        _duration = State(initialValue: game.sessionDefaults.durationMinutes ?? 60)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        Text("Set limits before you start. They can only be bypassed with an explicit confirmation.")
                            .foregroundStyle(AppTheme.secondaryText)

                        sessionLimitField(
                            title: "Starting Bankroll",
                            subtitle: "Balance available for this session",
                            value: $bankroll
                        )
                        sessionLimitField(
                            title: "Take Profit",
                            subtitle: "Pause when profit reaches this amount",
                            value: $takeProfit
                        )
                        sessionLimitField(
                            title: "Stop Loss",
                            subtitle: "Pause when losses reach this amount",
                            value: $stopLoss
                        )

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Session Timer")
                                .font(.headline)
                            Text("Maximum planned session duration")
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryText)
                            Stepper(
                                "\(duration) minutes",
                                value: $duration,
                                in: 5...240,
                                step: 5
                            )
                            .padding()
                            .background(AppTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }

                        Button("Start Session") {
                            store.startSession(
                                game: game,
                                bankroll: bankroll,
                                takeProfit: takeProfit,
                                stopLoss: stopLoss,
                                duration: duration
                            )
                            showSession = true
                        }
                        .buttonStyle(GradientButtonStyle())
                        .disabled(bankroll <= 0 || takeProfit <= 0 || stopLoss <= 0)
                    }
                    .padding(24)
                }
            }
            .navigationTitle("Session Setup")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .keyboardDismissToolbar()
            .onAppear {
                if game.sessionDefaults.startingBankroll == nil {
                    bankroll = store.settings.startingBankroll
                }
                if game.sessionDefaults.takeProfit == nil {
                    takeProfit = store.settings.takeProfit
                }
                if game.sessionDefaults.stopLoss == nil {
                    stopLoss = store.settings.stopLoss
                }
                if game.sessionDefaults.durationMinutes == nil {
                    duration = store.settings.sessionDurationMinutes
                }
            }
            .fullScreenCover(isPresented: $showSession, onDismiss: { dismiss() }) {
                LiveSessionView()
            }
        }
    }

    private func sessionLimitField(
        title: String,
        subtitle: String,
        value: Binding<Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            MoneyTextField(title: "$0", value: value)
                .font(.title3.monospaced())
        }
    }
}
