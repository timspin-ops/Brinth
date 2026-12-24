import SwiftUI

enum BrinthTab: Int, CaseIterable, Identifiable {
    case breathe
    case stillness
    case worlds
    case journal

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .breathe: return "Breathe"
        case .stillness: return "Timer"
        case .worlds: return "Worlds"
        case .journal: return "Journal"
        }
    }

    var systemImage: String {
        switch self {
        case .breathe: return "wind"
        case .stillness: return "circle.dotted"
        case .worlds: return "sparkles"
        case .journal: return "book.closed"
        }
    }
}

struct FloatingDock: View {
    @Binding var selectedTab: BrinthTab
    let accentColor: Color
    @Namespace private var pillNamespace

    var body: some View {
        HStack(spacing: 6) {
            ForEach(BrinthTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.80)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 16, weight: isSelected ? .semibold : .regular))
                        Text(tab.title)
                            .font(BrinthTheme.sans(10.5, weight: isSelected ? .semibold : .medium))
                    }
                    .foregroundStyle(isSelected ? BrinthTheme.inkPrimary : BrinthTheme.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(accentColor.opacity(0.22))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .strokeBorder(accentColor.opacity(0.42), lineWidth: 0.8)
                                }
                                .matchedGeometryEffect(id: "dockPill", in: pillNamespace)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .glassCard(cornerRadius: 28, strokeOpacity: 0.24)
        .padding(.horizontal, 20)
        .padding(.bottom, 6)
    }
}
