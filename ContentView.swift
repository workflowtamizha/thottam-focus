import SwiftUI

// Thottam Focus — original free focus timer. Own name, design and code.
// No login, no payments, no network, no tracking. Data stays on device.

struct FocusSession: Codable, Identifiable {
    var id = UUID()
    var minutes: Int
    var category: String
    var completed: Bool
    var date: Date
}

struct ContentView: View {
    @State private var totalSeconds = 25 * 60
    @State private var remaining = 25 * 60
    @State private var running = false
    @State private var category = "Study"
    @State private var sessions: [FocusSession] = []
    @State private var message = "Ready? Oru plant valarkalam 🌱"
    @State private var showDone = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let presets = [10, 15, 25, 45, 60, 90]
    private let categories = ["Study", "Work", "Coding", "Reading", "Exercise", "Meditation"]

    private var progress: Double {
        totalSeconds == 0 ? 0 : 1.0 - Double(remaining) / Double(totalSeconds)
    }
    private var plantStage: String {
        switch progress {
        case ..<0.05: return "🌰"
        case ..<0.35: return "🌱"
        case ..<0.65: return "🌿"
        case ..<0.95: return "🪴"
        default: return "🌳"
        }
    }
    private var stageText: String {
        switch progress {
        case ..<0.05: return "Seed ready"
        case ..<0.35: return "Sprout varudhu…"
        case ..<0.65: return "Leaves valarudhu…"
        case ..<0.95: return "Plant perusagudhu…"
        default: return "Maram ready! 🎉"
        }
    }
    private var timeText: String {
        String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }
    private var todayMinutes: Int {
        sessions.filter { $0.completed && Calendar.current.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.minutes }
    }
    private var totalMinutes: Int {
        sessions.filter { $0.completed }.reduce(0) { $0 + $1.minutes }
    }
    private var treesGrown: Int { sessions.filter { $0.completed }.count }
    private var streakDays: Int {
        let days = Set(sessions.filter { $0.completed }
            .map { Calendar.current.startOfDay(for: $0.date) })
        var streak = 0
        var day = Calendar.current.startOfDay(for: Date())
        if !days.contains(day) {
            day = Calendar.current.date(byAdding: .day, value: -1, to: day) ?? day
        }
        while days.contains(day) {
            streak += 1
            day = Calendar.current.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return streak
    }
    private var achievements: [(String, Bool)] {
        [("First Tree 🌳", treesGrown >= 1),
         ("5 Trees 🌲", treesGrown >= 5),
         ("100 Minutes ⏱️", totalMinutes >= 100),
         ("500 Minutes 🏆", totalMinutes >= 500),
         ("3-Day Streak 🔥", streakDays >= 3)]
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.02, green: 0.16, blue: 0.10),
                                    Color(red: 0.03, green: 0.32, blue: 0.24),
                                    Color(red: 0.10, green: 0.45, blue: 0.30)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    header
                    timerCard
                    presetCard
                    categoryCard
                    statsCard
                    achievementsCard
                    historyCard
                    Text("Free forever • No login • No payments\nby Workflow Tamizha")
                        .font(.footnote).foregroundColor(.white)
                        .multilineTextAlignment(.center)
                }
                .padding(18)
            }
        }
        .onAppear(perform: load)
        .onReceive(timer) { _ in tick() }
        .alert("Super! Session mudinjidhu 🎉", isPresented: $showDone) {
            Button("OK") { }
        } message: {
            Text("Neenga oru maram valarthiteenga. Ippo 5 nimisham break edunga.")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("🌿 Thottam Focus")
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            Text("Focus pannunga, thottam valarkalam")
                .font(.headline).foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .padding(18)
            .frame(maxWidth: .infinity)
            .background(Color(red: 0.04, green: 0.13, blue: 0.09))
            .cornerRadius(24)
            .overlay(RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.35), lineWidth: 1))
    }

    private var timerCard: some View {
        card {
            VStack(spacing: 14) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.30), lineWidth: 16)
                    Circle().trim(from: 0, to: max(progress, 0.001))
                        .stroke(LinearGradient(colors: [.green, .yellow],
                                               startPoint: .top, endPoint: .bottom),
                                style: StrokeStyle(lineWidth: 16, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 2) {
                        Text(plantStage).font(.system(size: 64))
                        Text(timeText)
                            .font(.system(size: 44, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        Text(stageText).font(.headline).foregroundColor(.white)
                    }
                }
                .frame(width: 250, height: 250)
                Text(message).font(.headline).foregroundColor(.white)
                    .multilineTextAlignment(.center)
                HStack(spacing: 12) {
                    Button(running ? "⏸ Pause" : "▶ Start") { toggle() }
                        .font(.title3.bold()).foregroundColor(.white)
                        .padding(.horizontal, 28).padding(.vertical, 14)
                        .background(LinearGradient(colors: [Color(red: 0.05, green: 0.45, blue: 0.20),
                                                            Color(red: 0.02, green: 0.32, blue: 0.14)],
                                                   startPoint: .top, endPoint: .bottom))
                        .cornerRadius(16)
                    Button("↺ Reset") { reset() }
                        .font(.title3.bold()).foregroundColor(.white)
                        .padding(.horizontal, 22).padding(.vertical, 14)
                        .background(Color(red: 0.35, green: 0.20, blue: 0.05))
                        .cornerRadius(16)
                }
                if running || remaining < totalSeconds {
                    Button("Give up — plant vaadidum 🥀") { giveUp() }
                        .font(.headline).foregroundColor(.white)
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(Color(red: 0.55, green: 0.10, blue: 0.12))
                        .cornerRadius(14)
                }
            }
        }
    }

    private var presetCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Text("⏱️ Evlo neram focus?").font(.title3.bold()).foregroundColor(.white)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()),
                                    GridItem(.flexible())], spacing: 10) {
                    ForEach(presets, id: \.self) { mins in
                        Button("\(mins) min") { setMinutes(mins) }
                            .font(.headline).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(totalSeconds == mins * 60 && !running
                                        ? Color(red: 0.05, green: 0.50, blue: 0.22)
                                        : Color(red: 0.10, green: 0.28, blue: 0.18))
                            .cornerRadius(14)
                    }
                }
                HStack {
                    Button("− 5 min") { setMinutes(max(5, totalSeconds / 60 - 5)) }
                    Spacer()
                    Text("\(totalSeconds / 60) minutes").font(.headline)
                    Spacer()
                    Button("+ 5 min") { setMinutes(min(180, totalSeconds / 60 + 5)) }
                }
                .font(.headline).foregroundColor(.white)
            }
        }
    }

    private var categoryCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Text("🏷️ Enna velai?").font(.title3.bold()).foregroundColor(.white)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()),
                                    GridItem(.flexible())], spacing: 10) {
                    ForEach(categories, id: \.self) { cat in
                        Button(cat) { category = cat }
                            .font(.headline).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(category == cat
                                        ? Color(red: 0.65, green: 0.35, blue: 0.02)
                                        : Color(red: 0.10, green: 0.28, blue: 0.18))
                            .cornerRadius(14)
                    }
                }
            }
        }
    }

    private var statsCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Text("📊 Unga Thottam").font(.title3.bold()).foregroundColor(.white)
                HStack(spacing: 10) {
                    statBox("🌳", "\(treesGrown)", "Trees")
                    statBox("⏱️", "\(todayMinutes)", "Today min")
                    statBox("🔥", "\(streakDays)", "Day streak")
                    statBox("🏆", "\(totalMinutes)", "Total min")
                }
            }
        }
    }

    private func statBox(_ icon: String, _ value: String, _ label: String) -> some View {
        VStack(spacing: 3) {
            Text(icon).font(.title2)
            Text(value).font(.title3.bold()).foregroundColor(.white)
            Text(label).font(.subheadline).foregroundColor(.white)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 12)
        .background(Color(red: 0.08, green: 0.30, blue: 0.16))
        .cornerRadius(16)
    }

    private var achievementsCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                Text("🏅 Achievements").font(.title3.bold()).foregroundColor(.white)
                ForEach(achievements, id: \.0) { item in
                    HStack {
                        Text(item.1 ? "✅" : "🔒")
                        Text(item.0).font(.headline).foregroundColor(.white)
                        Spacer()
                        Text(item.1 ? "Unlocked" : "Locked")
                            .font(.subheadline.bold()).foregroundColor(.white)
                    }
                    .padding(12)
                    .background(item.1 ? Color(red: 0.06, green: 0.42, blue: 0.18)
                                       : Color(red: 0.12, green: 0.22, blue: 0.16))
                    .cornerRadius(14)
                }
            }
        }
    }

    private var historyCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                Text("🗂️ Recent Sessions").font(.title3.bold()).foregroundColor(.white)
                if sessions.isEmpty {
                    Text("Innum session illa. First plant start pannunga 🌱")
                        .font(.headline).foregroundColor(.white)
                }
                ForEach(Array(sessions.prefix(8))) { s in
                    HStack {
                        Text(s.completed ? "🌳" : "🥀").font(.title3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(s.category) — \(s.minutes) min")
                                .font(.headline).foregroundColor(.white)
                            Text(s.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.subheadline).foregroundColor(.white)
                        }
                        Spacer()
                        Text(s.completed ? "Done" : "Stopped")
                            .font(.subheadline.bold()).foregroundColor(.white)
                    }
                    .padding(12)
                    .background(Color(red: 0.08, green: 0.26, blue: 0.15))
                    .cornerRadius(14)
                }
            }
        }
    }

    private func tick() {
        guard running else { return }
        if remaining > 0 {
            remaining -= 1
            if remaining == 0 { complete() }
        }
    }
    private func toggle() {
        if remaining == 0 { remaining = totalSeconds }
        running.toggle()
        message = running ? "Focus mode ON — phone thodadheenga 📵"
                          : "Pause la irukku. Seekiram continue pannunga"
    }
    private func reset() {
        running = false
        remaining = totalSeconds
        message = "Ready? Oru plant valarkalam 🌱"
    }
    private func setMinutes(_ mins: Int) {
        guard !running else { return }
        totalSeconds = mins * 60
        remaining = totalSeconds
        message = "\(mins) nimisham — \(category) focus ready"
    }
    private func giveUp() {
        running = false
        sessions.insert(FocusSession(minutes: totalSeconds / 60, category: category,
                                     completed: false, date: Date()), at: 0)
        save()
        remaining = totalSeconds
        message = "Parava illa, adutha thadava kandippa mudiyum 💪"
    }
    private func complete() {
        running = false
        sessions.insert(FocusSession(minutes: totalSeconds / 60, category: category,
                                     completed: true, date: Date()), at: 0)
        save()
        message = "Maram valandhudhu! 🌳 Break time"
        showDone = true
    }
    private func save() {
        if let data = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(data, forKey: "thottam_sessions")
        }
    }
    private func load() {
        if let data = UserDefaults.standard.data(forKey: "thottam_sessions"),
           let decoded = try? JSONDecoder().decode([FocusSession].self, from: data) {
            sessions = decoded
        }
    }
}
