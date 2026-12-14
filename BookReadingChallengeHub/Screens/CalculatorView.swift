import SwiftUI

/// Full port of src/screens/CalculatorScreen.tsx — reading-finish planner.
struct CalculatorView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store
    @Environment(\.layout) private var layout

    @State private var deadline = ""
    @State private var saved = false
    @State private var showPlan = false
    @State private var custom = false
    @State private var visibleDays = 30
    @State private var didInit = false

    private var draft: CalculatorDraft { store.state.calculator }
    private var total: Int { Int(draft.total) ?? 0 }
    private var current: Int { Int(draft.current) ?? 0 }
    private var amount: Int { Int(draft.amount) ?? 0 }
    private var remaining: Int { total - current }

    private var valid: Bool {
        !draft.total.isEmpty && !draft.current.isEmpty && Int(draft.total) != nil && Int(draft.current) != nil
            && total > 0 && total <= 100_000 && current >= 0 && current <= total
    }
    private var amountValid: Bool { amount > 0 && amount <= 10_000 }
    private var invalid: Bool { !draft.total.isEmpty && !draft.current.isEmpty && !valid }
    private var plan: [PlanDayEntry] { readingPlan(total: total, current: current, mode: draft.mode, amount: amount) }

    private var presets: [Int] { draft.mode == .pages ? [10, 20, 30, 50] : [3, 7, 14, 30] }
    private var presetStrings: [String] { presets.map(String.init) }

    var body: some View {
        Screen {
            Header(title: "Reading Finish\nCalculator",
                   subtitle: "Plan your reading to the finish line.", pose: .calculator)
            BookPickerView()
            ReadingPlansView()

            Text(loc.t("Finish by date · YYYY-MM-DD (optional)")).folioLabel()
            FolioTextField(text: Binding(get: { deadline }, set: { newValue in
                deadline = newValue
                let days = daysUntil(newValue)
                if days > 0 { change { $0.mode = .days; $0.amount = String(days) } }
            }), placeholder: "2026-12-01", maxLength: 10)
            if !deadline.isEmpty && daysUntil(deadline) == 0 {
                Text(loc.t("Enter today or a future date in YYYY-MM-DD format.")).folioBody()
            }

            pagesRow
            if invalid {
                Text(loc.t("Enter 1–100,000 total pages and a current page between 0 and the total."))
                    .foregroundStyle(Color(hex: "#F397A9"))
            }

            if !valid {
                VStack(spacing: 16) {
                    Host(pose: .calculator, height: 300)
                    Text(loc.t("Enter your book’s total pages and current page to calculate your personalized reading plan."))
                        .folioBody().multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 30)
            } else {
                progressCard
                if remaining == 0 {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(loc.t("You reached the final page!")).folioHeading().foregroundStyle(theme.colors.gold)
                        Text(loc.t("Your book is complete. Ready for a new adventure?")).folioBody()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .folioCard()
                } else {
                    planControls
                }
                FolioButton(title: "New Calculation", variant: .subtle) {
                    change { $0.total = ""; $0.current = ""; $0.amount = "20"; $0.mode = .pages; $0.speed = 2 }
                    showPlan = false; custom = false; visibleDays = 30
                }
            }
        }
        .onAppear {
            guard !didInit else { return }
            didInit = true
            custom = !presetStrings.contains(draft.amount)
        }
        .onChange(of: store.state.currentBookId) { _, _ in saved = false }
        .onChange(of: store.state.calculator) { _, _ in saved = false }
    }

    // MARK: - Pieces

    private var pagesRow: some View {
        let editable = store.state.currentBookId == nil
        return adaptiveRow {
            field(label: "TOTAL PAGES", placeholder: "Total pages", editable: editable,
                  get: { draft.total }, set: { v in change { $0.total = v } })
            field(label: "CURRENT PAGE", placeholder: "Page now", editable: editable,
                  get: { draft.current }, set: { v in change { $0.current = v } })
        }
    }

    private func field(label: String, placeholder: String, editable: Bool,
                       get: @escaping () -> String, set: @escaping (String) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(loc.t(label)).folioLabel()
            FolioTextField(text: Binding(get: get, set: { set($0.filter(\.isNumber)) }),
                           placeholder: placeholder, keyboard: .numberPad, editable: editable, maxLength: 6)
        }
        .frame(maxWidth: .infinity)
    }

    private var progressCard: some View {
        let pct = Int(Double(current) / Double(total) * 100)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(pct)%").font(.system(size: 29, weight: .heavy)).foregroundStyle(theme.colors.gold)
                    Text(loc.t("complete")).folioLabel()
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(remaining)").folioHeading()
                    Text(loc.t("pages remaining")).folioLabel()
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 5).fill(theme.colors.border)
                    RoundedRectangle(cornerRadius: 5).fill(theme.colors.gold)
                        .frame(width: geo.size.width * CGFloat(current) / CGFloat(max(1, total)))
                }
            }
            .frame(height: 8)
            HStack {
                Text("\(loc.t("Page")) \(current)").folioLabel()
                Spacer()
                Text("\(loc.t("Page")) \(total)").folioLabel()
            }
            Text("📖 \(current) / \(total) \(loc.t("pages read"))").folioBody()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    @ViewBuilder private var planControls: some View {
        HStack(spacing: 8) {
            Chip(title: "Pages Per Day", selected: draft.mode == .pages) {
                change { $0.mode = .pages; $0.amount = "20" }; custom = false
            }
            Chip(title: "Finish In", selected: draft.mode == .days) {
                change { $0.mode = .days; $0.amount = "7" }; custom = false
            }
        }
        Text(loc.t(draft.mode == .pages ? "PAGES PER DAY" : "FINISH IN")).folioLabel()
        FlowRow {
            ForEach(presets, id: \.self) { value in
                Chip(title: "\(value)\(draft.mode == .days ? " days" : "")",
                     selected: !custom && amount == value) {
                    change { $0.amount = String(value) }; custom = false
                }
            }
            Chip(title: "Custom", selected: custom) { custom = true; change { $0.amount = "" } }
        }
        if custom {
            FolioTextField(text: Binding(get: { draft.amount },
                                         set: { v in change { $0.amount = v.filter(\.isNumber) } }),
                           placeholder: draft.mode == .pages ? "Pages per day" : "Number of days",
                           keyboard: .numberPad, maxLength: 5)
        }
        if !amountValid {
            Text(loc.t("Enter a value between 1 and 10,000.")).folioBody()
        } else {
            summaryCard
            speedCard
            FolioButton(title: showPlan ? "Hide Reading Plan" : "View \(plan.count)-Day Reading Plan",
                        variant: .secondary) { showPlan.toggle() }
            if store.state.currentBookId != nil {
                FolioButton(title: saved ? "Plan saved" : "Save plan to this book", variant: .secondary,
                            disabled: plan.isEmpty || (!deadline.isEmpty && daysUntil(deadline) == 0)) {
                    savePlan()
                }
            }
            if showPlan { planList }
        }
    }

    private var summaryCard: some View {
        let perDay = draft.mode == .days
            ? Int(ceil(Double(remaining) / Double(min(amount, remaining))))
            : min(amount, remaining)
        let hours = Double(remaining) * draft.speed / 60
        return VStack(alignment: .leading, spacing: 12) {
            adaptiveRow {
                VStack(spacing: 4) {
                    Text("\(perDay)").folioTitle(size: layout.titleSize).foregroundStyle(theme.colors.gold)
                    Text(loc.t("pages per day")).folioLabel()
                }
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(Color(hex: "#3B2B31"))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(spacing: 4) {
                    Text("\(plan.count)").folioTitle(size: layout.titleSize).foregroundStyle(Color(hex: "#D1A8F0"))
                    Text(loc.t("days to finish")).folioLabel()
                }
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(theme.colors.card)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            Text("\(loc.t("Pages remaining:")) \(remaining)").folioBody()
            Text("\(loc.t("Est. reading time: ~"))\(String(format: "%.1f", hours))h").folioBody()
            if draft.mode == .days && amount > remaining {
                Text("\(loc.t("At one page per day, you can finish in")) \(remaining) \(loc.t("days."))").folioBody()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard(background: theme.colors.raised)
    }

    private var speedCard: some View {
        let speeds: [(String, Double)] = [("Relaxed", 3), ("Average", 2), ("Fast", 1)]
        return VStack(alignment: .leading, spacing: 12) {
            Text(loc.t("READING SPEED (for time estimate)")).folioLabel()
            FlowRow {
                ForEach(speeds, id: \.0) { name, rate in
                    Chip(title: name, selected: draft.speed == rate) { change { $0.speed = rate } }
                }
            }
            Text(loc.t("Approximate estimate only — actual time varies by book complexity."))
                .font(.system(size: 11)).foregroundStyle(theme.colors.faint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private var planList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(plan.count)\(loc.t("-Day Reading Plan"))")
                .font(.system(size: 14, weight: .bold)).foregroundStyle(theme.colors.gold)
            ForEach(plan.prefix(visibleDays), id: \.day) { day in
                HStack(spacing: 10) {
                    Chip(title: "\(day.day)")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(loc.t("Day")) \(day.day)").foregroundStyle(theme.colors.text)
                        Text("\(loc.t("Pages")) \(day.from)–\(day.to)")
                            .font(.system(size: 12)).foregroundStyle(theme.colors.faint)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(day.pages) \(loc.t("pages"))").foregroundStyle(theme.colors.gold)
                }
                .padding(.vertical, 9)
                .overlay(alignment: .bottom) { Rectangle().fill(theme.colors.border).frame(height: 1) }
            }
            if visibleDays < plan.count {
                FolioButton(title: "Show More Days", variant: .secondary) { visibleDays += 30 }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    // MARK: - Helpers

    @ViewBuilder private func adaptiveRow<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if layout.singleColumn {
            VStack(spacing: 12) { content() }
        } else {
            HStack(alignment: .top, spacing: 12) { content() }
        }
    }

    private func change(_ transform: (inout CalculatorDraft) -> Void) {
        store.update { var s = $0; transform(&s.calculator); return s }
    }

    private func savePlan() {
        guard let bookId = store.state.currentBookId else { return }
        let captured = plan
        let dl = deadline.isEmpty ? nil : deadline
        store.update { value in
            var next = value
            next.plans[bookId] = ReadingPlan(created: ISO8601.string(), days: captured, done: [], deadline: dl)
            return next
        }
        saved = true
    }
}
