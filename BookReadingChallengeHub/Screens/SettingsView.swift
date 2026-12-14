import SwiftUI
import UserNotifications
import UniformTypeIdentifiers

/// Full port of src/screens/SettingsScreen.tsx — language/theme, daily goals,
/// notifications, JSON backup export/import, privacy, reset.
struct SettingsView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store
    @Environment(Navigator.self) private var nav
    @Environment(\.openURL) private var openURL

    @State private var json = ""
    @State private var message = ""
    @State private var time = ""
    @State private var goal = ""
    @State private var pages = ""
    @State private var interval = ""
    @State private var breakLength = ""
    @State private var didInit = false

    @State private var shareItem: ShareItem?
    @State private var showImporter = false
    @State private var confirmImport = false
    @State private var confirmDelete = false
    @State private var pendingImport: AppData?

    private var settings: Settings { store.state.settings }

    var body: some View {
        Screen {
            BackButton { nav.pop() }
            Text(loc.t("Settings")).folioTitle(size: 28)

            languageSection
            themeSection
            goalsCard
            notificationsCard
            backupCard
            privacyCard

            FolioButton(title: "Show onboarding again", variant: .secondary) {
                store.update { var s = $0; s.onboarded = false; return s }
                nav.replaceRoot(.onboarding)
            }
            FolioButton(title: "Delete all reading data", variant: .subtle) { confirmDelete = true }

            if !message.isEmpty {
                Text(loc.t(message)).folioBody().frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .onAppear(perform: bootstrap)
        .sheet(item: $shareItem) { ShareSheet(url: $0.url) }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            handleImportedFile(result)
        }
        .alert(loc.t("Replace saved data?"), isPresented: $confirmImport, presenting: pendingImport) { data in
            Button(loc.t("Cancel"), role: .cancel) {}
            Button(loc.t("Import")) { applyImport(data) }
        } message: { data in
            Text("\(data.books.count) \(loc.t("books")) · \(data.history.count) \(loc.t("activities")). \(loc.t("Export current data first if you need a copy."))")
        }
        .alert(loc.t("Delete all reading data?"), isPresented: $confirmDelete) {
            Button(loc.t("Cancel"), role: .cancel) {}
            Button(loc.t("Delete"), role: .destructive) { deleteAll() }
        } message: {
            Text(loc.t("This cannot be undone. Export a backup first if needed."))
        }
    }

    // MARK: - Sections

    private var languageSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(loc.t("Language")).folioHeading()
            FlowRow {
                ForEach(AppLanguage.allCases, id: \.self) { lang in
                    Chip(title: languageName(lang), selected: settings.language == lang) {
                        change { $0.language = lang }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var themeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(loc.t("Theme")).folioHeading()
            FlowRow {
                ForEach(AppTheme.allCases, id: \.self) { mode in
                    Chip(title: mode.rawValue, selected: settings.theme == mode) {
                        change { $0.theme = mode }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var goalsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(loc.t("Daily goals & breaks")).folioHeading()
            numberField("Minutes per day", $goal)
            numberField("Pages per day", $pages)
            numberField("Break reminder interval (minutes, 0 = off)", $interval)
            numberField("Break duration (minutes)", $breakLength)
            FolioButton(title: "Save goals") { saveGoals() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private var notificationsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(loc.t("Notifications")).folioHeading()
            Text(loc.t("Daily reminder · HH:MM")).folioLabel()
            FolioTextField(text: $time, placeholder: "20:00", maxLength: 5)
            FolioButton(title: "Save reminder time", variant: .secondary) { saveReminderTime() }

            toggleRow("Daily reminder", get: settings.reminderEnabled) { requestToggle(\.reminderEnabled, $0) }
            toggleRow("Timer completion notifications", get: settings.timerNotifications) { requestToggle(\.timerNotifications, $0) }
            toggleRow("Sound", get: settings.sound) { v in change { $0.sound = v } }
            toggleRow("Vibration", get: settings.vibration) { v in change { $0.vibration = v } }

            FolioButton(title: "System notification settings", variant: .secondary) {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private var backupCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(loc.t("Backup & restore")).folioHeading()
            Text(loc.t("Export JSON with the share sheet. To restore, paste a backup below. Import replaces existing data after validation; active timers are stopped."))
                .folioBody()
            FolioButton(title: "Export JSON") { exportJSON() }
            FolioButton(title: "Choose backup file", variant: .secondary) { showImporter = true }

            TextField(loc.t("Paste backup JSON"), text: $json, axis: .vertical)
                .font(.system(size: 14))
                .foregroundStyle(theme.colors.text)
                .lineLimit(5 ... 12)
                .padding(15)
                .frame(maxWidth: .infinity, minHeight: 100, alignment: .topLeading)
                .background(theme.colors.card)
                .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(theme.colors.border, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 13))

            FolioButton(title: "Validate import", variant: .secondary,
                        disabled: json.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                validateImport()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private var privacyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(loc.t("Privacy")).folioHeading()
            Text(loc.t("Books, notes, reading activity and settings are stored on this device. No analytics, advertising or cloud sync is enabled. Catalog searches and cover requests connect to Open Library. Notifications are scheduled locally. Export only shares data through an app you choose."))
                .folioBody()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    // MARK: - Pieces

    private func numberField(_ label: String, _ binding: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loc.t(label)).folioLabel()
            FolioTextField(text: Binding(get: { binding.wrappedValue },
                                         set: { binding.wrappedValue = $0.filter(\.isNumber) }),
                           placeholder: label, keyboard: .numberPad, maxLength: 4)
        }
    }

    private func toggleRow(_ label: String, get: Bool, set: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { get }, set: set)) {
            Text(loc.t(label)).folioBody()
        }
        .tint(theme.colors.gold)
    }

    // MARK: - Logic

    private func bootstrap() {
        guard !didInit else { return }
        didInit = true
        time = settings.reminderTime
        goal = String(settings.dailyMinutes)
        pages = String(settings.dailyPages)
        interval = String(settings.breakEvery)
        breakLength = String(settings.breakMinutes)
    }

    private func change(_ transform: (inout Settings) -> Void) {
        store.update { var s = $0; transform(&s.settings); return s }
    }

    private func languageName(_ lang: AppLanguage) -> String {
        switch lang {
        case .en: return "English"
        case .uk: return "Українська"
        case .ru: return "Русский"
        }
    }

    private func saveGoals() {
        let values = [goal, pages, interval, breakLength].map { Int($0) }
        guard let m = values[0], let p = values[1], let iv = values[2], let bl = values[3],
              m >= 1, m <= 1440, p >= 0, p <= 100_000, iv >= 0, iv <= 120, bl >= 1, bl <= 30 else {
            message = "Check goals: 1–1440 minutes, 0–100000 pages; breaks every 0–120 minutes for 1–30 minutes."
            return
        }
        change { $0.dailyMinutes = m; $0.dailyPages = p; $0.breakEvery = iv; $0.breakMinutes = bl }
        message = "Saved"
    }

    private func saveReminderTime() {
        guard time.range(of: "^([01]\\d|2[0-3]):[0-5]\\d$", options: .regularExpression) != nil else {
            message = "Use HH:MM, for example 20:00"
            return
        }
        change { $0.reminderTime = time }
        message = "Saved"
    }

    /// Notification toggles: request authorization before enabling.
    private func requestToggle(_ key: WritableKeyPath<Settings, Bool>, _ value: Bool) {
        if !value {
            change { $0[keyPath: key] = false }
            return
        }
        Task { @MainActor in
            do {
                try await NotificationService.requestAuthorization()
                change { $0[keyPath: key] = true }
            } catch {
                message = "Enable notifications for this app in system settings."
            }
        }
    }

    private func exportJSON() {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(store.state)
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("folio-backup.json")
            try data.write(to: url, options: .atomic)
            shareItem = ShareItem(url: url)
        } catch {
            message = "Could not export data. Please try again."
        }
    }

    private func handleImportedFile(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            if let text = try? String(contentsOf: url, encoding: .utf8) {
                json = text
                message = "Backup loaded. Validate it before importing."
            } else {
                message = "Could not open backup file."
            }
        case .failure:
            message = "Could not open backup file."
        }
    }

    private func validateImport() {
        let trimmed = json.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8),
              let next = try? migrate(data) else {
            message = "Invalid or unsupported backup. Existing data was not changed."
            return
        }
        pendingImport = next
        confirmImport = true
    }

    private func applyImport(_ data: AppData) {
        guard let encoded = try? JSONEncoder().encode(data) else {
            message = "Invalid or unsupported backup. Existing data was not changed."
            return
        }
        do {
            NotificationService.cancelAll()
            try store.restore(encoded)
            store.update { var s = $0; s.timers = [:]; return s }   // stop active timers
            json = ""
            message = "Backup restored"
        } catch {
            message = "Invalid or unsupported backup. Existing data was not changed."
        }
        pendingImport = nil
    }

    private func deleteAll() {
        NotificationService.cancelAll()
        store.update { _ in AppData.defaults() }
        message = "Saved"
    }
}
