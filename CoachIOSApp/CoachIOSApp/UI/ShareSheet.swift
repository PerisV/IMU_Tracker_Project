import SwiftUI
import UIKit

/// UIKit bridge for the iOS system share sheet (UIActivityViewController).
/// Mirrors Android's `Intent.ACTION_SEND` + chooser used by `ReportExporter`.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    var excluded: [UIActivity.ActivityType]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: items,
                                          applicationActivities: nil)
        vc.excludedActivityTypes = excluded
        return vc
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController,
                                context: Context) {}
}
