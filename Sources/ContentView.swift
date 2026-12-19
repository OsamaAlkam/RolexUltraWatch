import SwiftUI
import HealthKit

// MARK: - Rectangular Apple Watch Ultra × Rolex (Osama Edition)

struct ContentView: View {
    @StateObject private var healthManager = HealthManager()
    @State private var chronoRunning = false
    @State private var chronoSeconds = 0
    @State private var selectedGmtIndex = 0

    private let gmtCities: [(code: String, name: String, tz: String)] = [
        ("AMM", "AMMAN", "Asia/Amman"),
        ("LON", "LONDON", "Europe/London"),
        ("NYC", "NEW YORK", "America/New_York"),
        ("TYO", "TOKYO", "Asia/Tokyo"),
        ("DXB", "DUBAI", "Asia/Dubai")
    ]

    private let chronoTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private let goldLight = Color(red: 0.96, green: 0.88, blue: 0.61)
    private let goldMid = Color(red: 0.83, green: 0.69, blue: 0.22)

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { context in
            let now = context.date
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height

                ZStack {
                    // Full-bleed Rectangular Emerald Sunburst Dial
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 0.06, green: 0.38, blue: 0.24),
                                    Color(red: 0.02, green: 0.17, blue: 0.10),
                                    Color(red: 0.01, green: 0.06, blue: 0.04)
                                ],
                                center: .center,
                                startRadius: 8,
                                endRadius: max(w, h) * 0.62
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .stroke(
                                    LinearGradient(
                                        colors: [goldLight, goldMid, goldLight],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 2.5
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 23, style: .continuous)
                                .stroke(goldMid.opacity(0.45), lineWidth: 1)
                                .padding(5)
                        )
                        .ignoresSafeArea()

                    // Rectangular Perimeter Hour Markers
                    RectangularHourMarkers(width: w - 18, height: h - 18, goldLight: goldLight, goldMid: goldMid)

                    // Main Content Layout
                    VStack(spacing: 4) {
                        // Top Row: Battery | Day + DD/MM/YYYY | Heart Rate
                        HStack(spacing: 4) {
                            // Battery %
                            VStack(spacing: 0) {
                                Text("\(batteryPercentage())%")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(.green)
                                Text("BATT")
                                    .font(.system(size: 6.5, weight: .semibold))
                                    .foregroundColor(.gray)
                            }
                            .frame(width: 38)

                            Spacer(minLength: 2)

                            // Day Name + DD/MM/YYYY
                            VStack(spacing: 0) {
                                Text(dayName(from: now))
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundColor(goldLight)
                                Text(formattedDate(from: now))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 7)
                                    .fill(Color.black.opacity(0.65))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 7)
                                            .stroke(goldMid, lineWidth: 1)
                                    )
                            )

                            Spacer(minLength: 2)

                            // Heart Rate
                            VStack(spacing: 0) {
                                Text("\(healthManager.heartRate)")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(.red)
                                Text("BPM")
                                    .font(.system(size: 6.5, weight: .semibold))
                                    .foregroundColor(.gray)
                            }
                            .frame(width: 38)
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, 10)

                        // Crown & Name Engraving
                        VStack(spacing: 1) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 10))
                                .foregroundColor(goldLight)
                            Text("OSAMA")
                                .font(.system(size: 13, weight: .bold, design: .serif))
                                .tracking(2.5)
                                .foregroundColor(goldLight)
                            Text("OYSTER ULTRA • CHRONOMETER")
                                .font(.system(size: 5.5, weight: .semibold))
                                .tracking(1)
                                .foregroundColor(.white.opacity(0.65))
                        }
                        .padding(.top, 2)

                        Spacer()

                        // Middle Row: Steps | GMT | Chrono (Rectangular Luxury Sub-Frames)
                        HStack(spacing: 6) {
                            // Steps
                            VStack(spacing: 1) {
                                Text("\(healthManager.steps)")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(.green)
                                Text("STEPS")
                                    .font(.system(size: 6, weight: .semibold))
                                    .foregroundColor(.gray)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.55)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(goldMid.opacity(0.7), lineWidth: 0.8))

                            // Tap to Cycle GMT City
                            let gmt = gmtCities[selectedGmtIndex]
                            VStack(spacing: 1) {
                                Text(gmt.code)
                                    .font(.system(size: 7.5, weight: .bold))
                                    .foregroundColor(goldLight)
                                Text(timeInZone(now, tzId: gmt.tz))
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.65)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(goldMid, lineWidth: 0.9))
                            .onTapGesture {
                                selectedGmtIndex = (selectedGmtIndex + 1) % gmtCities.count
                            }

                            // Tap to Start/Pause Chrono, Long-Press to Reset
                            VStack(spacing: 1) {
                                Text(formatChrono(chronoSeconds))
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(.orange)
                                Text("CHRONO")
                                    .font(.system(size: 6, weight: .semibold))
                                    .foregroundColor(.gray)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.55)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(goldMid.opacity(0.7), lineWidth: 0.8))
                            .onTapGesture { chronoRunning.toggle() }
                            .onLongPressGesture {
                                chronoRunning = false
                                chronoSeconds = 0
                            }
                        }
                        .padding(.horizontal, 14)

                        // Bottom Strip: International Cities
                        HStack(spacing: 6) {
                            ForEach(gmtCities.prefix(4), id: \.code) { city in
                                VStack(spacing: 0) {
                                    Text(city.code)
                                        .font(.system(size: 7, weight: .bold))
                                        .foregroundColor(goldLight)
                                    Text(timeInZone(now, tzId: city.tz))
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(.white)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.72)))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(goldMid.opacity(0.5), lineWidth: 0.8))
                        .padding(.horizontal, 12)
                        .padding(.bottom, 10)
                    }

                    // Full-Dial Sweeping Analog Hands Centered on the Rectangular Face
                    WatchHandsView(date: now, dialSize: min(w, h) * 0.88)
                        .allowsHitTesting(false)
                }
            }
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

    private func formattedDate(from date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "dd/MM/yyyy"
        return f.string(from: date)
    }

    private func dayName(from date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "EEEE"
        return f.string(from: date).uppercased()
    }

    private func timeInZone(_ date: Date, tzId: String) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        f.timeZone = TimeZone(identifier: tzId)
        return f.string(from: date)
    }

    private func formatChrono(_ totalSeconds: Int) -> String {
        String(format: "%02d:%02d", (totalSeconds / 60) % 60, totalSeconds % 60)
    }
}

// MARK: - Rectangular Perimeter Hour Markers
struct RectangularHourMarkers: View {
    let width: CGFloat
    let height: CGFloat
    let goldLight: Color
    let goldMid: Color

    var body: some View {
        ZStack {
            // 3 o'clock & 9 o'clock luminous gold-trimmed batons
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(goldMid, lineWidth: 1))
                .frame(width: 11, height: 4.5)
                .offset(x: width / 2 - 8, y: 0)

            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(goldMid, lineWidth: 1))
                .frame(width: 11, height: 4.5)
                .offset(x: -(width / 2 - 8), y: 0)

            // Corner hour markers (1, 2, 4, 5, 7, 8, 10, 11)
            ForEach([30.0, 60.0, 120.0, 150.0, 210.0, 240.0, 300.0, 330.0], id: \.self) { deg in
                let rad = (deg - 90) * .pi / 180
                let dx = cos(rad)
                let dy = sin(rad)
                let scaleX = abs(dx) > 0.001 ? (width / 2 - 7) / abs(dx) : .infinity
                let scaleY = abs(dy) > 0.001 ? (height / 2 - 7) / abs(dy) : .infinity
                let t = min(scaleX, scaleY)

                Circle()
                    .fill(Color.white)
                    .overlay(Circle().stroke(goldMid, lineWidth: 1))
                    .frame(width: 5, height: 5)
                    .offset(x: dx * t, y: dy * t)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Analog Hands
struct WatchHandsView: View {
    let date: Date
    let dialSize: CGFloat

    var body: some View {
        let cal = Calendar.current
        let comps = cal.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
        let sec = Double(comps.second ?? 0) + Double(comps.nanosecond ?? 0) / 1_000_000_000
        let min = Double(comps.minute ?? 0) + sec / 60.0
        let hr = Double((comps.hour ?? 0) % 12) + min / 60.0

        ZStack {
            // Hour Hand
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.6), radius: 2)
                .frame(width: 4.5, height: dialSize * 0.27)
                .offset(y: -dialSize * 0.135)
                .rotationEffect(.degrees(hr * 30))

            // Minute Hand
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.6), radius: 2)
                .frame(width: 3.2, height: dialSize * 0.40)
                .offset(y: -dialSize * 0.20)
                .rotationEffect(.degrees(min * 6))

            // Sweeping Gold Second Hand
            Rectangle()
                .fill(Color(red: 0.96, green: 0.88, blue: 0.61))
                .frame(width: 1.5, height: dialSize * 0.46)
                .offset(y: -dialSize * 0.19)
                .rotationEffect(.degrees(sec * 6))

            // Center Gold Pin
            Circle()
                .fill(Color(red: 0.83, green: 0.69, blue: 0.22))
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
                self?.fetchLatestHeartRate()
                self?.fetchTodaySteps()
            }
        }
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
