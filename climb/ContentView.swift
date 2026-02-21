import SwiftUI
import Combine

struct ContentView: View {
    @StateObject private var store = ClimbStore()

    var body: some View {
        TabView {
            HomeView(store: store)
                .tabItem { Label("Home", systemImage: "house") }

            RecordView(store: store)
                .tabItem { Label("Record", systemImage: "square.and.pencil") }

            AnalysisView(store: store)
                .tabItem { Label("Analysis", systemImage: "chart.bar") }

            TrainingView(store: store)
                .tabItem { Label("Training", systemImage: "figure.strengthtraining.traditional") }

            GymView(store: store)
                .tabItem { Label("Gym", systemImage: "building.2") }

            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
        }
    }
}

private struct HomeView: View {
    @ObservedObject var store: ClimbStore

    var body: some View {
        NavigationStack {
            ScrollView {
                if store.sessions.isEmpty {
                    Text("暂无训练数据，快去记录第一次 Session 吧！")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 120)
                } else {
                    let metrics = ClimbAnalytics.dashboard(from: store.sessions)
                    VStack(alignment: .leading, spacing: 16) {
                        topSummary(metrics: metrics)
                        successRing(rate: metrics.currentSuccessRate, breakthroughs: metrics.thisMonthBreakthroughs)
                        abilityRadar(scores: metrics.abilityVector)
                        weeklyTrend(trend: metrics.weekTrend)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("ClimbOS")
        }
    }

    private func topSummary(metrics: DashboardMetrics) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Growth Dashboard")
                .font(.title2.weight(.bold))
            HStack {
                metricChip(title: "Current Level", value: metrics.currentLevel, color: .green)
                metricChip(title: "Push Level", value: metrics.pushLevel, color: .orange)
            }
            HStack {
                metricChip(
                    title: "Success Rate",
                    value: "\(Int(metrics.currentSuccessRate * 100))%",
                    color: .blue
                )
                metricChip(
                    title: "Today Breakthrough",
                    value: metrics.hasBreakthroughToday ? "Yes" : "No",
                    color: metrics.hasBreakthroughToday ? .green : .gray
                )
            }
        }
    }

    private func metricChip(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundStyle(color)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func successRing(rate: Double, breakthroughs: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Current Success Rate")
                .font(.headline)
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 16)
                    .frame(width: 150, height: 150)
                Circle()
                    .trim(from: 0, to: rate)
                    .stroke(Color.green, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 150, height: 150)
                VStack(spacing: 2) {
                    Text("\(Int(rate * 100))%")
                        .font(.title2.weight(.bold))
                    Text("Monthly breakthroughs: \(breakthroughs)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private func abilityRadar(scores: [AbilityDimension: Double]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ability Radar")
                .font(.headline)
            RadarChart(scores: scores)
                .frame(height: 220)
                .padding(.horizontal, 8)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private func weeklyTrend(trend: WeekTrend) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("This Week")
                .font(.headline)
            HStack {
                metricChip(title: "Sessions", value: "\(trend.trainingCount)", color: .green)
                metricChip(title: "Attempts", value: "\(trend.attemptCount)", color: .blue)
                metricChip(title: "Rate Delta", value: "\(trend.successRateDeltaText)", color: .orange)
            }
        }
    }
}

private struct RecordView: View {
    @ObservedObject var store: ClimbStore
    @State private var showNewSession = false

    var body: some View {
        NavigationStack {
            List {
                if store.sessions.isEmpty {
                    Text("暂无训练数据，快去记录第一次 Session 吧！")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(store.sessions) { session in
                        NavigationLink(destination: SessionDetailView(store: store, sessionID: session.id)) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(session.date, style: .date)
                                    .font(.headline)
                                Text("\(session.gymName) · Top \(session.topLevel)")
                                    .font(.subheadline)
                                Text(
                                    "Rate \(Int(session.successRate * 100))% · \(session.duration) min"
                                )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Record")
            .toolbar {
                Button {
                    showNewSession = true
                } label: {
                    Label("New Session", systemImage: "plus")
                }
            }
            .sheet(isPresented: $showNewSession) {
                NewSessionView(store: store)
            }
        }
    }
}

private struct SessionDetailView: View {
    @ObservedObject var store: ClimbStore
    let sessionID: UUID
    @State private var showAddUnit = false

    private var session: SessionRecord? {
        store.sessions.first { $0.id == sessionID }
    }

    var body: some View {
        List {
            if let session {
                Section("Session") {
                    KeyValueRow(key: "Gym", value: session.gymName)
                    KeyValueRow(key: "Type", value: session.climbType.rawValue.capitalized)
                    KeyValueRow(key: "Duration", value: "\(session.duration) min")
                    KeyValueRow(key: "Fatigue", value: "\(session.fatigueLevel)/5")
                }

                Section("Challenge Units") {
                    if session.units.isEmpty {
                        Text("No challenges yet")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(session.units) { unit in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(unit.grade) · attempts \(unit.attempts)")
                                Text(unit.success ? "Success" : "Failed")
                                    .font(.caption)
                                    .foregroundStyle(unit.success ? .green : .orange)
                            }
                        }
                    }
                }
            } else {
                Text("Session not found")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Session Detail")
        .toolbar {
            Button {
                showAddUnit = true
            } label: {
                Label("Add Unit", systemImage: "plus.circle")
            }
            .disabled(session == nil)
        }
        .sheet(isPresented: $showAddUnit) {
            AddChallengeUnitView(store: store, sessionID: sessionID)
        }
    }
}

private struct AddChallengeUnitView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: ClimbStore
    let sessionID: UUID

    @State private var grade = "V3"
    @State private var success = false
    @State private var attempts = 2
    @State private var failMove = 4
    @State private var difficulty = 3
    @State private var selectedTags: Set<SkillTag> = [.techVariety]

    var body: some View {
        NavigationStack {
            Form {
                Section("Core") {
                    TextField("Grade", text: $grade)
                        .textInputAutocapitalization(.characters)
                    Toggle("Success", isOn: $success)
                    Stepper("Attempts: \(attempts)", value: $attempts, in: 1...12)
                    Stepper("Fail Move: \(failMove)", value: $failMove, in: 0...20)
                    Stepper("Perceived Difficulty: \(difficulty)", value: $difficulty, in: 1...5)
                }

                Section("Skill Tags") {
                    ForEach(SkillTag.allCases) { tag in
                        Button {
                            toggleTag(tag)
                        } label: {
                            HStack {
                                Text(tag.rawValue.capitalized)
                                Spacer()
                                if selectedTags.contains(tag) {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle("Add Challenge")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let tags = selectedTags.isEmpty ? [SkillTag.techVariety] : Array(selectedTags)
                        let unit = ChallengeUnit(
                            grade: grade.uppercased(),
                            success: success,
                            attempts: attempts,
                            failMove: failMove,
                            perceptDifficulty: difficulty,
                            skillTags: tags
                        )
                        store.addChallengeUnit(sessionID: sessionID, unit: unit)
                        dismiss()
                    }
                }
            }
        }
    }

    private func toggleTag(_ tag: SkillTag) {
        if selectedTags.contains(tag) {
            selectedTags.remove(tag)
        } else {
            selectedTags.insert(tag)
        }
    }
}

private struct NewSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: ClimbStore

    @State private var gymName = "Flow Climb"
    @State private var climbType: ClimbType = .boulder
    @State private var duration = 90
    @State private var fatigue = 3
    @State private var date = Date()

    var body: some View {
        NavigationStack {
            Form {
                TextField("Gym Name", text: $gymName)
                Picker("Climb Type", selection: $climbType) {
                    ForEach(ClimbType.allCases) { type in
                        Text(type.rawValue.capitalized).tag(type)
                    }
                }
                Stepper("Duration: \(duration) min", value: $duration, in: 30...240, step: 15)
                Stepper("Fatigue: \(fatigue)", value: $fatigue, in: 1...5)
                DatePicker("Date", selection: $date, displayedComponents: [.date])
            }
            .navigationTitle("New Session")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.addSession(
                            gymName: gymName,
                            climbType: climbType,
                            duration: duration,
                            fatigue: fatigue,
                            date: date
                        )
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct AnalysisView: View {
    @ObservedObject var store: ClimbStore

    var body: some View {
        NavigationStack {
            List {
                if store.sessions.flatMap(\.units).isEmpty {
                    Text("暂无训练数据，快去记录第一次 Session 吧！")
                        .foregroundStyle(.secondary)
                } else {
                    Section("Grade Analysis") {
                        let histogram = ClimbAnalytics.gradeHistogram(from: store.sessions)
                        ForEach(histogram) { item in
                            HStack {
                                Text(item.grade)
                                ProgressView(value: item.successRate)
                                Text("\(Int(item.successRate * 100))%")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Section("Skill Analysis") {
                        let ranked = ClimbAnalytics.skillTagRanking(from: store.sessions)
                        ForEach(ranked, id: \.0.rawValue) { tag, rate in
                            HStack {
                                Text(tag.rawValue.capitalized)
                                Spacer()
                                Text("\(Int(rate * 100))%")
                            }
                        }
                    }

                    Section("Attempts Heatmap") {
                        let points = ClimbAnalytics.attemptHeatmap(from: store.sessions)
                        ForEach(points) { point in
                            HStack {
                                Text(point.grade)
                                Spacer()
                                Text("Attempts \(point.attempts)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Section("Plateau Report (Pro)") {
                        let report = ClimbAnalytics.plateauReport(from: store.sessions)
                        KeyValueRow(key: "Plateau Days", value: "\(report.plateauPeriodDays)")
                        KeyValueRow(key: "Bottleneck Level", value: report.bottleneckLevel)
                        KeyValueRow(key: "Bottleneck Tag", value: report.bottleneckTag.rawValue.capitalized)
                        ForEach(report.suggestedTrainings, id: \.self) { suggestion in
                            Text("• \(suggestion)")
                        }
                    }
                }
            }
            .navigationTitle("Analysis")
        }
    }
}

private struct TrainingView: View {
    @ObservedObject var store: ClimbStore
    @State private var targetGrade = ""
    @State private var weeklyTrainCount = 3
    @State private var deadline = Date()

    var body: some View {
        NavigationStack {
            List {
                Section("Auto Plan") {
                    let plan = ClimbAnalytics.autoTrainingPlan(from: store.sessions)
                    ForEach(plan.weeklyPlan.keys.sorted(), id: \.self) { day in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(day).font(.headline)
                            ForEach(plan.weeklyPlan[day] ?? [], id: \.self) { task in
                                Text("• \(task)")
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Focus Skills") {
                    let plan = ClimbAnalytics.autoTrainingPlan(from: store.sessions)
                    ForEach(plan.focusSkills) { skill in
                        Text("• \(skill.rawValue.capitalized)")
                    }
                }

                Section("Recovery Tips") {
                    let plan = ClimbAnalytics.autoTrainingPlan(from: store.sessions)
                    ForEach(plan.recoveryTips, id: \.self) { tip in
                        Text("• \(tip)")
                    }
                }

                Section("Goal Setting") {
                    TextField("Target Grade", text: $targetGrade)
                    DatePicker("Deadline", selection: $deadline, displayedComponents: [.date])
                    Stepper("Weekly Sessions: \(weeklyTrainCount)", value: $weeklyTrainCount, in: 1...7)
                    Button("Save Goal") {
                        store.updateGoal(
                            targetGrade: targetGrade.isEmpty ? "V5" : targetGrade.uppercased(),
                            deadline: deadline,
                            weeklyTrainCount: weeklyTrainCount
                        )
                    }
                }

                Section("Calendar") {
                    WeekCalendarView()
                }
            }
            .navigationTitle("Training")
            .onAppear {
                let goal = store.goal
                targetGrade = goal.targetGrade
                weeklyTrainCount = goal.weeklyTrainCount
                deadline = goal.deadline
            }
        }
    }
}

private struct GymView: View {
    @ObservedObject var store: ClimbStore

    var body: some View {
        NavigationStack {
            List(store.gyms) { gym in
                NavigationLink(destination: GymDetailView(gym: gym)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(gym.name)
                            .font(.headline)
                        Text(
                            "Avg \(Int(gym.avgSuccessRate * 100))% · Bias \(String(format: "%.2f", gym.difficultyBias))"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Gym")
        }
    }
}

private struct GymDetailView: View {
    let gym: GymProfile

    var body: some View {
        List {
            KeyValueRow(key: "Difficulty Bias", value: String(format: "%.2f", gym.difficultyBias))
            KeyValueRow(key: "Avg Attempts", value: String(format: "%.1f", gym.avgAttempts))
            KeyValueRow(key: "Slab Ratio", value: "\(Int(gym.boardTypeRatio.slab * 100))%")
            KeyValueRow(key: "Overhang Ratio", value: "\(Int(gym.boardTypeRatio.overhang * 100))%")
        }
        .navigationTitle(gym.name)
    }
}

private struct ProfileView: View {
    var body: some View {
        NavigationStack {
            List {
                KeyValueRow(key: "Subscription", value: "Free")
                KeyValueRow(key: "Data Export", value: "Available")
                KeyValueRow(key: "Sport Extensions", value: "Run, Hike")
            }
            .navigationTitle("Profile")
        }
    }
}

private struct WeekCalendarView: View {
    private let days: [(String, CalendarStatus)] = [
        ("Mon", .planned), ("Tue", .done), ("Wed", .rest), ("Thu", .planned),
        ("Fri", .done), ("Sat", .done), ("Sun", .rest)
    ]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(days, id: \.0) { day, status in
                VStack(spacing: 6) {
                    Circle()
                        .fill(status.color)
                        .frame(width: 20, height: 20)
                    Text(day)
                        .font(.caption2)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct RadarChart: View {
    let scores: [AbilityDimension: Double]
    private let dimensions = AbilityDimension.allCases

    var body: some View {
        VStack(spacing: 10) {
            ForEach(dimensions) { dimension in
                HStack(spacing: 10) {
                    Text(dimension.shortLabel)
                        .font(.caption)
                        .frame(width: 78, alignment: .leading)
                    ProgressView(value: scores[dimension, default: 0.0])
                        .tint(.green)
                    Text("\(Int(scores[dimension, default: 0.0] * 100))%")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(width: 38, alignment: .trailing)
                }
            }
        }
        .padding(.horizontal, 6)
    }
}

private struct KeyValueRow: View {
    let key: String
    let value: String

    var body: some View {
        HStack {
            Text(key)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
    }
}

private enum CalendarStatus {
    case done
    case planned
    case rest

    var color: Color {
        switch self {
        case .done: return .green
        case .planned: return .orange
        case .rest: return .gray
        }
    }
}

private enum ClimbType: String, CaseIterable, Identifiable, Codable {
    case boulder
    case sport
    case toprope

    var id: String { rawValue }
}

private enum SkillTag: String, CaseIterable, Identifiable, Codable {
    case power
    case finger
    case balance
    case core
    case endurance
    case techVariety
    case slab
    case overhang
    case dyno
    case crimp

    var id: String { rawValue }
}

private enum AbilityDimension: String, CaseIterable, Identifiable {
    case power
    case finger
    case balance
    case core
    case endurance
    case techVariety

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .techVariety: return "Tech"
        default: return rawValue.capitalized
        }
    }
}

private struct ChallengeUnit: Identifiable, Codable {
    let id: UUID
    let grade: String
    let gradeNumeric: Double
    let success: Bool
    let attempts: Int
    let failMove: Int
    let perceptDifficulty: Int
    let skillTags: [SkillTag]

    init(
        id: UUID = UUID(),
        grade: String,
        success: Bool,
        attempts: Int,
        failMove: Int,
        perceptDifficulty: Int,
        skillTags: [SkillTag]
    ) {
        self.id = id
        self.grade = grade
        self.gradeNumeric = GradeScale.numeric(for: grade)
        self.success = success
        self.attempts = max(1, attempts)
        self.failMove = failMove
        self.perceptDifficulty = min(max(perceptDifficulty, 1), 5)
        self.skillTags = skillTags
    }
}

private struct SessionRecord: Identifiable, Codable {
    let id: UUID
    let gymID: UUID
    let gymName: String
    let climbType: ClimbType
    let duration: Int
    let fatigueLevel: Int
    let date: Date
    var units: [ChallengeUnit]

    var successRate: Double {
        guard !units.isEmpty else { return 0 }
        return Double(units.filter(\.success).count) / Double(units.count)
    }

    var topLevel: String {
        units.max { $0.gradeNumeric < $1.gradeNumeric }?.grade ?? "-"
    }
}

private struct BoardTypeRatio: Codable {
    let slab: Double
    let overhang: Double
}

private struct GymProfile: Identifiable, Codable {
    let id: UUID
    let name: String
    let avgSuccessRate: Double
    let difficultyBias: Double
    let boardTypeRatio: BoardTypeRatio
    let avgAttempts: Double
}

private struct GradeHistogramItem: Identifiable {
    let id = UUID()
    let grade: String
    let successRate: Double
}

private struct HeatmapPoint: Identifiable {
    let id = UUID()
    let grade: String
    let attempts: Int
}

private struct PlateauReport {
    let plateauPeriodDays: Int
    let bottleneckLevel: String
    let bottleneckTag: SkillTag
    let suggestedTrainings: [String]
}

private struct AutoTrainingPlan {
    let weeklyPlan: [String: [String]]
    let focusSkills: [SkillTag]
    let recoveryTips: [String]
}

private struct TrainingGoal: Codable {
    let targetGrade: String
    let deadline: Date
    let weeklyTrainCount: Int

    static let defaultValue = TrainingGoal(
        targetGrade: "V5",
        deadline: Calendar.current.date(byAdding: .month, value: 2, to: Date()) ?? Date(),
        weeklyTrainCount: 3
    )
}

private struct PersistedState: Codable {
    let sessions: [SessionRecord]
    let gyms: [GymProfile]
    let goal: TrainingGoal
}

private struct WeekTrend {
    let trainingCount: Int
    let attemptCount: Int
    let successRateDelta: Double

    var successRateDeltaText: String {
        let sign = successRateDelta >= 0 ? "+" : ""
        return "\(sign)\(Int(successRateDelta * 100))%"
    }
}

private struct DashboardMetrics {
    let currentLevel: String
    let pushLevel: String
    let currentSuccessRate: Double
    let hasBreakthroughToday: Bool
    let thisMonthBreakthroughs: Int
    let abilityVector: [AbilityDimension: Double]
    let weekTrend: WeekTrend
}

private final class ClimbStore: ObservableObject {
    @Published var sessions: [SessionRecord] {
        didSet { persist() }
    }
    @Published var gyms: [GymProfile] {
        didSet { persist() }
    }
    @Published var goal: TrainingGoal {
        didSet { persist() }
    }

    init() {
        if let stored = Self.loadState() {
            self.sessions = stored.sessions.sorted { $0.date > $1.date }
            self.gyms = stored.gyms
            self.goal = stored.goal
        } else {
            let seed = Self.seedState()
            self.sessions = seed.sessions.sorted { $0.date > $1.date }
            self.gyms = seed.gyms
            self.goal = seed.goal
            persist()
        }
    }

    func addSession(gymName: String, climbType: ClimbType, duration: Int, fatigue: Int, date: Date) {
        let session = SessionRecord(
            id: UUID(),
            gymID: UUID(),
            gymName: gymName,
            climbType: climbType,
            duration: duration,
            fatigueLevel: min(max(fatigue, 1), 5),
            date: date,
            units: []
        )
        sessions.insert(session, at: 0)
    }

    func addChallengeUnit(sessionID: UUID, unit: ChallengeUnit) {
        guard let index = sessions.firstIndex(where: { $0.id == sessionID }) else { return }
        sessions[index].units.append(unit)
    }

    func updateGoal(targetGrade: String, deadline: Date, weeklyTrainCount: Int) {
        goal = TrainingGoal(
            targetGrade: targetGrade,
            deadline: deadline,
            weeklyTrainCount: min(max(weeklyTrainCount, 1), 7)
        )
    }

    private static func loadState() -> PersistedState? {
        guard let data = try? Data(contentsOf: storageURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(PersistedState.self, from: data)
    }

    private func persist() {
        let state = PersistedState(sessions: sessions, gyms: gyms, goal: goal)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        guard let data = try? encoder.encode(state) else { return }
        let directory = Self.storageURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: Self.storageURL, options: .atomic)
    }

    private static var storageURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return base
            .appendingPathComponent("ClimbOS", isDirectory: true)
            .appendingPathComponent("state.json", isDirectory: false)
    }

    private static func seedState() -> PersistedState {
        let gymA = UUID()
        let gymB = UUID()

        let sessions = [
            SessionRecord(
                id: UUID(),
                gymID: gymA,
                gymName: "Flow Climb",
                climbType: .boulder,
                duration: 95,
                fatigueLevel: 3,
                date: Date(),
                units: [
                    ChallengeUnit(grade: "V3", success: true, attempts: 2, failMove: 0, perceptDifficulty: 3, skillTags: [.slab, .balance, .core]),
                    ChallengeUnit(grade: "V4", success: false, attempts: 4, failMove: 6, perceptDifficulty: 4, skillTags: [.overhang, .power, .finger]),
                    ChallengeUnit(grade: "V4", success: true, attempts: 3, failMove: 0, perceptDifficulty: 4, skillTags: [.crimp, .finger])
                ]
            ),
            SessionRecord(
                id: UUID(),
                gymID: gymB,
                gymName: "Beta Lab",
                climbType: .boulder,
                duration: 90,
                fatigueLevel: 4,
                date: Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date(),
                units: [
                    ChallengeUnit(grade: "V3", success: true, attempts: 1, failMove: 0, perceptDifficulty: 2, skillTags: [.dyno, .power, .techVariety]),
                    ChallengeUnit(grade: "V4+", success: false, attempts: 5, failMove: 3, perceptDifficulty: 5, skillTags: [.crimp, .finger, .core]),
                    ChallengeUnit(grade: "V2", success: true, attempts: 1, failMove: 0, perceptDifficulty: 2, skillTags: [.endurance, .balance])
                ]
            ),
            SessionRecord(
                id: UUID(),
                gymID: gymA,
                gymName: "Flow Climb",
                climbType: .sport,
                duration: 105,
                fatigueLevel: 3,
                date: Calendar.current.date(byAdding: .day, value: -6, to: Date()) ?? Date(),
                units: [
                    ChallengeUnit(grade: "V2", success: true, attempts: 2, failMove: 0, perceptDifficulty: 2, skillTags: [.endurance, .core]),
                    ChallengeUnit(grade: "V3", success: true, attempts: 3, failMove: 0, perceptDifficulty: 3, skillTags: [.balance, .techVariety]),
                    ChallengeUnit(grade: "V4", success: false, attempts: 4, failMove: 7, perceptDifficulty: 4, skillTags: [.overhang, .power])
                ]
            ),
            SessionRecord(
                id: UUID(),
                gymID: gymB,
                gymName: "Beta Lab",
                climbType: .boulder,
                duration: 85,
                fatigueLevel: 2,
                date: Calendar.current.date(byAdding: .day, value: -11, to: Date()) ?? Date(),
                units: [
                    ChallengeUnit(grade: "V2", success: true, attempts: 1, failMove: 0, perceptDifficulty: 2, skillTags: [.slab, .balance]),
                    ChallengeUnit(grade: "V3", success: true, attempts: 2, failMove: 0, perceptDifficulty: 3, skillTags: [.crimp, .finger]),
                    ChallengeUnit(grade: "V4", success: false, attempts: 5, failMove: 5, perceptDifficulty: 5, skillTags: [.dyno, .power])
                ]
            )
        ]

        let gyms = [
            GymProfile(
                id: gymA,
                name: "Flow Climb",
                avgSuccessRate: 0.62,
                difficultyBias: 0.14,
                boardTypeRatio: BoardTypeRatio(slab: 0.40, overhang: 0.60),
                avgAttempts: 3.1
            ),
            GymProfile(
                id: gymB,
                name: "Beta Lab",
                avgSuccessRate: 0.56,
                difficultyBias: 0.25,
                boardTypeRatio: BoardTypeRatio(slab: 0.28, overhang: 0.72),
                avgAttempts: 3.6
            )
        ]

        return PersistedState(sessions: sessions, gyms: gyms, goal: .defaultValue)
    }
}

private enum GradeScale {
    static func numeric(for grade: String) -> Double {
        let upper = grade.uppercased().replacingOccurrences(of: " ", with: "")
        guard upper.hasPrefix("V") else { return 0.0 }
        let raw = String(upper.dropFirst())
        if raw.hasSuffix("+"), let base = Double(raw.dropLast()) {
            return base + 0.3
        }
        return Double(raw) ?? 0.0
    }

    static func string(for value: Double) -> String {
        let floorValue = floor(value)
        let decimal = value - floorValue
        if decimal >= 0.25 { return "V\(Int(floorValue))+" }
        return "V\(Int(floorValue))"
    }
}

private enum ClimbAnalytics {
    static func dashboard(from sessions: [SessionRecord]) -> DashboardMetrics {
        let allUnits = sessions.flatMap(\.units)
        let stable = stableGrade(from: allUnits)
        let push = GradeScale.string(for: GradeScale.numeric(for: stable) + 1.0)
        let success = successRate(of: allUnits.filter { $0.grade == stable })
        let todayBreakthrough = hasBreakthroughToday(sessions: sessions)
        let monthlyBreakthroughs = thisMonthBreakthroughs(sessions: sessions)

        let ability = abilityVector(from: allUnits)
        let trend = weekTrend(from: sessions)

        return DashboardMetrics(
            currentLevel: stable,
            pushLevel: push,
            currentSuccessRate: success,
            hasBreakthroughToday: todayBreakthrough,
            thisMonthBreakthroughs: monthlyBreakthroughs,
            abilityVector: ability,
            weekTrend: trend
        )
    }

    static func gradeHistogram(from sessions: [SessionRecord]) -> [GradeHistogramItem] {
        let units = sessions.flatMap(\.units)
        let grouped = Dictionary(grouping: units, by: \.grade)
        return grouped
            .map { grade, units in
                GradeHistogramItem(grade: grade, successRate: successRate(of: units))
            }
            .sorted { GradeScale.numeric(for: $0.grade) < GradeScale.numeric(for: $1.grade) }
    }

    static func skillTagRanking(from sessions: [SessionRecord]) -> [(SkillTag, Double)] {
        let units = sessions.flatMap(\.units)
        let allTags = SkillTag.allCases
        return allTags
            .map { tag in
                let related = units.filter { $0.skillTags.contains(tag) }
                return (tag, successRate(of: related))
            }
            .sorted { $0.1 > $1.1 }
    }

    static func attemptHeatmap(from sessions: [SessionRecord]) -> [HeatmapPoint] {
        let units = sessions.flatMap(\.units)
        let grouped = Dictionary(grouping: units, by: \.grade)
        return grouped
            .map { grade, units in
                let avg = Int(round(Double(units.map(\.attempts).reduce(0, +)) / Double(units.count)))
                return HeatmapPoint(grade: grade, attempts: avg)
            }
            .sorted { GradeScale.numeric(for: $0.grade) < GradeScale.numeric(for: $1.grade) }
    }

    static func plateauReport(from sessions: [SessionRecord]) -> PlateauReport {
        let units = sessions.flatMap(\.units)
        let noBreakthroughDays = daysSinceLastBreakthrough(sessions: sessions)
        let bottleneck = lowestSuccessTag(from: units)
        let stable = stableGrade(from: units)
        let plateau = noBreakthroughDays >= 21 && successRate(of: units) < 0.5
        let period = plateau ? noBreakthroughDays : 0

        return PlateauReport(
            plateauPeriodDays: period,
            bottleneckLevel: stable,
            bottleneckTag: bottleneck,
            suggestedTrainings: trainingSuggestions(for: bottleneck)
        )
    }

    static func autoTrainingPlan(from sessions: [SessionRecord]) -> AutoTrainingPlan {
        let report = plateauReport(from: sessions)
        let suggestions = trainingSuggestions(for: report.bottleneckTag)
        let weekly = [
            "Mon": [suggestions[0], "Mobility 15 min"],
            "Wed": [suggestions[1], "Technique drills 30 min"],
            "Fri": [suggestions[2], "Projecting attempts 45 min"],
            "Sun": ["Active recovery", "Breathing + stretching"]
        ]

        return AutoTrainingPlan(
            weeklyPlan: weekly,
            focusSkills: [report.bottleneckTag],
            recoveryTips: ["Sleep 7-8h", "Hydrate during session", "Finger cooldown after climbing"]
        )
    }

    static func stableGrade(from units: [ChallengeUnit]) -> String {
        guard !units.isEmpty else { return "V0" }
        let grouped = Dictionary(grouping: units, by: \.grade)
        let passing = grouped.compactMap { grade, units -> (String, Double)? in
            let rate = successRate(of: units)
            let avgAttempts = Double(units.map(\.attempts).reduce(0, +)) / Double(units.count)
            guard rate >= 0.7, avgAttempts <= 3.0 else { return nil }
            return (grade, GradeScale.numeric(for: grade))
        }
        let best = passing.max { $0.1 < $1.1 }?.0
        return best ?? grouped.keys.min(by: { GradeScale.numeric(for: $0) < GradeScale.numeric(for: $1) }) ?? "V0"
    }

    static func abilityVector(from units: [ChallengeUnit]) -> [AbilityDimension: Double] {
        let power = successRate(of: units.filter { $0.skillTags.contains(.overhang) || $0.skillTags.contains(.dyno) })
        let finger = successRate(of: units.filter { $0.skillTags.contains(.crimp) || $0.skillTags.contains(.finger) })
        let balance = successRate(of: units.filter { $0.skillTags.contains(.slab) || $0.skillTags.contains(.balance) })
        let core = successRate(of: units.filter { $0.skillTags.contains(.core) })
        let endurance = successRate(of: units.filter { $0.skillTags.contains(.endurance) })
        let tech = successRate(of: units.filter { $0.skillTags.contains(.techVariety) })
        return [
            .power: power,
            .finger: finger,
            .balance: balance,
            .core: core,
            .endurance: endurance,
            .techVariety: tech
        ]
    }

    private static func successRate(of units: [ChallengeUnit]) -> Double {
        guard !units.isEmpty else { return 0.0 }
        return Double(units.filter(\.success).count) / Double(units.count)
    }

    private static func weekTrend(from sessions: [SessionRecord]) -> WeekTrend {
        let calendar = Calendar.current
        let now = Date()
        let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) ?? now
        let previousWeekStart = calendar.date(byAdding: .day, value: -7, to: startOfWeek) ?? startOfWeek

        let thisWeek = sessions.filter { $0.date >= startOfWeek }
        let prevWeek = sessions.filter { $0.date >= previousWeekStart && $0.date < startOfWeek }

        let thisUnits = thisWeek.flatMap(\.units)
        let prevUnits = prevWeek.flatMap(\.units)
        let delta = successRate(of: thisUnits) - successRate(of: prevUnits)

        return WeekTrend(
            trainingCount: thisWeek.count,
            attemptCount: thisUnits.map(\.attempts).reduce(0, +),
            successRateDelta: delta
        )
    }

    private static func hasBreakthroughToday(sessions: [SessionRecord]) -> Bool {
        let todaySessions = sessions.filter { Calendar.current.isDateInToday($0.date) }
        guard !todaySessions.isEmpty else { return false }
        let topToday = todaySessions
            .flatMap(\.units)
            .map(\.gradeNumeric)
            .max() ?? 0
        let beforeToday = sessions
            .filter { !Calendar.current.isDateInToday($0.date) }
            .flatMap(\.units)
            .map(\.gradeNumeric)
            .max() ?? 0
        return topToday > beforeToday
    }

    private static func thisMonthBreakthroughs(sessions: [SessionRecord]) -> Int {
        let calendar = Calendar.current
        let currentMonth = calendar.component(.month, from: Date())
        let currentYear = calendar.component(.year, from: Date())
        let monthSessions = sessions
            .filter {
                calendar.component(.year, from: $0.date) == currentYear &&
                calendar.component(.month, from: $0.date) == currentMonth
            }
            .sorted { $0.date < $1.date }

        var count = 0
        var maxSeen = 0.0
        for session in monthSessions {
            let top = session.units.map(\.gradeNumeric).max() ?? 0
            if top > maxSeen {
                count += 1
                maxSeen = top
            }
        }
        return count
    }

    private static func daysSinceLastBreakthrough(sessions: [SessionRecord]) -> Int {
        let sorted = sessions.sorted { $0.date < $1.date }
        var best = 0.0
        var lastBreakDate: Date?

        for session in sorted {
            let top = session.units.map(\.gradeNumeric).max() ?? 0
            if top > best {
                best = top
                lastBreakDate = session.date
            }
        }
        guard let date = lastBreakDate else { return 999 }
        return Calendar.current.dateComponents([.day], from: date, to: Date()).day ?? 999
    }

    private static func lowestSuccessTag(from units: [ChallengeUnit]) -> SkillTag {
        let pseudoSession = SessionRecord(
            id: UUID(),
            gymID: UUID(),
            gymName: "",
            climbType: .boulder,
            duration: 0,
            fatigueLevel: 1,
            date: Date(),
            units: units
        )
        let ranking = skillTagRanking(from: [pseudoSession])
        return ranking.min(by: { $0.1 < $1.1 })?.0 ?? .power
    }

    private static func trainingSuggestions(for tag: SkillTag) -> [String] {
        switch tag {
        case .finger, .crimp:
            return ["Hangboard repeaters", "Half-crimp recruitment", "Open-hand endurance intervals"]
        case .power, .dyno, .overhang:
            return ["Limit boulders", "Campus foot-on power", "Explosive pull drills"]
        case .balance, .slab:
            return ["Silent feet drills", "One-leg slab repeats", "Hip positioning sequences"]
        case .core:
            return ["Front lever progression", "Hollow body holds", "Toe-hook tension intervals"]
        case .endurance:
            return ["4x4 circuit", "ARC easy mileage", "Long route pacing drills"]
        case .techVariety:
            return ["Movement library session", "Opposite-style drills", "Video review and corrections"]
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
