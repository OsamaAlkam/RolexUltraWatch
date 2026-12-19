import SwiftUI
import HealthKit

// MARK: - Dial Themes
enum DialTheme: Int, CaseIterable {
    case emerald = 0
    case obsidian = 1
    case royal = 2
    case nightRed = 3

    var name: String {
        switch self {
        case .emerald: return "EMERALD"
        case .obsidian: return "OBSIDIAN"
        case .royal: return "ROYAL"
        case .nightRed: return "NIGHT"
        }
    }

    var bgColors: [Color] {
        switch self {
        case .emerald:
            return [Color(red: 0.06, green: 0.42, blue: 0.25), Color(red: 0.02, green: 0.18, blue: 0.10), Color(red: 0.01, green: 0.06, blue: 0.04)]
        case .obsidian:
            return [Color(red: 0.15, green: 0.17, blue: 0.21), Color(red: 0.06, green: 0.07, blue: 0.09), Color.black]
        case .royal:
            return [Color(red: 0.08, green: 0.25, blue: 0.55), Color(red: 0.04, green: 0.11, blue: 0.27), Color(red: 0.01, green: 0.04, blue: 0.10)]
        case .nightRed:
            return [Color(red: 0.18, green: 0.02, blue: 0.02), Color(red: 0.07, green: 0.01, blue: 0.01), Color.black]
        }
    }

    var accentLight: Color {
        self == .nightRed ? Color(red: 1.0, green: 0.35, blue: 0.35) : Color(red: 0.96, green: 0.88, blue: 0.61)
    }

    var accentMid: Color {
        self == .nightRed ? Color(red: 0.85, green: 0.15, blue: 0.15) : Color(red: 0.83, green: 0.69, blue: 0.22)
    }
}

// MARK: - Main Watch Face View
struct ContentView: View {
    @StateObject private var healthManager = HealthManager()
    @AppStorage("selectedTheme") private var themeIndex: Int = 0
    @AppStorage("use24HourNYC") private var use24HourNYC: Bool = true
    @AppStorage("showAnalogHands") private var showAnalogHands: Bool = true

    @State private var chronoRunning = false
    @State private var chronoSeconds = 0
    @State private var showCustomizeSheet = false

    private let chronoTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var theme: DialTheme {
        DialTheme(rawValue: themeIndex) ?? .emerald
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { context in
            let now = context.date
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height

                ZStack {
                    // Full-bleed Rectangular Luxury Dial
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: theme.bgColors,
                                center: .center,
                                startRadius: 6,
                                endRadius: max(w, h) * 0.65
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(
                                    LinearGradient(
                                        colors: [theme.accentLight, theme.accentMid, theme.accentLight],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 2.5
                                )
                        )
                        .ignoresSafeArea()

                    // Tight, zero-waste full-screen layout
                    VStack(spacing: 4) {
                        // ROW 1: Crown alone in top middle + OSAMA ALKAM right below it (tap to cycle theme)
                        ZStack(alignment: .topTrailing) {
                            VStack(spacing: 1) {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(theme.accentLight)
                                Text("OSAMA ALKAM")
                                    .font(.system(size: 15, weight: .bold, design: .serif))
                                    .tracking(1.4)
                                    .foregroundColor(theme.accentLight)
                                    .minimumScaleFactor(0.8)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .onTapGesture {
                                themeIndex = (themeIndex + 1) % DialTheme.allCases.count
                            }

                            // Customize Button tucked cleanly in top-right
                            Button {
                                showCustomizeSheet = true
                            } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(theme.accentLight)
                                    .frame(width: 26, height: 24)
                                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.black.opacity(0.6)))
                                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(theme.accentMid.opacity(0.8), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }

                        // ROW 2: Battery % | Day + DD/MM/YYYY | Heart Rate BPM
                        HStack(spacing: 4) {
                            // Battery
                            HStack(spacing: 2) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.green)
                                Text("\(batteryPercentage())%")
                                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 5)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.6)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.accentMid.opacity(0.6), lineWidth: 1))

                            // Day + DD/MM/YYYY
                            HStack(spacing: 4) {
                                Text(dayName(from: now))
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(theme.accentLight)
                                Text(formattedDate(from: now))
                                    .font(.system(size: 12, weight: .heavy, design: .monospaced))
                                    .foregroundColor(.white)
                                    .minimumScaleFactor(0.75)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.6)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.accentMid, lineWidth: 1))

                            // Heart Rate (Tap to refresh)
                            HStack(spacing: 2) {
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.red)
                                Text("\(healthManager.heartRate)")
                                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 5)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.6)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.accentMid.opacity(0.6), lineWidth: 1))
                            .onTapGesture {
                                healthManager.refresh()
                            }
                        }

                        // ROW 3: Big Local Digital Time (always readable, pairs with analog hands)
                        Text(localTimeString(from: now))
                            .font(.system(size: 32, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.7), radius: 2)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // ROW 4: Steps & Interactive Sports Chronograph
                        HStack(spacing: 6) {
                            // Steps (Tap to refresh)
                            VStack(spacing: 1) {
                                Text("STEPS")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.green)
                                Text("\(healthManager.steps)")
                                    .font(.system(size: 15, weight: .heavy, design: .monospaced))
                                    .foregroundColor(.white)
                                    .minimumScaleFactor(0.75)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.62)))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.accentMid.opacity(0.75), lineWidth: 1))
                            .onTapGesture {
                                healthManager.refresh()
                            }

                            // Chrono (Tap: Start/Pause, Long-Press: Reset)
                            VStack(spacing: 1) {
                                Text(chronoRunning ? "CHRONO ●" : "CHRONO")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.orange)
                                Text(formatChrono(chronoSeconds))
                                    .font(.system(size: 15, weight: .heavy, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.62)))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(chronoRunning ? Color.orange : theme.accentMid.opacity(0.75), lineWidth: 1.2))
                            .onTapGesture { chronoRunning.toggle() }
                            .onLongPressGesture {
                                chronoRunning = false
                                chronoSeconds = 0
                            }
                        }

                        // ROW 5: NYC Time Only (Tap to toggle 12h/24h)
                        HStack {
                            HStack(spacing: 5) {
                                Image(systemName: "globe.americas.fill")
                                    .font(.system(size: 13))
                                    .foregroundColor(theme.accentLight)
                                Text("NYC")
                                    .font(.system(size: 14, weight: .heavy))
                                    .foregroundColor(theme.accentLight)
                            }
                            Spacer()
                            Text(nycTimeString(from: now))
                                .font(.system(size: 17, weight: .heavy, design: .monospaced))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 11).fill(Color.black.opacity(0.75)))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(theme.accentMid, lineWidth: 1.2))
                        .onTapGesture {
                            use24HourNYC.toggle()
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .offset(y: -26)

                    // Optional Sweeping Analog Hands Overlay
                    if showAnalogHands {
                        WatchHandsView(date: now, dialSize: min(w, h) * 0.86, accentLight: theme.accentLight, accentMid: theme.accentMid)
                            .offset(y: -26)
                            .allowsHitTesting(false)
                    }
                }
            }
        }
        .sheet(isPresented: $showCustomizeSheet) {
            CustomizeView(
                themeIndex: $themeIndex,
                use24HourNYC: $use24HourNYC,
                showAnalogHands: $showAnalogHands
            )
        }
        .onReceive(chronoTimer) { _ in
            if chronoRunning { chronoSeconds += 1 }
        }
        .onAppear {
            WKInterfaceDevice.current().isBatteryMonitoringEnabled = true
            healthManager.requestAuthorization()
        }
    }

    // MARK: - Helpers
    private func batteryPercentage() -> Int {
        let level = WKInterfaceDevice.current().batteryLevel
        return level < 0 ? 100 : Int(level * 100)
    }

    private func localTimeString(from date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: date)
    }

    private func formattedDate(from date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "dd/MM/yyyy"
        return f.string(from: date)
    }

    private func dayName(from date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return f.string(from: date).uppercased()
    }

    private func nycTimeString(from date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = use24HourNYC ? "HH:mm" : "h:mm a"
        f.timeZone = TimeZone(identifier: "America/New_York")
        return f.string(from: date)
    }

    private func formatChrono(_ totalSeconds: Int) -> String {
        String(format: "%02d:%02d", (totalSeconds / 60) % 60, totalSeconds % 60)
    }
}

// MARK: - Customization Sheet
struct CustomizeView: View {
    @Binding var themeIndex: Int
    @Binding var use24HourNYC: Bool
    @Binding var showAnalogHands: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text("CUSTOMIZE")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.yellow)

                // Dial Theme Picker
                VStack(alignment: .leading, spacing: 6) {
                    Text("Dial Color")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.gray)
                    ForEach(DialTheme.allCases, id: \.rawValue) { t in
                        Button {
                            themeIndex = t.rawValue
                        } label: {
                            HStack {
                                Circle()
                                    .fill(t.bgColors[0])
                                    .overlay(Circle().stroke(t.accentMid, lineWidth: 1.5))
                                    .frame(width: 16, height: 16)
                                Text(t.name)
                                    .font(.system(size: 13, weight: .bold))
                                Spacer()
                                if themeIndex == t.rawValue {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                Toggle("Analog Hands", isOn: $showAnalogHands)
                    .font(.system(size: 13, weight: .semibold))

                Toggle("NYC 24-Hour", isOn: $use24HourNYC)
                    .font(.system(size: 13, weight: .semibold))

                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
            }
            .padding()
        }
    }
}

// MARK: - Analog Hands
struct WatchHandsView: View {
    let date: Date
    let dialSize: CGFloat
    let accentLight: Color
    let accentMid: Color

    var body: some View {
        let cal = Calendar.current
        let comps = cal.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
        let sec = Double(comps.second ?? 0) + Double(comps.nanosecond ?? 0) / 1_000_000_000
        let min = Double(comps.minute ?? 0) + sec / 60.0
        let hr = Double((comps.hour ?? 0) % 12) + min / 60.0

        ZStack {
            // Hour Hand
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white.opacity(0.85))
                .shadow(color: .black.opacity(0.6), radius: 2)
                .frame(width: 4.5, height: dialSize * 0.25)
                .offset(y: -dialSize * 0.125)
                .rotationEffect(.degrees(hr * 30))

            // Minute Hand
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white.opacity(0.85))
                .shadow(color: .black.opacity(0.6), radius: 2)
                .frame(width: 3.2, height: dialSize * 0.37)
                .offset(y: -dialSize * 0.185)
                .rotationEffect(.degrees(min * 6))

            // Sweeping Second Hand
            Rectangle()
                .fill(accentLight)
                .frame(width: 1.5, height: dialSize * 0.44)
                .offset(y: -dialSize * 0.18)
                .rotationEffect(.degrees(sec * 6))

            // Center Pin
            Circle()
                .fill(accentMid)
                .frame(width: 8, height: 8)
                .overlay(Circle().stroke(Color.black.opacity(0.5), lineWidth: 1))
        }
    }
}

// MARK: - HealthKit Manager (Heart Rate & Steps)
final class HealthManager: ObservableObject {
    private let store = HKHealthStore()
    @Published var heartRate: Int = 72
    @Published var steps: Int = 0

    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable(),
              let hrType = HKObjectType.quantityType(forIdentifier: .heartRate),
              let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) else { return }

        store.requestAuthorization(toShare: [], read: [hrType, stepType]) { [weak self] ok, _ in
            if ok {
                self?.refresh()
            }
        }
    }

    func refresh() {
        fetchLatestHeartRate()
        fetchTodaySteps()
    }

    private func fetchLatestHeartRate() {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate) else { return }
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        let query = HKSampleQuery(sampleType: hrType, predicate: nil, limit: 1, sortDescriptors: [sort]) { [weak self] _, samples, _ in
            guard let sample = samples?.first as? HKQuantitySample else { return }
            let bpm = sample.quantity.doubleValue(for: HKUnit(from: "count/min"))
            DispatchQueue.main.async { self?.heartRate = Int(bpm.rounded()) }
        }
        store.execute(query)
    }

    private func fetchTodaySteps() {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return }
        let start = Calendar.current.startOfDay(for: Date())
        let pred = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        let query = HKStatisticsQuery(quantityType: stepType, quantitySamplePredicate: pred, options: .cumulativeSum) { [weak self] _, stats, _ in
            let total = stats?.sumQuantity()?.doubleValue(for: .count()) ?? 0
            DispatchQueue.main.async { self?.steps = Int(total) }
        }
        store.execute(query)
    }
}
