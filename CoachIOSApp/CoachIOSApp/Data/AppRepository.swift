import Foundation

final class AppRepository {
    private let url: URL
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted]
        return e
    }()
    private let decoder = JSONDecoder()

    init(fileName: String = "smart_physio_state.json") {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory,
                                           in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir,
                                                 withIntermediateDirectories: true)
        self.url = dir.appendingPathComponent(fileName)
    }

    func loadState() -> SavedAppState {
        guard let data = try? Data(contentsOf: url),
              let state = try? decoder.decode(SavedAppState.self, from: data) else {
            return SavedAppState()
        }
        return state
    }

    func saveState(_ state: SavedAppState) {
        guard let data = try? encoder.encode(state) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
