import SwiftUI

struct CoachView: View {
    @State private var vm = CoachViewModel()
    @State private var selectedTab: Int = 0
    @State private var toastMessage: String = ""
    @State private var toastId: UUID = UUID()

    private let tabs: [(String, String)] = [
        ("Devices", "sensor.tag.radiowaves.forward"),
        ("Athletes", "person.2"),
        ("Session", "figure.strengthtraining.traditional"),
        ("Live", "chart.bar.xaxis"),
        ("History", "clock.arrow.circlepath"),
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            Palette.backgroundGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                contentView
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                bottomBar
            }
            if !toastMessage.isEmpty {
                StatusToast(message: toastMessage)
                    .padding(.bottom, 96)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .id(toastId)
            }
        }
        .onChange(of: vm.ui.statusMessage) { _, msg in
            guard !msg.isEmpty else { return }
            toastMessage = msg
            toastId = UUID()
            Task {
                try? await Task.sleep(for: .seconds(3))
                withAnimation(.easeInOut(duration: 0.25)) {
                    if toastMessage == msg { toastMessage = "" }
                }
            }
        }
    }

    private var topBar: some View {
        HStack {
            BrandMark(showText: true)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Palette.navy)
    }

    @ViewBuilder private var contentView: some View {
        switch selectedTab {
        case 0: DevicesScreen(vm: vm)
        case 1: AthletesScreen(vm: vm)
        case 2: SessionScreen(vm: vm)
        case 3: LiveScreen(vm: vm)
        default: HistoryScreen(vm: vm)
        }
    }

    private var bottomBar: some View {
        HStack {
            ForEach(Array(tabs.enumerated()), id: \.offset) { idx, tab in
                let isSelected = selectedTab == idx
                Button {
                    selectedTab = idx
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: tab.1)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(isSelected ? Palette.teal : Palette.textMuted)
                        Text(tab.0)
                            .font(.system(size: 10, weight: isSelected ? .bold : .medium,
                                          design: .rounded))
                            .foregroundStyle(isSelected ? Palette.textPrimary : Palette.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(isSelected
                                  ? AnyShapeStyle(LinearGradient(
                                      colors: [Palette.teal.opacity(0.14),
                                               Palette.blue.opacity(0.12)],
                                      startPoint: .leading, endPoint: .trailing))
                                  : AnyShapeStyle(Color.clear)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(isSelected ? Palette.teal.opacity(0.4) : .clear,
                                    lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 8)
        .background(Palette.panelDark.opacity(0.92))
        .overlay(
            UnevenRoundedRectangle(
                cornerRadii: .init(topLeading: 24, topTrailing: 24),
                style: .continuous)
                .stroke(Palette.lineFaint, lineWidth: 1))
    }
}

struct StatusToast: View {
    let message: String
    var body: some View {
        Text(message)
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(Palette.textPrimary)
            .padding(.horizontal, 18).padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Palette.panelDark))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Palette.lineFaint, lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
            .padding(.horizontal, 20)
    }
}
