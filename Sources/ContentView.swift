import SwiftUI
import HealthKit

// MARK: - Main Entry Point
// Create a new watchOS App in Xcode (File > New > Project > watchOS > App),
// replace ContentView.swift with this file, and run on your Apple Watch Ultra.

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

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { context in
            let now = context.date
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let dialSize = min(w, h) * 0.72

                ZStack {
                    Color.black.ignoresSafeArea()

                    VStack(spacing: 4) {
                        // Top Row: Battery | Day & DD/MM/YYYY | Heart Rate
                        HStack {
                            // Battery %
                            VStack(spacing: 1) {
                                Text("\(batteryPercentage())%")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(.green)
                                Text("BATT")
                                    .font(.system(size: 7, weight: .semibold))
                                    .foregroundColor(.gray)
                            }
                            .frame(width: 40)

                            Spacer()

                            // Day Name + DD/MM/YYYY
                            VStack(spacing: 0) {
                                Text(dayName(from: now))
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(Color(red: 0.96, green: 0.88, blue: 0.61))
                                Text(formattedDate(from: now))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color(white: 0.08))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color(red: 0.83, green: 0.69, blue: 0.22), lineWidth: 1)
                                    )
                            )

                            Spacer()

                            // Heart Rate
                            VStack(spacing: 1) {
                                Text("\(healthManager.heartRate)")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(.red)
                                Text("BPM")
                                    .font(.system(size: 7, weight: .semibold))
                                    .foregroundColor(.gray)
                            }
                            .frame(width: 40)
                        }
                        .padding(.horizontal, 6)

                        // Center Rolex-Style Analog Dial
                        ZStack {
                            // Emerald Sunburst Dial
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [
                                            Color(red: 0.05, green: 0.36, blue: 0.23),
                                            Color(red: 0.02, green: 0.16, blue: 0.10),
                                            Color.black
                                        ],
                                        center: .center,
                                        startRadius: 4,
                                        endRadius: dialSize / 2
                                    )
                                )
                                .overlay(
                                    Circle()
                                        .stroke(Color(red: 0.83, green: 0.69, blue: 0.22), lineWidth: 2)
                                )

                            // Hour Markers
                            ForEach(0..<12) { i in
                                let angle = Double(i) * 30.0
                                Group {
                                    if i == 0 {
                                        Image(systemName: "arrowtriangle.down.fill")
                                            .font(.system(size: 8))
                                            .foregroundColor(Color(red: 0.96, green: 0.88, blue: 0.61))
                                    } else if i == 3 || i == 9 {
                                        RoundedRectangle(cornerRadius: 1.5)
                                            .fill(Color.white)
                                            .frame(width: 4, height: 10)
                                    } else if i != 6 {
                                        Circle()
                                            .fill(Color.white)
                                            .frame(width: 5, height: 5)
                                    }
                                }
                                .offset(y: -(dialSize / 2 - 10))
                                .rotationEffect(.degrees(angle))
                            }

                            // Name + Crown
                            VStack(spacing: 1) {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 9))
                                    .foregroundColor(Color(red: 0.96, green: 0.88, blue: 0.61))
                                Text("OSAMA")
                                    .font(.system(size: 11, weight: .bold, design: .serif))
                                    .tracking(2)
                                    .foregroundColor(Color(red: 0.96, green: 0.88, blue: 0.61))
                                Text("ULTRA CHRONOMETER")
                                    .font(.system(size: 5, weight: .semibold))
                                    .foregroundColor(.gray)
                            }
                            .offset(y: -dialSize * 0.22)

                            // Left Sub-Dial: Steps
                            VStack(spacing: 0) {
                                Text("\(healthManager.steps)")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundColor(.green)
                                Text("STEPS")
                                    .font(.system(size: 6, weight: .semibold))
                                    .foregroundColor(.gray)
                            }
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Color.black.opacity(0.65)))
                            .overlay(Circle().stroke(Color(red: 0.83, green: 0.69, blue: 0.22), lineWidth: 0.8))
                            .offset(x: -dialSize * 0.24, y: 2)

                            // Right Sub-Dial: Tap to Start/Pause Chrono
                            VStack(spacing: 0) {
                                Text(formatChrono(chronoSeconds))
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundColor(.orange)
                                Text("CHRONO")
                                    .font(.system(size: 5.5, weight: .semibold))
                                    .foregroundColor(.gray)
                            }
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Color.black.opacity(0.65)))
                            .overlay(Circle().stroke(Color(red: 0.83, green: 0.69, blue: 0.22), lineWidth: 0.8))
                            .offset(x: dialSize * 0.24, y: 2)
                            .onTapGesture { chronoRunning.toggle() }
                            .onLongPressGesture {
                                chronoRunning = false
                                chronoSeconds = 0
                            }

                            // Bottom Sub-Dial: Tap to Cycle GMT City
                            let gmt = gmtCities[selectedGmtIndex]
                            VStack(spacing: 0) {
                                Text(gmt.code)
                                    .font(.system(size: 7, weight: .bold))
                                    .foregroundColor(Color(red: 0.96, green: 0.88, blue: 0.61))
                                Text(timeInZone(now, tzId: gmt.tz))
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.75)))
                            .offset(y: dialSize * 0.27)
                            .onTapGesture {
                                selectedGmtIndex = (selectedGmtIndex + 1) % gmtCities.count
                            }

                            // Analog Hands
                            WatchHandsView(date: now, dialSize: dialSize)
                        }
                        .frame(width: dialSize, height: dialSize)

                        // Bottom Strip: International Cities
                        HStack(spacing: 8) {
                            ForEach(gmtCities.prefix(4), id: \.code) { city in
                                VStack(spacing: 0) {
                                    Text(city.code)
                                        .font(.system(size: 7, weight: .bold))
                                        .foregroundColor(Color(red: 0.96, green: 0.88, blue: 0.61))
                                    Text(timeInZone(now, tzId: city.tz))
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .foregroundColor(.white)
                                }
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(white: 0.08)))
                    }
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
                .frame(width: 4, height: dialSize * 0.26)
                .offset(y: -dialSize * 0.13)
                .rotationEffect(.degrees(hr * 30))

            // Minute Hand
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white)
                .frame(width: 3, height: dialSize * 0.38)
                .offset(y: -dialSize * 0.19)
                .rotationEffect(.degrees(min * 6))

            // Sweeping Second Hand
            Rectangle()
                .fill(Color(red: 0.96, green: 0.88, blue: 0.61))
                .frame(width: 1.4, height: dialSize * 0.44)
                .offset(y: -dialSize * 0.18)
                .rotationEffect(.degrees(sec * 6))

            // Center Pin
            Circle()
                .fill(Color(red: 0.83, green: 0.69, blue: 0.22))
                .frame(width: 7, height: 7)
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
