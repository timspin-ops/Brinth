import SwiftUI

struct ReflectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let entry: JournalEntry
    let world: SanctuaryWorld
    let onSave: (JournalEntry) -> Void
    let onDismissWithoutSaving: () -> Void

    @State private var selectedMood: MoodTag? = .grounded
    @State private var note: String = ""
    @State private var showShare = false

    var body: some View {
        ZStack {
            WorldBackdrop(world: world)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Capsule()
                    .fill(Color.white.opacity(0.28))
                    .frame(width: 40, height: 4)
                    .padding(.top, 12)

                VStack(spacing: 8) {
                    Text("A moment returned")
                        .font(BrinthTheme.serif(32, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                    Text("\(entry.ritualName) · \(entry.formattedDuration) · \(entry.cyclesCompleted) cycles")
                        .font(BrinthTheme.sans(13, weight: .medium))
                        .foregroundStyle(BrinthTheme.inkSecondary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("How do you feel?")
                        .font(BrinthTheme.sans(12, weight: .semibold))
                        .tracking(1.0)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 102), spacing: 10)], spacing: 10) {
                        ForEach(MoodTag.allCases) { mood in
                            let selected = selectedMood == mood
                            Button {
                                selectedMood = mood
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: mood.symbol)
                                        .font(.system(size: 12))
                                    Text(mood.label)
                                        .font(BrinthTheme.sans(13, weight: .medium))
                                }
                                .foregroundStyle(selected ? BrinthTheme.inkPrimary : BrinthTheme.inkSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .glassCard(
                                    cornerRadius: 16,
                                    tint: selected ? world.accentColor : .clear,
                                    strokeOpacity: selected ? 0.50 : 0.16
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 24)

                VStack(alignment: .leading, spacing: 10) {
                    Text("One quiet line (optional)")
                        .font(BrinthTheme.sans(12, weight: .semibold))
                        .tracking(1.0)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)

                    TextField("What softened just now?", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                        .font(BrinthTheme.serif(17, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                        .padding(16)
                        .glassCard(cornerRadius: 18)
                }
                .padding(.horizontal, 24)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        var saved = entry
                        saved.mood = selectedMood
                        saved.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(saved)
                        dismiss()
                    } label: {
                        Text("Save to Journal")
                            .font(BrinthTheme.sans(16, weight: .semibold))
                            .foregroundStyle(Color(red: 0.04, green: 0.07, blue: 0.09))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(world.accentColor, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        showShare = true
                    } label: {
                        Label("Preview Share Card", systemImage: "square.and.arrow.up")
                            .font(BrinthTheme.sans(14, weight: .semibold))
                            .foregroundStyle(BrinthTheme.inkPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .glassCard(cornerRadius: 24)
                    }
                    .buttonStyle(.plain)

                    Button("Skip") {
                        onDismissWithoutSaving()
                        dismiss()
                    }
                    .font(BrinthTheme.sans(13, weight: .medium))
                    .foregroundStyle(BrinthTheme.inkSecondary)
                    .padding(.top, 2)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
        .sheet(isPresented: $showShare) {
            var preview = entry
            preview.mood = selectedMood
            preview.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            return SharePreviewSheet(entry: preview, world: world)
                .presentationDetents([.large])
                .presentationCornerRadius(32)
        }
    }
}

struct SharePreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    let entry: JournalEntry
    let world: SanctuaryWorld
    @State private var renderedImage: Image?

    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.05, blue: 0.07).ignoresSafeArea()

            VStack(spacing: 20) {
                HStack {
                    Text("Sanctuary Card")
                        .font(BrinthTheme.serif(22, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                    Spacer()
                    Button("Done") { dismiss() }
                        .font(BrinthTheme.sans(15, weight: .semibold))
                        .foregroundStyle(world.accentColor)
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)

                ShareCardView(entry: entry, world: world)
                    .frame(width: 280, height: 498)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.45), radius: 30, y: 12)

                Spacer()

                if let renderedImage {
                    ShareLink(
                        item: renderedImage,
                        preview: SharePreview("Brinth — \(entry.ritualName)", image: renderedImage)
                    ) {
                        Label("Share Card", systemImage: "square.and.arrow.up")
                            .font(BrinthTheme.sans(16, weight: .semibold))
                            .foregroundStyle(Color(red: 0.04, green: 0.07, blue: 0.09))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(world.accentColor, in: Capsule())
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 28)
                }
            }
        }
        .task {
            let renderer = ImageRenderer(
                content: ShareCardView(entry: entry, world: world)
                    .frame(width: 360, height: 640)
            )
            renderer.scale = 3.0
            if let uiImage = renderer.uiImage {
                renderedImage = Image(uiImage: uiImage)
            }
        }
    }
}

struct ShareCardView: View {
    let entry: JournalEntry
    let world: SanctuaryWorld

    private var dateLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d · yyyy"
        return formatter.string(from: entry.date)
    }

    var body: some View {
        ZStack {
            world.fallbackGradient

            if let assetName = world.assetName {
                Image(assetName)
                    .resizable()
                    .scaledToFill()
            }

            LinearGradient(
                colors: [world.scrimTop, .black.opacity(0.28), world.scrimBottom],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(spacing: 0) {
                Text("BRINTH")
                    .font(BrinthTheme.sans(11, weight: .semibold))
                    .tracking(4.0)
                    .foregroundStyle(Color.white.opacity(0.80))
                    .padding(.top, 36)

                Spacer()

                Circle()
                    .strokeBorder(world.accentColor.opacity(0.55), lineWidth: 1.2)
                    .frame(width: 112, height: 112)
                    .overlay {
                        Circle()
                            .fill(world.accentColor.opacity(0.18))
                            .frame(width: 78, height: 78)
                    }

                Spacer()

                VStack(spacing: 8) {
                    Text(entry.ritualName)
                        .font(BrinthTheme.serif(28, weight: .regular))
                        .foregroundStyle(.white)

                    Text("\(entry.formattedDuration) of stillness")
                        .font(BrinthTheme.sans(13, weight: .medium))
                        .foregroundStyle(world.accentColor)

                    if !entry.note.isEmpty {
                        Text("“\(entry.note)”")
                            .font(BrinthTheme.serif(15, weight: .regular))
                            .italic()
                            .foregroundStyle(Color.white.opacity(0.88))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 26)
                            .padding(.top, 8)
                    }

                    Text(dateLabel)
                        .font(BrinthTheme.sans(10, weight: .medium))
                        .tracking(1.6)
                        .textCase(.uppercase)
                        .foregroundStyle(Color.white.opacity(0.60))
                        .padding(.top, 14)
                }
                .padding(.bottom, 38)
            }
        }
    }
}
