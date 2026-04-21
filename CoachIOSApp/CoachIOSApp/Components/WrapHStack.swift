import SwiftUI

/// Simple flow layout replacement for Jetpack Compose FlowRow.
struct WrapHStack<Content: View>: View {
    let spacing: CGFloat
    let runSpacing: CGFloat
    @ViewBuilder var content: () -> Content

    init(spacing: CGFloat = 8,
         runSpacing: CGFloat = 8,
         @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.runSpacing = runSpacing
        self.content = content
    }

    var body: some View {
        _Flow(horizontalSpacing: spacing, verticalSpacing: runSpacing) {
            content()
        }
    }
}

private struct _Flow: Layout {
    var horizontalSpacing: CGFloat
    var verticalSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize,
                      subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = computeRows(maxWidth: maxWidth, subviews: subviews)
        let height = rows.map(\.height).reduce(0, +)
            + CGFloat(max(0, rows.count - 1)) * verticalSpacing
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: min(width, maxWidth), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize,
                       subviews: Subviews, cache: inout ()) {
        let rows = computeRows(maxWidth: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for idx in row.indices {
                let sub = subviews[idx]
                let s = sub.sizeThatFits(.unspecified)
                sub.place(at: CGPoint(x: x, y: y),
                          proposal: ProposedViewSize(width: s.width,
                                                     height: s.height))
                x += s.width + horizontalSpacing
            }
            y += row.height + verticalSpacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func computeRows(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for i in subviews.indices {
            let s = subviews[i].sizeThatFits(.unspecified)
            var last = rows[rows.count - 1]
            let added = last.indices.isEmpty
                ? s.width : last.width + horizontalSpacing + s.width
            if last.indices.isEmpty || added <= maxWidth {
                last.indices.append(i)
                last.width = added
                last.height = max(last.height, s.height)
                rows[rows.count - 1] = last
            } else {
                rows.append(Row(indices: [i], width: s.width, height: s.height))
            }
        }
        return rows
    }
}
