import SwiftUI

struct SleepEntry: Identifiable, Codable {
    var id = UUID()
    var date: Date
    var bedtime: Date
    var wakeup: Date
    var quality: Int // 1-5 rating
    var notes: String

    var duration: TimeInterval {
        wakeup.timeIntervalSince(bedtime)
    }

    var durationHours: Double {
        duration / 3600
    }
}

class SleepLogStore: ObservableObject {
    @Published var entries: [SleepEntry] = []

    private let saveKey = "SleepLogEntries"

    init() {
        loadEntries()
    }

    func addEntry(_ entry: SleepEntry) {
        entries.insert(entry, at: 0)
        saveEntries()
    }

    func deleteEntry(at offsets: IndexSet) {
        entries.remove(atOffsets: offsets)
        saveEntries()
    }

    private func saveEntries() {
        if let encoded = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }

    private func loadEntries() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let decoded = try? JSONDecoder().decode([SleepEntry].self, from: data) {
            entries = decoded
        }
    }

    var averageDuration: Double {
        guard !entries.isEmpty else { return 0 }
        return entries.map { $0.durationHours }.reduce(0, +) / Double(entries.count)
    }

    var averageQuality: Double {
        guard !entries.isEmpty else { return 0 }
        return Double(entries.map { $0.quality }.reduce(0, +)) / Double(entries.count)
    }
}

struct ContentView: View {
    @StateObject private var store = SleepLogStore()
    @State private var showingAddEntry = false

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.1, green: 0.1, blue: 0.3), Color(red: 0.2, green: 0.1, blue: 0.4)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 20) {
                    // Stats Card
                    VStack(spacing: 15) {
                        HStack(spacing: 30) {
                            VStack {
                                Text("Avg Duration")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.7))
                                Text(String(format: "%.1fh", store.averageDuration))
                                    .font(.title2.bold())
                                    .foregroundColor(.white)
                            }

                            VStack {
                                Text("Avg Quality")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.7))
                                HStack(spacing: 2) {
                                    ForEach(1...5, id: \.self) { index in
                                        Image(systemName: Double(index) <= store.averageQuality ? "star.fill" : "star")
                                            .font(.caption)
                                            .foregroundColor(.yellow)
                                    }
                                }
                            }

                            VStack {
                                Text("Total Logs")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.7))
                                Text("\(store.entries.count)")
                                    .font(.title2.bold())
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(15)
                    .padding(.horizontal)

                    // Sleep Log List
                    if store.entries.isEmpty {
                        VStack(spacing: 20) {
                            Spacer()
                            Image(systemName: "moon.zzz.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.white.opacity(0.3))
                            Text("No sleep logs yet")
                                .font(.title3)
                                .foregroundColor(.white.opacity(0.7))
                            Text("Tap + to add your first entry")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.5))
                            Spacer()
                        }
                    } else {
                        List {
                            ForEach(store.entries) { entry in
                                SleepEntryRow(entry: entry)
                                    .listRowBackground(Color.white.opacity(0.1))
                                    .listRowSeparator(.hidden)
                            }
                            .onDelete(perform: store.deleteEntry)
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                    }
                }
            }
            .navigationTitle("Sleep Log")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddEntry = true }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                }
            }
            .sheet(isPresented: $showingAddEntry) {
                AddSleepEntryView(store: store)
            }
        }
    }
}

struct SleepEntryRow: View {
    let entry: SleepEntry

    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter
    }

    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(dateFormatter.string(from: entry.date))
                .font(.headline)
                .foregroundColor(.white)

            HStack {
                VStack(alignment: .leading) {
                    Text("Bedtime: \(timeFormatter.string(from: entry.bedtime))")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                    Text("Wake: \(timeFormatter.string(from: entry.wakeup))")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text(String(format: "%.1fh", entry.durationHours))
                        .font(.title3.bold())
                        .foregroundColor(.cyan)

                    HStack(spacing: 2) {
                        ForEach(1...5, id: \.self) { index in
                            Image(systemName: index <= entry.quality ? "star.fill" : "star")
                                .font(.caption2)
                                .foregroundColor(.yellow)
                        }
                    }
                }
            }

            if !entry.notes.isEmpty {
                Text(entry.notes)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 5)
    }
}

struct AddSleepEntryView: View {
    @ObservedObject var store: SleepLogStore
    @Environment(\.dismiss) var dismiss

    @State private var date = Date()
    @State private var bedtime = Calendar.current.date(bySettingHour: 22, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var wakeup = Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var quality = 3
    @State private var notes = ""

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.1, green: 0.1, blue: 0.3), Color(red: 0.2, green: 0.1, blue: 0.4)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                Form {
                    Section {
                        DatePicker("Date", selection: $date, displayedComponents: .date)
                        DatePicker("Bedtime", selection: $bedtime, displayedComponents: .hourAndMinute)
                        DatePicker("Wake Time", selection: $wakeup, displayedComponents: .hourAndMinute)
                    }
                    .listRowBackground(Color.white.opacity(0.1))

                    Section(header: Text("Sleep Quality")) {
                        HStack {
                            ForEach(1...5, id: \.self) { index in
                                Button(action: { quality = index }) {
                                    Image(systemName: index <= quality ? "star.fill" : "star")
                                        .font(.title2)
                                        .foregroundColor(.yellow)
                                }
                            }
                        }
                        .padding(.vertical, 5)
                    }
                    .listRowBackground(Color.white.opacity(0.1))

                    Section(header: Text("Notes (Optional)")) {
                        TextEditor(text: $notes)
                            .frame(height: 100)
                            .foregroundColor(.white)
                    }
                    .listRowBackground(Color.white.opacity(0.1))
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("New Sleep Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        let entry = SleepEntry(
                            date: date,
                            bedtime: bedtime,
                            wakeup: wakeup,
                            quality: quality,
                            notes: notes
                        )
                        store.addEntry(entry)
                        dismiss()
                    }
                    .foregroundColor(.cyan)
                    .bold()
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
