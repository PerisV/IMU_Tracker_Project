import SwiftUI

// MARK: - Glass panel / card

struct GlassPanel<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        content()
            .padding(22)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Palette.panelDark.opacity(0.84))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Palette.lineFaint, lineWidth: 1)
            )
    }
}

struct GlassCard<Content: View>: View {
    var onTap: (() -> Void)? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        let card = content()
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Palette.panelDark.opacity(0.84))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Palette.lineFaint, lineWidth: 1)
            )
        if let onTap {
            Button(action: onTap) { card }
                .buttonStyle(.plain)
        } else {
            card
        }
    }
}

// MARK: - KPI card

struct KpiCard: View {
    let value: String
    let label: String
    var accent: Color = Palette.teal

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(AppFont.metric)
                .foregroundStyle(Palette.textPrimary)
            Text(label.uppercased())
                .font(AppFont.label)
                .tracking(1.2)
                .foregroundStyle(Palette.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(
                    colors: [accent.opacity(0.16), Palette.panelDark.opacity(0.88)],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(accent.opacity(0.18), lineWidth: 1)
        )
    }
}

// MARK: - Glow dot

struct GlowDot: View {
    var color: Color = Palette.gold
    var glowColor: Color = Palette.gold.opacity(0.45)
    var size: CGFloat = 10

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(glowColor)
                    .frame(width: size * 1.8, height: size * 1.8)
                    .blur(radius: size * 0.6)
            )
    }
}

// MARK: - Buttons

struct TealButton: View {
    let title: String
    var systemImage: String? = nil
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title)
            }
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(enabled ? Palette.navy : Palette.textMuted)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20).padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(enabled
                          ? AnyShapeStyle(Palette.tealGradient)
                          : AnyShapeStyle(Palette.textMuted.opacity(0.3)))
            )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct CoralButton: View {
    let title: String
    var systemImage: String? = nil
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title)
            }
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(enabled ? Palette.navy : Palette.coral.opacity(0.4))
            .padding(.horizontal, 20).padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(enabled ? Palette.coral : Palette.coral.opacity(0.4))
            )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct GhostButton: View {
    let title: String
    var systemImage: String? = nil
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title)
            }
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(enabled ? Palette.textPrimary : Palette.textMuted)
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(enabled ? 0.05 : 0.02))
            )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

// MARK: - Tag chip

struct TagChip: View {
    let label: String
    let selected: Bool
    var enabled: Bool = true
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(label)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(selected ? Palette.navy : Palette.textMuted)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(selected ? Palette.teal : Color.white.opacity(0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(selected ? Palette.teal.opacity(0.3) : Palette.lineFaint,
                                lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

// MARK: - Session pill

enum PillVariant { case teal, gold, coral }

struct SessionPill: View {
    let text: String
    var variant: PillVariant = .teal

    var body: some View {
        let (bg, fg): (AnyShapeStyle, Color) = {
            switch variant {
            case .teal:  return (AnyShapeStyle(Palette.tealGradient), Palette.navy)
            case .gold:  return (AnyShapeStyle(LinearGradient(
                colors: [Palette.gold, Color(red: 1, green: 0.88, blue: 0.64)],
                startPoint: .leading, endPoint: .trailing)), Palette.navy)
            case .coral: return (AnyShapeStyle(Palette.coral), Palette.navy)
            }
        }()
        return Text(text)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .tracking(0.5)
            .foregroundStyle(fg)
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(Capsule().fill(bg))
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .tracking(1.4)
            .foregroundStyle(Palette.textMuted)
            .padding(.top, 8).padding(.bottom, 4)
    }
}

// MARK: - Load bar

struct LoadBar: View {
    let progress: Float

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.06))
                Capsule().fill(LinearGradient(
                    colors: [Palette.teal, Palette.blue],
                    startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * CGFloat(max(0, min(1, progress))))
            }
        }
        .frame(height: 10)
    }
}

// MARK: - Stat pair

struct StatPair: View {
    let label: String
    let value: String
    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.textPrimary)
            Text(label.uppercased())
                .font(AppFont.label)
                .foregroundStyle(Palette.textMuted)
                .multilineTextAlignment(.center)
        }
    }
}

// MARK: - Hero banner

struct HeroBanner<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        content()
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(LinearGradient(
                        colors: [
                            Palette.blue.opacity(0.15),
                            Palette.teal.opacity(0.14),
                            Palette.panelDark,
                        ],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .stroke(Palette.lineFaint, lineWidth: 1)
            )
    }
}

// MARK: - Brand mark

struct BrandMark: View {
    var showText: Bool = false
    var body: some View {
        HStack(spacing: 10) {
            Image("smartphysio")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(height: 36)
            if showText {
                VStack(alignment: .leading, spacing: 1) {
                    Text("SMART Physio")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.textPrimary)
                    Text("Sports Metrics and Rehab Training")
                        .font(.system(size: 9, weight: .regular, design: .rounded))
                        .foregroundStyle(Palette.textMuted)
                }
            }
        }
    }
}

// MARK: - Empty state

struct EmptyState: View {
    let title: String
    let subtitle: String
    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(AppFont.titleMedium)
                .foregroundStyle(Palette.textSoft)
            Text(subtitle)
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundStyle(Palette.textMuted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - Glass text field

struct GlassTextField: View {
    let title: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(AppFont.label)
                .tracking(1.2)
                .foregroundStyle(Palette.textMuted)
            TextField("", text: $text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .foregroundStyle(Palette.textPrimary)
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Palette.lineFaint, lineWidth: 1)
                )
        }
    }
}
