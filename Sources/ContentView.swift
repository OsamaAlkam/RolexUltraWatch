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
            return [Color(red: 0.06, green: 0.42, blue: 0.25), Color(red: 0.02, green: 0.18, blue: 0.10), Color(red: 0.01, green: 0.05, blue: 0.03)]
        case .obsidian:
            return [Color(red: 0.14, green: 0.16, blue: 0.20), Color(red: 0.05, green: 0.06, blue: 0.08), Color.black]
        case .royal:
            return [Color(red: 0.08, green: 0.25, blue: 0.55), Color(red: 0.03, green: 0.10, blue: 0.25), Color(red: 0.01, green: 0.03, blue: 0.08)]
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
                    // Edge-to-edge frameless sunburst dial filling the entire screen
                    RadialGradient(
                        colors: theme.bgColors,
                        center: .center,
                        startRadius: 6,
                        endRadius: max(w, h) * 0.68
                    )
                    .ignoresSafeArea(.all)

                    // Full-screen rectangular analog watch ticks (60 minute ticks + 12 bold hour ticks)
                    RectangularWatchTicks(
                        width: w,
                        height: h,
                        accentLight: theme.accentLight,
                        accentMid: theme.accentMid
                    )
                    .ignoresSafeArea(.all)

                    // Frameless floating luxury complications
                    VStack(spacing: 4) {
                        // ROW 1: Crown alone at top middle + OSAMA ALKAM right below it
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

                            // Subtle Customize Icon (top-right)
                            Button {
                                showCustomizeSheet = true
                            } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(theme.accentLight.opacity(0.85))
                                    .padding(4)
                            }
                            .buttonStyle(.plain)
                        }

                        // ROW 2: Battery % | Day + DD/MM/YYYY | Heart Rate BPM (Frameless)
                        HStack(spacing: 4) {
                            HStack(spacing: 2) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.green)
                                Text("\(batteryPercentage())%")
                                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                                    .foregroundColor(.white)
                            }

                            Spacer(minLength: 2)

                            HStack(spacing: 4) {
                                Text(dayName(from: now))
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(theme.accentLight)
                                Text(formattedDate(from: now))
                                    .font(.system(size: 13, weight: .heavy, design: .monospaced))
                                    .foregroundColor(.white)
                                    .minimumScaleFactor(0.75)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 2)

                            HStack(spacing: 2) {
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.red)
                                Text("\(healthManager.heartRate)")
                                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .onTapGesture { healthManager.refresh() }
                        }

                        // ROW 3: Big Local Digital Time
                        Text(localTimeString(from: now))
                            .font(.system(size: 34, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.75), radius: 2)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // ROW 4: Steps & Interactive Chrono (Frameless)
                        HStack {
                            VStack(spacing: 0) {
                                Text("STEPS")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundColor(.green)
                                Text("\(healthManager.steps)")
                                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .onTapGesture { healthManager.refresh() }

                            VStack(spacing: 0) {
                                Text(chronoRunning ? "CHRONO ●" : "CHRONO")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundColor(.orange)
                                Text(formatChrono(chronoSeconds))
                                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .onTapGesture { chronoRunning.toggle() }
                            .onLongPressGesture {
                                chronoRunning = false
                                chronoSeconds = 0
                            }
                        }

                        // ROW 5: NYC Time Only (Frameless, Tap to toggle 12h/24h)
                        HStack(spacing: 6) {
                            Image(systemName: "globe.americas.fill")
                                .font(.system(size: 13))
                                .foregroundColor(theme.accentLight)
                            Text("NYC")
                                .font(.system(size: 15, weight: .heavy))
                                .foregroundColor(theme.accentLight)
                            Text(nycTimeString(from: now))
                                .font(.system(size: 18, weight: .heavy, design: .monospaced))
                                .foregroundColor(.white)
                        }
                        .onTapGesture {
                            use24HourNYC.toggle()
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .offset(y: -2)

                    // Sweeping Analog Hands Overlay
                    if showAnalogHands {
                        WatchHandsView(
                            date: now,
                            dialSize: min(w, h) * 0.90,
                            accentLight: theme.accentLight,
                            accentMid: theme.accentMid
                        )
                        .offset(y: -2)
                        .allowsHitTesting(false)
                    }
                }
            }
            .ignoresSafeArea(.all)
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

// MARK: - Authentic Rolex-Style Ticks (Minute Dashes + Luminous Dots, Batons & 12 Triangle)
struct RectangularWatchTicks: View {
    let width: CGFloat
    let height: CGFloat
    let accentLight: Color
    let accentMid: Color

    var body: some View {
        Canvas { ctx, size in
            let cx = size.width / 2
            let cy = size.height / 2
            let halfW = size.width / 2 - 4
            let halfH = size.height / 2 - 4

            // 1. 60 fine minute/second dashes around the outer perimeter
            for i in 0..<60 {
                let deg = Double(i) * 6.0 - 90.0
                let rad = deg * .pi / 180.0
                let dx = cos(rad)
                let dy = sin(rad)

                let tx = abs(dx) > 0.0001 ? halfW / abs(dx) : .infinity
                let ty = abs(dy) > 0.0001 ? halfH / abs(dy) : .infinity
                let tOuter = min(tx, ty)

                let isHour = i % 5 == 0
                let dashLen: CGFloat = isHour ? 6 : 3.5
                let p1 = CGPoint(x: cx + dx * tOuter, y: cy + dy * tOuter)
                let p2 = CGPoint(x: cx + dx * (tOuter - dashLen), y: cy + dy * (tOuter - dashLen))

                var path = Path()
                path.move(to: p1)
                path.addLine(to: p2)

                ctx.stroke(
                    path,
                    with: .color(isHour ? accentLight.opacity(0.9) : accentMid.opacity(0.45)),
                    style: StrokeStyle(lineWidth: isHour ? 1.5 : 0.9, lineCap: .round)
                )
            }

            // 2. Rolex Hour Plots (12 = inverted triangle, 3/6/9 = batons, others = luminous dots)
            let lumeFill = Color(red: 0.92, green: 0.98, blue: 0.96)
            for h in 0..<12 {
                let deg = Double(h) * 30.0 - 90.0
                let rad = deg * .pi / 180.0
                let dx = cos(rad)
                let dy = sin(rad)

                let tx = abs(dx) > 0.0001 ? (halfW - 9) / abs(dx) : .infinity
                let ty = abs(dy) > 0.0001 ? (halfH - 9) / abs(dy) : .infinity
                let t = min(tx, ty)
                let center = CGPoint(x: cx + dx * t, y: cy + dy * t)

                if h == 0 {
                    // 12 o'clock inverted Rolex triangle
                    var tri = Path()
                    tri.move(to: CGPoint(x: center.x - 5.5, y: center.y - 4.5))
                    tri.addLine(to: CGPoint(x: center.x + 5.5, y: center.y - 4.5))
                    tri.addLine(to: CGPoint(x: center.x, y: center.y + 5.5))
                    tri.closeSubpath()
                    ctx.fill(tri, with: .color(lumeFill))
                    ctx.stroke(tri, with: .color(accentMid), lineWidth: 1.3)
                } else if h == 3 || h == 9 {
                    // 3 & 9 o'clock horizontal luminous baton dashes
                    let rect = CGRect(x: center.x - 6, y: center.y - 2.6, width: 12, height: 5.2)
                    let baton = Path(roundedRect: rect, cornerRadius: 1.6)
                    ctx.fill(baton, with: .color(lumeFill))
                    ctx.stroke(baton, with: .color(accentMid), lineWidth: 1.2)
                } else if h == 6 {
                    // 6 o'clock vertical luminous baton dash
                    let rect = CGRect(x: center.x - 2.6, y: center.y - 5.5, width: 5.2, height: 11)
                    let baton = Path(roundedRect: rect, cornerRadius: 1.6)
                    ctx.fill(baton, with: .color(lumeFill))
                    ctx.stroke(baton, with: .color(accentMid), lineWidth: 1.2)
                } else {
                    // 1, 2, 4, 5, 7, 8, 10, 11 o'clock luminous circular dots
                    let r: CGFloat = 3.6
                    let dot = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
                    ctx.fill(dot, with: .color(lumeFill))
                    ctx.stroke(dot, with: .color(accentMid), lineWidth: 1.2)
                }
            }
        }
        .allowsHitTesting(false)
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
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white.opacity(0.88))
                .shadow(color: .black.opacity(0.6), radius: 2)
                .frame(width: 4.5, height: dialSize * 0.25)
                .offset(y: -dialSize * 0.125)
                .rotationEffect(.degrees(hr * 30))

            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white.opacity(0.88))
                .shadow(color: .black.opacity(0.6), radius: 2)
                .frame(width: 3.2, height: dialSize * 0.37)
                .offset(y: -dialSize * 0.185)
                .rotationEffect(.degrees(min * 6))

            Rectangle()
                .fill(accentLight)
                .frame(width: 1.5, height: dialSize * 0.44)
                .offset(y: -dialSize * 0.18)
                .rotationEffect(.degrees(sec * 6))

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
