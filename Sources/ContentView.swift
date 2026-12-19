import SwiftUI
import HealthKit
import UserNotifications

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
    @AppStorage("use24HourLocal") private var use24HourLocal: Bool = true
    @AppStorage("prayerAlertsEnabled") private var prayerAlertsEnabled: Bool = true

    @State private var manualPrayerIndex: Int? = nil
    @State private var lastAlertKey: String = ""
    @State private var showCustomizeSheet = false

    private var theme: DialTheme {
        DialTheme(rawValue: themeIndex) ?? .emerald
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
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

                    // Tiny dashes framing the exact Apple Watch Ultra 49mm rounded screen curve
                    RoundedRectangle(cornerRadius: 52, style: .continuous)
                        .stroke(
                            theme.accentLight.opacity(0.75),
                            style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [2.5, 4.5])
                        )
                        .padding(4)
                        .ignoresSafeArea(.all)
                        .allowsHitTesting(false)

                    // Frameless floating luxury layout (all .thin typography)
                    VStack(spacing: 3) {
                        // ROW 1: Crown alone in top middle + OSAMA ALKAM right below it
                        ZStack(alignment: .topTrailing) {
                            VStack(spacing: 0) {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 15, weight: .thin))
                                    .foregroundColor(theme.accentLight)
                                Text("OSAMA ALKAM")
                                    .font(.system(size: 16, weight: .thin, design: .serif))
                                    .tracking(1.6)
                                    .foregroundColor(theme.accentLight)
                                    .minimumScaleFactor(0.8)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .onTapGesture {
                                themeIndex = (themeIndex + 1) % DialTheme.allCases.count
                            }

                            Button {
                                showCustomizeSheet = true
                            } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 12, weight: .thin))
                                    .foregroundColor(theme.accentLight.opacity(0.85))
                                    .padding(2)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 10)

                        // ROW 2: Day + DD/MM/YYYY — large thin full-width
                        HStack(spacing: 6) {
                            Text(dayName(from: now))
                                .font(.system(size: 24, weight: .thin, design: .rounded))
                                .foregroundColor(theme.accentLight)
                            Text(formattedDate(from: now))
                                .font(.system(size: 26, weight: .thin, design: .monospaced))
                                .foregroundColor(.white)
                        }
                        .fontWidth(.compressed)
                        .minimumScaleFactor(0.65)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)

                        // ROW 3: Battery % & Heart Rate BPM right below the Date
                        HStack {
                            HStack(spacing: 3) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 11, weight: .thin))
                                    .foregroundColor(.green)
                                Text("\(batteryPercentage())%")
                                    .font(.system(size: 15, weight: .thin, design: .rounded))
                                    .foregroundColor(.white)
                            }

                            Spacer()

                            HStack(spacing: 3) {
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 11, weight: .thin))
                                    .foregroundColor(.red)
                                Text("\(healthManager.heartRate) BPM")
                                    .font(.system(size: 15, weight: .thin, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .onTapGesture { healthManager.refresh() }
                        }
                        .padding(.horizontal, 4)

                        // ROW 4: HUGE single-line HH:mm:ss stretching edge-to-edge
                        (Text(hoursMinutesString(from: now))
                            .foregroundColor(.white)
                         + Text(secondsString(from: now))
                            .foregroundColor(theme.accentLight))
                        .font(.system(size: 90, weight: .thin, design: .rounded))
                        .fontWidth(.compressed)
                        .monospacedDigit()
                        .minimumScaleFactor(0.45)
                        .lineLimit(1)
                        .shadow(color: .black.opacity(0.65), radius: 2)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.horizontal, -14)
                        .onTapGesture {
                            use24HourLocal.toggle()
                        }

                        // ROW 5: Steps & Interactive Chrono (all .thin)
                        HStack {
                            VStack(spacing: 0) {
                                Text("STEPS")
                                    .font(.system(size: 10, weight: .thin))
                                    .foregroundColor(.green)
                                Text("\(healthManager.steps)")
                                    .font(.system(size: 17, weight: .thin, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .onTapGesture { healthManager.refresh() }

                            // Prayer Time (Amman, Jordan — tap to cycle all 5 prayers, long-press for next)
                            let prayer = currentPrayerDisplay(for: now)
                            VStack(spacing: 0) {
                                Text(prayer.name)
                                    .font(.system(size: 12, weight: .thin))
                                    .foregroundColor(theme.accentLight)
                                Text(prayer.time)
                                    .font(.system(size: 17, weight: .thin, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .onTapGesture {
                                if let idx = manualPrayerIndex {
                                    manualPrayerIndex = (idx + 1) % 5
                                } else {
                                    manualPrayerIndex = (PrayerTimeCalculator.nextPrayerIndex(for: now) + 1) % 5
                                }
                            }
                            .onLongPressGesture {
                                manualPrayerIndex = nil
                            }
                        }

                        // ROW 6: NYC Time Only (all .thin)
                        HStack(spacing: 6) {
                            Image(systemName: "globe.americas.fill")
                                .font(.system(size: 13, weight: .thin))
                                .foregroundColor(theme.accentLight)
                            Text("NYC")
                                .font(.system(size: 16, weight: .thin))
                                .foregroundColor(theme.accentLight)
                            Text(nycTimeString(from: now))
                                .font(.system(size: 19, weight: .thin, design: .monospaced))
                                .foregroundColor(.white)
                        }
                        .padding(.bottom, 2)
                        .onTapGesture {
                            use24HourNYC.toggle()
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .scaleEffect(0.90)
                }
            }
            .ignoresSafeArea(.all)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationBarHidden(true)
            .navigationBarBackButtonHidden(true)
        }
        .sheet(isPresented: $showCustomizeSheet) {
            CustomizeView(
                themeIndex: $themeIndex,
                use24HourLocal: $use24HourLocal,
                use24HourNYC: $use24HourNYC,
                prayerAlertsEnabled: $prayerAlertsEnabled
            )
        }
        .onChange(of: prayerAlertsEnabled) { _, enabled in
            if enabled {
                PrayerAlertManager.requestAndSchedule()
            } else {
                PrayerAlertManager.cancelAll()
            }
        }
        .onReceive(Timer.publish(every: 20, on: .main, in: .common).autoconnect()) { now in
            guard prayerAlertsEnabled else { return }
            if let key = PrayerAlertManager.checkForegroundTenMinAlert(for: now), key != lastAlertKey {
                lastAlertKey = key
                WKInterfaceDevice.current().play(.notification)
            }
        }
        .onAppear {
            WKInterfaceDevice.current().isBatteryMonitoringEnabled = true
            healthManager.requestAuthorization()
            if prayerAlertsEnabled {
                PrayerAlertManager.requestAndSchedule()
            }
        }
    }

    // MARK: - Helpers
    private func batteryPercentage() -> Int {
        let level = WKInterfaceDevice.current().batteryLevel
        return level < 0 ? 100 : Int(level * 100)
    }

    private func hoursMinutesString(from date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = use24HourLocal ? "HH:mm" : "h:mm"
        return f.string(from: date)
    }

    private func secondsString(from date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = use24HourLocal ? ":ss" : ":ss a"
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

    private func currentPrayerDisplay(for date: Date) -> (name: String, time: String) {
        let list = PrayerTimeCalculator.prayers(for: date)
        let idx = manualPrayerIndex ?? PrayerTimeCalculator.nextPrayerIndex(for: date)
        let item = list[idx % list.count]
        return (item.name, item.formatted)
    }
}

// MARK: - Offline Prayer Time Calculator (Amman, Jordan — 31.9539° N, 35.9106° E, UTC+3, Fajr/Isha 18°)
struct PrayerTimeCalculator {
    static let lat = 31.9539
    static let lon = 35.9106
    static let tzOffset = 3.0 // Asia/Amman (UTC+3)

    static func prayers(for date: Date) -> [(name: String, hours: Double, formatted: String)] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Amman") ?? .current
        let dayOfYear = Double(cal.ordinality(of: .day, in: .year, for: date) ?? 1)

        // Solar declination & equation of time
        let gamma = 2.0 * .pi / 365.0 * (dayOfYear - 1.0)
        let eqTime = 229.18 * (0.000075 + 0.001868 * cos(gamma) - 0.032077 * sin(gamma)
                               - 0.014615 * cos(2 * gamma) - 0.040849 * sin(2 * gamma))
        let decl = 0.006918 - 0.399912 * cos(gamma) + 0.070257 * sin(gamma)
                   - 0.006758 * cos(2 * gamma) + 0.000907 * sin(2 * gamma)
                   - 0.002697 * cos(3 * gamma) + 0.00148 * sin(3 * gamma)

        let dhuhr = 12.0 + tzOffset - (lon / 15.0) - (eqTime / 60.0)

        func hourAngle(altitudeDeg: Double) -> Double {
            let latRad = lat * .pi / 180.0
            let altRad = altitudeDeg * .pi / 180.0
            let cosH = (sin(altRad) - sin(latRad) * sin(decl)) / (cos(latRad) * cos(decl))
            let clamped = max(-1.0, min(1.0, cosH))
            return acos(clamped) * 180.0 / .pi / 15.0
        }

        let fajr = dhuhr - hourAngle(altitudeDeg: -18.0)
        let maghrib = dhuhr + hourAngle(altitudeDeg: -0.833)
        let isha = dhuhr + hourAngle(altitudeDeg: -18.0)

        // Shafi'i / Standard Asr (shadow = 1 + tan(|lat - decl|))
        let latRad = lat * .pi / 180.0
        let asrAlt = atan(1.0 / (1.0 + tan(abs(latRad - decl)))) * 180.0 / .pi
        let asr = dhuhr + hourAngle(altitudeDeg: asrAlt)

        return [
            ("الفجر", fajr, formatHours(fajr)),
            ("الظهر", dhuhr, formatHours(dhuhr)),
            ("العصر", asr, formatHours(asr)),
            ("المغرب", maghrib, formatHours(maghrib)),
            ("العشاء", isha, formatHours(isha))
        ]
    }

    static func nextPrayerIndex(for date: Date) -> Int {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Amman") ?? .current
        let comps = cal.dateComponents([.hour, .minute], from: date)
        let nowHours = Double(comps.hour ?? 0) + Double(comps.minute ?? 0) / 60.0
        let list = prayers(for: date)
        for (i, p) in list.enumerated() {
            if p.hours > nowHours { return i }
        }
        return 0 // Next day's Fajr
    }

    private static func formatHours(_ h: Double) -> String {
        let normalized = (h.truncatingRemainder(dividingBy: 24.0) + 24.0).truncatingRemainder(dividingBy: 24.0)
        let hh = Int(normalized)
        let mm = Int((normalized - Double(hh)) * 60.0)
        return String(format: "%02d:%02d", hh, mm)
    }
}

// MARK: - Rolex-Style Perimeter Ticks (Bottom NYC Area Kept Clear)
struct RectangularWatchTicks: View {
    let accentLight: Color
    let accentMid: Color

    var body: some View {
        Canvas { ctx, size in
            let cx = size.width / 2
            let cy = size.height / 2
            let halfW = size.width / 2 - 4
            let halfH = size.height / 2 - 4

            // 1. Fine minute dashes around perimeter (skip bottom 24...36 near NYC time)
            for i in 0..<60 {
                if i >= 24 && i <= 36 { continue }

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

            // 2. Rolex Hour Plots (skip 5, 6, 7 near bottom NYC area)
            let lumeFill = Color(red: 0.92, green: 0.98, blue: 0.96)
            for h in 0..<12 {
                if h == 5 || h == 6 || h == 7 { continue }

                let deg = Double(h) * 30.0 - 90.0
                let rad = deg * .pi / 180.0
                let dx = cos(rad)
                let dy = sin(rad)

                let tx = abs(dx) > 0.0001 ? (halfW - 9) / abs(dx) : .infinity
                let ty = abs(dy) > 0.0001 ? (halfH - 9) / abs(dy) : .infinity
                let t = min(tx, ty)
                let center = CGPoint(x: cx + dx * t, y: cy + dy * t)

                if h == 0 {
                    var tri = Path()
                    tri.move(to: CGPoint(x: center.x - 5.5, y: center.y - 4.5))
                    tri.addLine(to: CGPoint(x: center.x + 5.5, y: center.y - 4.5))
                    tri.addLine(to: CGPoint(x: center.x, y: center.y + 5.5))
                    tri.closeSubpath()
                    ctx.fill(tri, with: .color(lumeFill))
                    ctx.stroke(tri, with: .color(accentMid), lineWidth: 1.3)
                } else if h == 3 || h == 9 {
                    let rect = CGRect(x: center.x - 6, y: center.y - 2.6, width: 12, height: 5.2)
                    let baton = Path(roundedRect: rect, cornerRadius: 1.6)
                    ctx.fill(baton, with: .color(lumeFill))
                    ctx.stroke(baton, with: .color(accentMid), lineWidth: 1.2)
                } else {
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
    @Binding var use24HourLocal: Bool
    @Binding var use24HourNYC: Bool
    @Binding var prayerAlertsEnabled: Bool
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

                Toggle("Local 24-Hour", isOn: $use24HourLocal)
                    .font(.system(size: 13, weight: .semibold))

                Toggle("NYC 24-Hour", isOn: $use24HourNYC)
                    .font(.system(size: 13, weight: .semibold))

                Toggle("تنبيه الصلاة (-10 د)", isOn: $prayerAlertsEnabled)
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

// MARK: - Prayer Alert Manager (Vibrate 10 min before Dhuhr, Asr, Maghrib, Isha — Excludes Fajr)
enum PrayerAlertManager {
    private static let excludedPrayer = "الفجر"

    static func requestAndSchedule() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            scheduleTodayAndTomorrow()
        }
    }

    static func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    static func scheduleTodayAndTomorrow() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Amman") ?? .current
        let now = Date()

        for dayOffset in 0...1 {
            guard let targetDay = cal.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            let dayComps = cal.dateComponents([.year, .month, .day], from: targetDay)
            let prayers = PrayerTimeCalculator.prayers(for: targetDay)

            for p in prayers {
                if p.name == excludedPrayer { continue } // Exclude Fajr

                let alertHours = p.hours - (10.0 / 60.0) // 10 minutes before prayer
                let hh = Int(alertHours)
                let mm = Int((alertHours - Double(hh)) * 60.0)

                var triggerComps = dayComps
                triggerComps.hour = hh
                triggerComps.minute = mm
                triggerComps.second = 0

                if let fireDate = cal.date(from: triggerComps), fireDate > now {
                    let content = UNMutableNotificationContent()
                    content.title = "اقترب موعد صلاة \(p.name)"
                    content.body = "باقي ١٠ دقائق على صلاة \(p.name) (\(p.formatted))"
                    content.sound = .default

                    let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComps, repeats: false)
                    let id = "prayer_\(dayComps.year ?? 0)_\(dayComps.month ?? 0)_\(dayComps.day ?? 0)_\(p.name)"
                    center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                }
            }
        }
    }

    /// Returns a unique key if we are currently 10 minutes before Dhuhr/Asr/Maghrib/Isha (excludes Fajr)
    static func checkForegroundTenMinAlert(for date: Date) -> String? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Amman") ?? .current
        let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let nowMins = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)

        for p in PrayerTimeCalculator.prayers(for: date) {
            if p.name == excludedPrayer { continue }
            let prayerMins = Int((p.hours * 60.0).rounded())
            if nowMins == prayerMins - 10 {
                return "\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)-\(p.name)"
            }
        }
        return nil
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
