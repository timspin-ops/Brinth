import SwiftUI

struct JournalView: View {
    @EnvironmentObject private var store: SanctuaryStore
    @State private var shareEntry: JournalEntry?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Journal")
                        .font(BrinthTheme.serif(30, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                    Text("Private · stored only on device")
                        .font(BrinthTheme.sans(12, weight: .medium))
                        .tracking(1.0)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)
                }
                .padding(.top, 16)

                // Summary stats
                HStack(spacing: 12) {
                    statCard(value: "\(store.currentStreakDays)", label: "Day Streak")
                    statCard(value: "\(store.totalMinutes)", label: "Minutes")
                    statCard(value: "\(store.totalSessions)", label: "Sessions")
                }

                // 7-day calm rhythm chart
                VStack(alignment: .leading, spacing: 14) {
                    Text("Last 7 Days")
                        .font(BrinthTheme.sans(13, weight: .semibold))
                        .tracking(0.8)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)

                    let buckets = store.last7Days
                    let maxMins = max(5.0, buckets.map(\.minutes).max() ?? 5.0)

                    HStack(alignment: .bottom, spacing: 10) {
                        ForEach(buckets) { bucket in
                            VStack(spacing: 8) {
                                GeometryReader { geo in
                                    let ratio = CGFloat(bucket.minutes / maxMins)
                                    let barHeight = max(6, geo.size.height * ratio)
                                    VStack {
                                        Spacer()
                                        Capsule(style: .continuous)
                                            .fill(
                                                bucket.minutes > 0
                                                    ? store.selectedWorld.accentColor.opacity(bucket.isToday ? 0.95 : 0.65)
                                                    : Color.white.opacity(0.14)
                                            )
                                            .frame(height: barHeight)
                                    }
                                }
                                .frame(height: 82)

                                Text(bucket.label)
                                    .font(BrinthTheme.sans(11, weight: bucket.isToday ? .bold : .medium))
                                    .foregroundStyle(bucket.isToday ? BrinthTheme.inkPrimary : BrinthTheme.inkSecondary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(18)
                .glassCard(cornerRadius: 24)

                // Recent reflections
                VStack(alignment: .leading, spacing: 12) {
                    Text("Recent Moments")
                        .font(BrinthTheme.sans(13, weight: .semibold))
                        .tracking(0.8)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)

                    if store.entries.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "wind")
                                .font(.system(size: 26))
                                .foregroundStyle(store.selectedWorld.accentColor.opacity(0.7))
                            Text("Your quiet log begins with one breath.")
                                .font(BrinthTheme.serif(18, weight: .regular))
                                .foregroundStyle(BrinthTheme.inkPrimary)
                            Text("Complete a session to record your first moment.")
                                .font(BrinthTheme.sans(13))
                                .foregroundStyle(BrinthTheme.inkSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 34)
                        .glassCard(cornerRadius: 24)
                    } else {
                        ForEach(store.entries) { entry in
                            HStack(alignment: .top, spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 8) {
                                        Text(entry.ritualName)
                                            .font(BrinthTheme.serif(18, weight: .regular))
                                            .foregroundStyle(BrinthTheme.inkPrimary)
                                        if let mood = entry.mood {
                                            Text(mood.label)
                                                .font(BrinthTheme.sans(10.5, weight: .semibold))
                                                .foregroundStyle(store.selectedWorld.accentColor)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 3)
                                                .background(store.selectedWorld.accentColor.opacity(0.16), in: Capsule())
                                        }
                                    }

                                    Text("\(entry.formattedDuration) · \(formattedDate(entry.date))")
                                        .font(BrinthTheme.sans(12, weight: .medium))
                                        .foregroundStyle(BrinthTheme.inkSecondary)

                                    if !entry.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        Text("“\(entry.note)”")
                                            .font(BrinthTheme.serif(15, weight: .regular))
                                            .italic()
                                            .foregroundStyle(BrinthTheme.inkPrimary.opacity(0.88))
                                            .padding(.top, 2)
                                    }
                                }

                                Spacer()

                                Button {
                                    shareEntry = entry
                                } label: {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(BrinthTheme.inkSecondary)
                                        .padding(8)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(16)
                            .glassCard(cornerRadius: 20)
                            .contextMenu {
                                Button(role: .destructive) {
                                    withAnimation {
                                        store.deleteEntry(id: entry.id)
                                    }
                                } label: {
                                    Label("Delete Entry", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 108)
        }
        .sheet(item: $shareEntry) { entry in
            let w = SanctuaryWorld(rawValue: entry.worldID) ?? store.selectedWorld
            SharePreviewSheet(entry: entry, world: w)
                .presentationDetents([.large])
                .presentationCornerRadius(32)
        }
    }

    private func statCard(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(BrinthTheme.serif(28, weight: .regular))
                .foregroundStyle(BrinthTheme.inkPrimary)
            Text(label)
                .font(BrinthTheme.sans(11, weight: .medium))
                .tracking(0.6)
                .textCase(.uppercase)
                .foregroundStyle(BrinthTheme.inkSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .glassCard(cornerRadius: 20)
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
