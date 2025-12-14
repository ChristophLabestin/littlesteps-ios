import SwiftUI
import Combine

enum MainTab: String, CaseIterable, Identifiable {
    case dashboard, log, timeline, insights, profile
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dashboard: return "square.grid.2x2.fill"
        case .log: return "pencil.and.list.clipboard"
        case .timeline: return "calendar.badge.clock"
        case .insights: return "chart.bar.fill"
        case .profile: return "person.fill"
        }
    }

    var title: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .log: return "Log"
        case .timeline: return "Timeline"
        case .insights: return "Insights"
        case .profile: return "Profile"
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    @State private var selectedTab: MainTab = .dashboard

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                switch selectedTab {
                case .dashboard:
                    if #available(iOS 16.0, *) {
                        DashboardView()
                    } else {
                        Text("Dashboard requires iOS 16").foregroundColor(.white)
                    }
                case .log:
                    LogView()
                case .timeline:
                    TimelineView()
                case .insights:
                    InsightsView()
                case .profile:
                    ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            BottomNavBar(selected: $selectedTab)
                .padding(.bottom, 6)
        }
        .background(Color.clear)
        .task {
            await appViewModel.reloadEvents()
        }
    }
}

struct BottomNavBar: View {
    @Binding var selected: MainTab

    var body: some View {
        HStack {
            ForEach(MainTab.allCases) { tab in
                Button {
                    withAnimation(.easeInOut) { selected = tab }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 18, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundColor(selected == tab ? AppColors.primary : AppColors.muted)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(selected == tab ? AppColors.primary.opacity(0.08) : Color.clear)
                    )
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(AppColors.surfaceLight.opacity(0.98))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(AppColors.outline, lineWidth: 1)
                )
        )
    }
}

@available(iOS 16.0, *)
struct DashboardView: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    @StateObject private var weatherProvider = WeatherProvider()

    private var lastEvent: CareEvent? {
        appViewModel.events.sorted { $0.startedAt > $1.startedAt }.first
    }

    private var recentStats: [CareEventType: Int] {
        Dictionary(grouping: appViewModel.events.prefix(12), by: \.type).mapValues { $0.count }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                topBar
                if let lastEvent {
                    LastEventCard(event: lastEvent)
                }
                statsSection
                clothingSection
                disclaimer
            }
            .padding(.vertical, 12)
        }
        .task {
            weatherProvider.requestWeather()
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(AppColors.surfaceLight).frame(width: 54, height: 54)
                Text("👶")
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Good Morning")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.muted)
                Text("\(appViewModel.profile?.displayName ?? "Sarah") & \(appViewModel.baby?.name ?? "Leo")")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
            }
            Spacer()
            Button {
                Task { await appViewModel.reloadEvents() }
            } label: {
                Image(systemName: "gear")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .padding(12)
                    .background(AppColors.surfaceLight)
                    .clipShape(Circle())
            }
        }
    }

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Last 24 Hours")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text("live sync")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.primary)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                SummaryCard(
                    title: "Total Sleep",
                    value: "14h 20m",
                    subtitle: "+10% vs yesterday",
                    icon: "moon.fill",
                    colors: [AppColors.primary.opacity(0.8), Color.blue.opacity(0.6)],
                    progress: 0.75,
                    emphasized: true
                )
                FeedCard(value: recentStats[.feed] ?? 6, totalMl: 850)
                DiaperCard(total: recentStats[.diaper] ?? 7, wet: 5, dirty: 2)
            }
        }
    }

    private func totalMinutes(for type: CareEventType) -> Int {
        appViewModel.events.filter { $0.type == type }
            .compactMap { $0.durationMinutes }
            .reduce(0, +)
    }

    private var clothingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Clothing Guide")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        Image(systemName: weatherProvider.snapshot?.symbolName ?? "sun.max.fill")
                            .foregroundColor(AppColors.accent)
                        Text("\(weatherProvider.snapshot?.temperatureC ?? 22)°C")
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    Text(weatherProvider.snapshot?.description ?? "Mild & Sunny")
                        .foregroundColor(AppColors.muted)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                    VStack(alignment: .leading, spacing: 6) {
                        Text("SUGGESTION")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(AppColors.primary)
                        Text(clothingSuggestion(temp: weatherProvider.snapshot?.temperatureC))
                            .foregroundColor(.white)
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let weatherError = weatherProvider.errorMessage {
                        Text(weatherError)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(.red.opacity(0.8))
                    }
                }
                Spacer()
                ZStack {
                    Circle()
                        .fill(AppColors.surfaceLight)
                        .frame(width: 110, height: 110)
                        .overlay(
                            Image(systemName: "hanger")
                                .font(.system(size: 38, weight: .bold))
                                .foregroundColor(AppColors.muted)
                        )
                    Circle()
                        .fill(AppColors.primary)
                        .frame(width: 28, height: 28)
                        .overlay(Image(systemName: "checkmark").foregroundColor(.white))
                        .offset(x: 38, y: 36)
                }
            }
            .padding()
            .background(AppColors.surface)
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(AppColors.outline, lineWidth: 1.2))
            .cornerRadius(26)
        }
    }

    private var disclaimer: some View {
        Text("Disclaimer: LittleSteps provides tracking and general suggestions only. This information is not a substitute for professional medical advice, diagnosis, or treatment.")
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundColor(AppColors.muted)
            .padding()
            .background(AppColors.surfaceLight)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColors.outline, lineWidth: 1))
            .cornerRadius(16)
    }

    private func clothingSuggestion(temp: Int?) -> String {
        guard let temp else { return "Enable location to get the best recommendation." }
        switch temp {
        case ..<8:
            return "Warm layers, hat, mittens, and a cozy onesie."
        case 8..<16:
            return "Long sleeve onesie + pants, light jacket on hand."
        case 16..<23:
            return "Long sleeve onesie + light pants. Keep a light blanket handy."
        case 23..<30:
            return "Short sleeve onesie, breathable layers, sun hat."
        default:
            return "Very warm—go lightweight, keep hydration close."
        }
    }
}

struct LastEventCard: View {
    var event: CareEvent
    private var relativeFormatter: RelativeDateTimeFormatter {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }

    var body: some View {
        HStack {
            Circle()
                .fill(AppColors.surfaceLight)
                .frame(width: 70, height: 70)
                .overlay(Image(systemName: event.type.icon).font(.system(size: 28)).foregroundColor(AppColors.primary))
            VStack(alignment: .leading, spacing: 6) {
                Text("LAST EVENT")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                Text(event.type.label)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text(relativeFormatter.localizedString(for: event.startedAt, relativeTo: Date()))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(AppColors.primary)
            }
            Spacer()
            Button {
                // future log tap
            } label: {
                Text("Log")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .padding(.vertical, 12)
                    .padding(.horizontal, 24)
                    .background(AppColors.accent)
                    .foregroundColor(.black)
                    .clipShape(Capsule())
            }
        }
        .padding()
        .background(AppColors.surface)
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(AppColors.outline, lineWidth: 1.2))
        .cornerRadius(26)
    }
}

struct SummaryCard: View {
    var title: String
    var value: String
    var subtitle: String
    var icon: String
    var colors: [Color]
    var progress: Double? = nil
    var emphasized: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundColor(.white)
                Text(title)
                    .foregroundColor(.white.opacity(0.82))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            Text(value)
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                Text(subtitle)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.7))
            if let progress {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.2), lineWidth: 10)
                        .frame(width: 66, height: 66)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(AppColors.accent, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .frame(width: 66, height: 66)
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding()
        .background(
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .overlay(RoundedRectangle(cornerRadius: emphasized ? 26 : 18).stroke(AppColors.outline, lineWidth: 1.2))
        .cornerRadius(emphasized ? 26 : 18)
    }
}

struct FeedCard: View {
    var value: Int
    var totalMl: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "cup.and.saucer.fill")
                    .foregroundColor(AppColors.accent)
                Text("Feeds")
                    .foregroundColor(.white)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            Text("\(value)")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("bottles")
                .foregroundColor(AppColors.muted)
            Text("Total: \(totalMl)ml")
                .foregroundColor(AppColors.muted)
                .font(.system(size: 13, weight: .medium, design: .rounded))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(AppColors.surface)
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(AppColors.outline, lineWidth: 1.2))
        .cornerRadius(22)
    }
}

struct DiaperCard: View {
    var total: Int
    var wet: Int
    var dirty: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "figure.child.circle")
                    .foregroundColor(AppColors.primary)
                Text("Diapers")
                    .foregroundColor(.white)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            Text("\(total)")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("total")
                .foregroundColor(AppColors.muted)
            HStack(spacing: 8) {
                TagPill(text: "\(wet)W", background: AppColors.primary.opacity(0.15), foreground: AppColors.primary)
                TagPill(text: "\(dirty)D", background: AppColors.accent.opacity(0.2), foreground: Color.yellow)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(AppColors.surface)
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(AppColors.outline, lineWidth: 1.2))
        .cornerRadius(22)
    }
}

struct TagPill: View {
    var text: String
    var background: Color
    var foreground: Color

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(background)
            .foregroundColor(foreground)
            .clipShape(Capsule())
    }
}

struct RecentActivityRow: View {
    var event: CareEvent
    private var formatter: DateFormatter {
        let df = DateFormatter()
        df.dateFormat = "h:mm a"
        return df
    }
    private var relativeFormatter: RelativeDateTimeFormatter {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .short
        return f
    }

    var body: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(AppColors.surfaceLight)
                .frame(width: 46, height: 46)
                .overlay(Image(systemName: event.type.icon).foregroundColor(AppColors.primary))
            VStack(alignment: .leading, spacing: 4) {
                Text(event.type.label)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(event.notes ?? "Wet + Dirty")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.muted)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(relativeFormatter.localizedString(for: event.startedAt, relativeTo: Date()))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(formatter.string(from: event.startedAt))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.muted)
            }
        }
        .padding(14)
        .background(AppColors.surface)
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(AppColors.outline, lineWidth: 1.2))
        .cornerRadius(22)
    }
}

struct LogView: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    @State private var activeType: CareEventType?

    struct LogOption: Identifiable {
        let id = UUID()
        let type: CareEventType
        let title: String
        let subtitle: String
        let color: Color
        let iconBackground: Color
    }

    private var options: [LogOption] = [
        .init(type: .sleep, title: "Sleep", subtitle: "Timer / Manual", color: Color(hex: "#5777F3"), iconBackground: Color(hex: "#0F1932")),
        .init(type: .feed, title: "Feeding", subtitle: "Bottle / Nursing", color: Color(hex: "#F2A100"), iconBackground: Color(hex: "#2A1B0A")),
        .init(type: .diaper, title: "Diaper", subtitle: "Wet / Dirty", color: Color(hex: "#3D77E6"), iconBackground: Color(hex: "#0E1B33")),
        .init(type: .pumping, title: "Pumping", subtitle: "Volume", color: Color(hex: "#E0A600"), iconBackground: Color(hex: "#2A1B0A")),
        .init(type: .meds, title: "Meds", subtitle: "", color: Color(hex: "#D24F69"), iconBackground: Color(hex: "#2E1520")),
        .init(type: .temp, title: "Temp", subtitle: "", color: Color(hex: "#F6B027"), iconBackground: Color(hex: "#2B1A0D")),
        .init(type: .activity, title: "Activity", subtitle: "", color: Color(hex: "#4E7AF5"), iconBackground: Color(hex: "#102443")),
        .init(type: .note, title: "Note", subtitle: "", color: Color(hex: "#8FA0B8"), iconBackground: Color(hex: "#1A2231"))
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Button(action: {}) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .padding(12)
                            .background(AppColors.surfaceLight)
                            .clipShape(Circle())
                    }
                    Spacer()
                    Text("Log Event")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: {}) {
                        Image(systemName: "gear")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .padding(12)
                            .background(AppColors.surfaceLight)
                            .clipShape(Circle())
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("What would you like")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("to log now?")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundColor(AppColors.primary)
                }
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    ForEach(options) { option in
                        LogActionCard(option: option) {
                            activeType = option.type
                        }
                    }
                }
                recentActivity
                if let error = appViewModel.errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .font(.footnote)
                }
            }
            .padding(.vertical, 12)
        }
        .sheet(item: $activeType) { type in
            LogEventSheet(type: type)
                .environmentObject(appViewModel)
        }
    }

    private var recentActivity: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recent Activity")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Button(action: {}) {
                    Text("View All")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(AppColors.primary)
                }
            }
            VStack(spacing: 10) {
                ForEach(appViewModel.events.prefix(4)) { event in
                    RecentActivityRow(event: event)
                }
            }
        }
    }
}

struct LogActionCard: View {
    var option: LogView.LogOption
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Circle()
                        .fill(option.iconBackground)
                        .frame(width: 42, height: 42)
                        .overlay(
                            Image(systemName: option.type.icon)
                                .foregroundColor(option.color)
                                .font(.system(size: 20, weight: .bold))
                        )
                    Spacer()
                    Image(systemName: "plus.circle")
                        .foregroundColor(AppColors.muted)
                }
                Text(option.title)
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(option.subtitle)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .frame(height: 170)
            .background(AppColors.surface)
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(AppColors.outline, lineWidth: 1.2))
            .cornerRadius(26)
        }
    }
}

struct LogEventSheet: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    let type: CareEventType
    @State private var amount: String = ""
    @State private var duration: String = ""
    @State private var notes: String = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if type == .sleep {
            SleepLogSheet(dismiss: dismiss)
                .environmentObject(appViewModel)
        } else if type == .feed {
            FeedingLogSheet(dismiss: dismiss)
                .environmentObject(appViewModel)
        } else {
            DefaultLogSheet(type: type, amount: $amount, duration: $duration, notes: $notes, onSave: saveDefault)
        }
    }

    private func saveDefault() async {
        await appViewModel.logEvent(
            type: type,
            durationMinutes: Int(duration),
            amount: Int(amount),
            notes: notes.isEmpty ? nil : notes
        )
        dismiss()
    }
}

struct DefaultLogSheet: View {
    let type: CareEventType
    @Binding var amount: String
    @Binding var duration: String
    @Binding var notes: String
    var onSave: () async -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    if type == .feed || type == .diaper || type == .growth {
                        TextField("Amount (ml)", text: $amount)
                            .keyboardType(.numberPad)
                    }
                    if type == .sleep || type == .growth {
                        TextField("Duration (minutes)", text: $duration)
                            .keyboardType(.numberPad)
                    }
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3, reservesSpace: true)
                }
                Section {
                    Button {
                        Task { await onSave() }
                    } label: {
                        Text("Save \(type.label)")
                            .fontWeight(.bold)
                    }
                }
            }
            .navigationTitle("Log \(type.label)")
            .scrollContentBackground(.hidden)
            .background(AppColors.background)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
            .preferredColorScheme(.dark)
    }
}

// MARK: - Sleep Log Sheet

struct FeedingLogSheet: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    let dismiss: DismissAction

    @State private var feedingType: FeedingType = .breast
    @State private var side: String = "Both Sides"
    @State private var startTime = Date()
    @State private var notes: String = ""
    @State private var showingTimePicker = false
    @State private var feedTimerStart: Date = Date()
    @State private var feedTimerRunning: Bool = false
    @State private var feedNow: Date = Date()
    @State private var feedPausedSeconds: Int = 0
    @State private var lastLeftUsed: Date?
    @State private var lastRightUsed: Date?
    @State private var useManualDuration: Bool = false
    @State private var manualHours: Int = 0
    @State private var manualMinutes: Int = 0
    @State private var bottleCount: Int = 1
    @State private var bottleMl: Int = 120
    private let feedTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var feedElapsedSeconds: Int {
        let diff = Int(feedNow.timeIntervalSince(feedTimerStart))
        return max(diff, 0)
    }

    private var feedTimerText: String {
        let hours = feedElapsedSeconds / 3600
        let minutes = (feedElapsedSeconds % 3600) / 60
        let seconds = feedElapsedSeconds % 60
        if hours > 0 {
            return String(format: "%02dh %02dm %02ds", hours, minutes, seconds)
        }
        return String(format: "%02dm %02ds", minutes, seconds)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                header
                sectionTitle("Feeding Type")
                feedingTabs
                sectionTitle("Details")
                if feedingType == .breast {
                    sideCards
                    sideSelector
                } else if feedingType == .bottle {
                    bottleInputs
                }
                sectionTitle("Time")
                timeCard
                sectionTitle("Note")
                notesField
                PrimaryButton(title: "Save Entry", background: AppColors.accent, foreground: .black) {
                    Task { await save() }
                }
            }
            .padding(20)
        }
        .background(AppColors.background)
        .onReceive(feedTimer) { output in
            if feedTimerRunning {
                feedNow = output
            }
        }
        .task {
            await appViewModel.reloadEvents()
            hydrateLastSides()
        }
    }

    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(12)
                    .background(AppColors.surfaceLight)
                    .clipShape(Circle())
            }
            Spacer()
            Text("Log Feeding")
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            Spacer()
            Spacer().frame(width: 44)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 22, weight: .heavy, design: .rounded))
            .foregroundColor(.white)
    }

    private var feedingTabs: some View {
        HStack(spacing: 0) {
            ForEach(FeedingType.allCases, id: \.self) { type in
                Button {
                    feedingType = type
                    side = "Both Sides"
                } label: {
                    Text(type.rawValue)
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundColor(feedingType == type ? .white : AppColors.muted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(feedingType == type ? AppColors.primary : Color.clear)
                }
            }
        }
            .background(AppColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppColors.outline, lineWidth: 1.2))
    }

    private var sideSelector: some View {
        HStack {
            Button {
                side = "Both Sides"
            } label: {
                Text("Both Sides")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(side == "Both Sides" ? AppColors.surfaceLight : AppColors.surface)
                    .foregroundColor(.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(side == "Both Sides" ? AppColors.primary : AppColors.outline, lineWidth: 1.2)
                    )
                    .cornerRadius(16)
            }
        }
    }

    private var sideCards: some View {
        HStack(spacing: 16) {
            FeedingSideCard(title: "Left Side", subtitle: lastUsedText(lastLeftUsed), icon: "arrow.left", isActive: side == "Left Side") {
                side = "Left Side"
            }
            FeedingSideCard(title: "Right Side", subtitle: lastUsedText(lastRightUsed), icon: "arrow.right", isActive: side == "Right Side") {
                side = "Right Side"
            }
        }
    }

    private var timeCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text(feedTimerText)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Button(action: resetFeedTimer) {
                    Image(systemName: "arrow.counterclockwise")
                        .padding(10)
                        .background(AppColors.surfaceLight)
                        .foregroundColor(.white)
                        .clipShape(Circle())
                }
                Button(action: toggleFeedTimer) {
                    Image(systemName: feedTimerRunning ? "pause.fill" : "play.fill")
                        .padding(10)
                        .background(AppColors.surfaceLight)
                        .foregroundColor(.white)
                        .clipShape(Circle())
                }
            }
            Toggle(isOn: $useManualDuration) {
                Text("Manual Duration")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
            }
            .toggleStyle(SwitchToggleStyle(tint: AppColors.primary))
            if useManualDuration {
                HStack(spacing: 12) {
                    ManualStepper(title: "Hours", value: $manualHours, range: 0...12)
                    ManualStepper(title: "Minutes", value: $manualMinutes, range: 0...59)
                }
            }
            Divider().background(AppColors.outline)
            HStack(spacing: 12) {
                Circle()
                    .fill(Color(hex: "#D27A1E"))
                    .frame(width: 42, height: 42)
                    .overlay(Image(systemName: "clock.fill").foregroundColor(.white))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Start Time")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.85))
                    Text(timeString(date: startTime))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                Spacer()
                Button(action: { showingTimePicker = true }) {
                    Image(systemName: "pencil")
                        .foregroundColor(.white)
                }
            }
        }
        .padding()
        .background(AppColors.surface)
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(AppColors.outline, lineWidth: 1.2))
        .cornerRadius(22)
        .sheet(isPresented: $showingTimePicker) {
            VStack {
                DatePicker("Start", selection: $startTime, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                PrimaryButton(title: "Done", background: AppColors.accent, foreground: .black) {
                    showingTimePicker = false
                }
                .padding()
            }
            .padding()
            .background(AppColors.background)
            .presentationDetents([.medium])
            .preferredColorScheme(.dark)
        }
    }

    private var notesField: some View {
        TextField("Baby was a bit fussy...", text: $notes, axis: .vertical)
            .lineLimit(3, reservesSpace: true)
            .padding()
            .frame(minHeight: 120, alignment: .topLeading)
            .background(AppColors.surface)
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(AppColors.outline, lineWidth: 1.2))
            .cornerRadius(22)
    }

    private func timeString(date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func lastUsedText(_ date: Date?) -> String {
        guard let date else { return "Last: —" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        let relative = formatter.localizedString(for: date, relativeTo: Date())
        return "Last: \(relative)"
    }

    private func hydrateLastSides() {
        let feedEvents = appViewModel.events.filter { $0.type == .feed }
        if let left = feedEvents.first(where: { $0.side == "left" || $0.side == "both" }) {
            lastLeftUsed = left.startedAt
        }
        if let right = feedEvents.first(where: { $0.side == "right" || $0.side == "both" }) {
            lastRightUsed = right.startedAt
        }
    }

    private func sideKey() -> String {
        switch side {
        case "Left Side": return "left"
        case "Right Side": return "right"
        default: return "both"
        }
    }

    private var bottleInputs: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Amount")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
            HStack(spacing: 12) {
                ManualStepper(title: "Bottles", value: $bottleCount, range: 1...8)
                ManualStepper(title: "ml", value: $bottleMl, range: 30...2000)
            }
        }
    }

    private func toggleFeedTimer() {
        if feedTimerRunning {
            feedPausedSeconds = feedElapsedSeconds
            feedTimerRunning = false
        } else {
            feedTimerStart = Date().addingTimeInterval(-TimeInterval(feedElapsedSeconds))
            feedNow = Date()
            feedTimerRunning = true
        }
    }

    private func resetFeedTimer() {
        feedTimerStart = Date()
        feedPausedSeconds = 0
        feedNow = Date()
        feedTimerRunning = false
    }

    private func save() async {
        let durationMinutes = useManualDuration ? max(1, manualHours * 60 + manualMinutes) : (feedTimerRunning ? feedElapsedSeconds / 60 : nil)
        let bottleDetails: String? = feedingType == .bottle ? "Bottle: \(bottleCount)x, \(bottleMl)ml" : nil
        let combinedNotes: String? = {
            switch (notes.isEmpty, bottleDetails) {
            case (true, nil): return nil
            case (false, nil): return notes
            case (true, .some(let d)): return d
            case (false, .some(let d)): return "\(notes)\n\(d)"
            }
        }()
        let amountValue: Int? = feedingType == .bottle ? bottleMl : nil
        await appViewModel.logEvent(
            type: .feed,
            durationMinutes: durationMinutes,
            amount: amountValue,
            notes: combinedNotes,
            startedAt: startTime,
            side: feedingType == .breast ? sideKey() : nil
        )
        if feedingType == .breast {
            if side == "Left Side" || side == "Both Sides" {
                lastLeftUsed = startTime
            }
            if side == "Right Side" || side == "Both Sides" {
                lastRightUsed = startTime
            }
        }
        dismiss()
    }
}

private struct FeedingSideCard: View {
    var title: String
    var subtitle: String
    var icon: String
    var isActive: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .center, spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .center)
                Text(title)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.muted)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .frame(height: 170)
            .background(isActive ? AppColors.surfaceLight : AppColors.surface)
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(isActive ? AppColors.primary : AppColors.outline, lineWidth: 2))
            .cornerRadius(26)
        }
    }
}

private enum SleepMode: String {
    case timer = "Timer"
    case manual = "Manual Log"
}

private enum FeedingType: String, CaseIterable {
    case breast = "Breast"
    case bottle = "Bottle"
    case solid = "Solid"
}

struct SleepLogSheet: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    let dismiss: DismissAction

    @State private var mode: SleepMode = .timer
    @State private var timerStart: Date = Date()
    @State private var isRunning: Bool = false
    @State private var now: Date = Date()
    @State private var manualHours: Int = 0
    @State private var manualMinutes: Int = 0
    @State private var manualSeconds: Int = 0
    @State private var sleepType: String = "Nap"
    @State private var notes: String = ""

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var elapsedSeconds: Int {
        if mode == .timer {
            let diff = Int(now.timeIntervalSince(timerStart))
            return max(diff, 0)
        } else {
            return manualHours * 3600 + manualMinutes * 60 + manualSeconds
        }
    }

    private var formattedParts: (String, String, String) {
        let hours = elapsedSeconds / 3600
        let minutes = (elapsedSeconds % 3600) / 60
        let seconds = elapsedSeconds % 60
        return (String(format: "%02d", hours), String(format: "%02d", minutes), String(format: "%02d", seconds))
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                header
                modeSelector
                timerDisplay
                stopOrStartButton
                if mode == .timer {
                    Text("Started at \(startTimeString())")
                        .foregroundColor(AppColors.muted)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                } else {
                    manualDurationControls
                }
                Divider().background(AppColors.outline)
                sleepTypePicker
                notesField
                PrimaryButton(title: "Save Entry", background: AppColors.accent, foreground: .black) {
                    Task { await saveSleep() }
                }
            }
            .padding(20)
        }
        .background(AppColors.background)
        .onReceive(timer) { output in
            if isRunning && mode == .timer {
                now = output
            }
        }
    }

    private var header: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(12)
                    .background(AppColors.surfaceLight)
                    .clipShape(Circle())
            }
            Spacer()
            Text("Log Sleep")
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            Spacer()
            Button(action: {}) {
                Image(systemName: "gear")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .padding(12)
                    .background(AppColors.surfaceLight)
                    .clipShape(Circle())
            }
        }
    }

    private var modeSelector: some View {
        HStack(spacing: 0) {
            modeButton(.timer)
            modeButton(.manual)
        }
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppColors.outline, lineWidth: 1.2))
    }

    private func modeButton(_ value: SleepMode) -> some View {
        Button {
            withAnimation {
                mode = value
                if mode == .manual {
                    isRunning = false
                } else {
                    timerStart = Date()
                    now = Date()
                    isRunning = false
                }
            }
        } label: {
            Text(value.rawValue)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(mode == value ? .white : AppColors.muted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    Group {
                        if mode == value {
                            AppColors.primary
                        } else {
                            Color.clear
                        }
                    }
                )
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var timerDisplay: some View {
        let parts = formattedParts
        return HStack(spacing: 12) {
            TimeBlock(value: parts.0, label: "HOURS")
            colon
            TimeBlock(value: parts.1, label: "MINUTES", highlighted: true)
            colon
            TimeBlock(value: parts.2, label: "SECONDS")
        }
    }

    private var colon: some View {
        Text(":")
            .font(.system(size: 32, weight: .bold, design: .rounded))
            .foregroundColor(AppColors.muted)
    }

    private var stopOrStartButton: some View {
        Button {
            if mode == .timer {
                isRunning.toggle()
                if isRunning {
                    timerStart = Date().addingTimeInterval(-TimeInterval(elapsedSeconds))
                }
            }
        } label: {
            HStack(spacing: 14) {
                Button {
                    if mode == .timer {
                        isRunning.toggle()
                        if isRunning {
                            timerStart = Date().addingTimeInterval(-TimeInterval(elapsedSeconds))
                        }
                    }
                } label: {
                    Image(systemName: isRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .padding(12)
                        .background(Color(hex: "#ED4245"))
                        .clipShape(Circle())
                }
                Button {
                    if mode == .timer {
                        timerStart = Date()
                        now = Date()
                        isRunning = false
                    } else {
                        manualHours = 0
                        manualMinutes = 0
                        manualSeconds = 0
                    }
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .padding(12)
                        .background(Color(hex: "#ED4245"))
                        .clipShape(Circle())
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        .disabled(mode == .manual)
        .opacity(mode == .manual ? 0.5 : 1.0)
    }

    private var manualDurationControls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                ManualStepper(title: "Hours", value: $manualHours, range: 0...23)
                ManualStepper(title: "Minutes", value: $manualMinutes, range: 0...59)
                ManualStepper(title: "Seconds", value: $manualSeconds, range: 0...59)
            }
        }
    }

    private var sleepTypePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Sleep Type")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(AppColors.muted)
            HStack(spacing: 12) {
                SleepTypeCard(title: "Nap", icon: "sun.max.fill", isSelected: sleepType == "Nap") { sleepType = "Nap" }
                SleepTypeCard(title: "Night Sleep", icon: "moon.stars.fill", isSelected: sleepType == "Night Sleep") { sleepType = "Night Sleep" }
            }
        }
    }

    private var notesField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Notes")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(AppColors.muted)
            TextField("How did they sleep?", text: $notes, axis: .vertical)
                .lineLimit(3, reservesSpace: true)
                .padding()
                .frame(minHeight: 120, alignment: .topLeading)
                .background(AppColors.surfaceLight)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(AppColors.outline, lineWidth: 1.2)
                )
                .cornerRadius(18)
        }
    }

    private func startTimeString() -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: timerStart)
    }

    private func saveSleep() async {
        let minutes = max(1, elapsedSeconds / 60)
        var finalNotes = notes
        if !sleepType.isEmpty {
            finalNotes = finalNotes.isEmpty ? "Sleep Type: \(sleepType)" : "\(finalNotes)\nSleep Type: \(sleepType)"
        }
        await appViewModel.logEvent(
            type: .sleep,
            durationMinutes: minutes,
            amount: nil,
            notes: finalNotes.isEmpty ? nil : finalNotes
        )
        dismiss()
    }
}

private struct TimeBlock: View {
    var value: String
    var label: String
    var highlighted: Bool = false

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundColor(highlighted ? AppColors.primary : .white)
            Text(label)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(AppColors.muted)
        }
        .frame(width: 92, height: 110)
        .background(AppColors.surface)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppColors.outline, lineWidth: 1.2))
        .cornerRadius(18)
    }
}

private struct ManualStepper: View {
    var title: String
    @Binding var value: Int
    var range: ClosedRange<Int>
    @State private var textValue: String

    init(title: String, value: Binding<Int>, range: ClosedRange<Int>) {
        self.title = title
        self._value = value
        self.range = range
        self._textValue = State(initialValue: String(value.wrappedValue))
    }

    var body: some View {
        VStack(spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(AppColors.muted)
            HStack {
                RepeatButton(systemName: "minus") {
                    value = max(range.lowerBound, value - 1)
                }
                Spacer()
                TextField("", text: $textValue)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(width: 60)
                    .onChange(of: textValue) { newValue in
                        let filtered = newValue.filter { "0123456789".contains($0) }
                        if filtered != newValue { textValue = filtered }
                        if let intVal = Int(filtered) {
                            value = min(range.upperBound, max(range.lowerBound, intVal))
                        }
                    }
                    .onChange(of: value) { newVal in
                        textValue = String(newVal)
                    }
                Spacer()
                RepeatButton(systemName: "plus") {
                    value = min(range.upperBound, value + 1)
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 8)
            .background(AppColors.surface)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppColors.outline, lineWidth: 1.2))
            .cornerRadius(14)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct RepeatButton: View {
    var systemName: String
    var action: () -> Void
    @State private var isHolding = false
    @State private var interval: TimeInterval = 0.35

    var body: some View {
        Button(action: {
            action()
        }) {
            Image(systemName: systemName)
                .padding(10)
                .foregroundColor(.white)
        }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.2)
                .onChanged { pressing in
                    if pressing && !isHolding {
                        startRepeating()
                    } else if !pressing {
                        stopRepeating()
                    }
                }
        )
        .onDisappear {
            stopRepeating()
        }
    }

    private func startRepeating() {
        isHolding = true
        interval = 0.35
        action()
        scheduleNext()
    }

    private func stopRepeating() {
        isHolding = false
    }

    private func scheduleNext() {
        guard isHolding else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + interval) {
            guard isHolding else { return }
            action()
            interval = max(0.08, interval * 0.9)
            scheduleNext()
        }
    }
}

private struct SleepTypeCard: View {
    var title: String
    var icon: String
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(isSelected ? AppColors.accent : AppColors.primary)
                Text(title)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .frame(height: 140)
            .background(isSelected ? Color(hex: "#232628") : AppColors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(isSelected ? AppColors.accent : AppColors.outline, lineWidth: 2)
            )
            .cornerRadius(22)
        }
    }
}

struct TimelineView: View {
    @EnvironmentObject private var appViewModel: AppViewModel
    private var formatter: DateFormatter {
        let df = DateFormatter()
        df.dateFormat = "MMM d, HH:mm"
        return df
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Timeline")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                if appViewModel.events.isEmpty {
                    Text("No events yet. Log your first moment to populate the timeline.")
                        .foregroundColor(AppColors.muted)
                        .padding()
                        .background(AppColors.surface)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppColors.outline, lineWidth: 1))
                        .cornerRadius(14)
                } else {
                    ForEach(appViewModel.events) { event in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(AppColors.primary.opacity(0.15))
                                .frame(width: 42, height: 42)
                                .overlay(
                                    Image(systemName: event.type.icon)
                                        .foregroundColor(AppColors.primary)
                                )
                            VStack(alignment: .leading, spacing: 4) {
                                Text(event.type.label)
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                Text(formatter.string(from: event.startedAt))
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundColor(AppColors.muted)
                                if let notes = event.notes {
                                    Text(notes)
                                        .font(.system(size: 13, weight: .medium, design: .rounded))
                                        .foregroundColor(.white)
                                        .lineLimit(2)
                                }
                            }
                            Spacer()
                            if let duration = event.durationMinutes {
                                Text("\(duration)m")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(AppColors.primary)
                            }
                        }
                        .padding()
                        .background(AppColors.surface)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppColors.outline, lineWidth: 1))
                        .cornerRadius(14)
                    }
                }
            }
            .padding(.vertical, 12)
        }
    }
}

struct InsightsView: View {
    @EnvironmentObject private var appViewModel: AppViewModel

    private var grouped: [CareEventType: [CareEvent]] {
        Dictionary(grouping: appViewModel.events, by: \.type)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Insights")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)

                HStack(spacing: 12) {
                    InsightHighlight(title: "Total entries", value: "\(appViewModel.events.count)", subtitle: "All time", colors: [AppColors.primary.opacity(0.6), AppColors.surface])
                    InsightHighlight(title: "Sleep (hrs)", value: "\(sleepHours())", subtitle: "Tracked", colors: [Color.purple.opacity(0.55), AppColors.surface])
                }

                VStack(spacing: 10) {
                    ForEach(CareEventType.allCases) { type in
                        InsightRow(type: type, events: grouped[type] ?? [])
                    }
                }
            }
            .padding(.vertical, 12)
        }
    }

    private func sleepHours() -> Int {
        let minutes = appViewModel.events.filter { $0.type == .sleep }
            .compactMap { $0.durationMinutes }
            .reduce(0, +)
        return minutes / 60
    }
}

struct InsightRow: View {
    var type: CareEventType
    var events: [CareEvent]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(type.label)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text("\(events.count) entries")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.muted)
            }
            ProgressView(value: min(Double(events.count) / 10.0, 1.0))
                .tint(AppColors.primary)
                .progressViewStyle(.linear)
                .frame(height: 8)
                .background(AppColors.surface)
                .cornerRadius(10)
        }
        .padding()
        .background(
            LinearGradient(colors: [AppColors.surface, AppColors.surfaceLight], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppColors.outline, lineWidth: 1))
        .cornerRadius(14)
    }
}

struct InsightHighlight: View {
    var title: String
    var value: String
    var subtitle: String
    var colors: [Color]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.8))
            Text(value)
                .font(.system(size: 26, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text(subtitle)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.7))
        }
        .padding()
        .gradientTile(colors: colors)
    }
}

struct ProfileView: View {
    @EnvironmentObject private var appViewModel: AppViewModel

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                HStack(alignment: .center, spacing: 12) {
                    Circle()
                        .fill(AppColors.primary.opacity(0.15))
                        .frame(width: 60, height: 60)
                        .overlay(
                            Image(systemName: "person.fill")
                                .foregroundColor(AppColors.primary)
                                .font(.system(size: 26, weight: .bold))
                        )
                    VStack(alignment: .leading, spacing: 4) {
                        Text(appViewModel.profile?.displayName ?? "Caregiver")
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        Text(appViewModel.profile?.email ?? "")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(AppColors.muted)
                    }
                    Spacer()
                }
                .padding()
                .background(AppColors.surface)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColors.outline, lineWidth: 1))
                .cornerRadius(16)

                VStack(spacing: 12) {
                    ProfileRow(title: "Family", value: appViewModel.family?.name ?? "Not set", icon: "house.fill")
                    ProfileRow(title: "Invite Code", value: appViewModel.family?.inviteCode ?? "—", icon: "key.fill")
                    ProfileRow(title: "Baby", value: appViewModel.baby?.name ?? "Add your baby", icon: "face.smiling.fill")
                    if let birth = appViewModel.baby?.birthDate {
                        ProfileRow(title: "Birthdate", value: DateFormatter.short.string(from: birth), icon: "calendar")
                    }
                }

                PrimaryButton(title: "Sign Out", background: AppColors.surfaceLight, foreground: .white) {
                    appViewModel.signOut()
                }
                .padding(.top, 6)
            }
            .padding(.vertical, 12)
        }
    }
}

struct ProfileRow: View {
    var title: String
    var value: String
    var icon: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(AppColors.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.muted)
                Text(value)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            Spacer()
        }
        .padding()
        .background(AppColors.surface)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppColors.outline, lineWidth: 1))
        .cornerRadius(14)
    }
}

private extension DateFormatter {
    static let short: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        return df
    }()
}
