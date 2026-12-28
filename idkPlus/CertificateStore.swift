import Foundation
import Combine

final class CertificateStore: ObservableObject {
    static let shared = CertificateStore()
    @Published var certificates: [Certificate] = []
    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("certificates.json")
    }()

    init() { load() }

    func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        certificates = (try? JSONDecoder().decode([Certificate].self, from: data)) ?? []
    }
    func save() {
        if let data = try? JSONEncoder().encode(certificates) {
            try? data.write(to: fileURL, options: [.atomic, .completeFileProtection])
        }
    }
    func add(_ cert: Certificate) { certificates.append(cert); save() }
    func remove(_ cert: Certificate) { certificates.removeAll { $0.id == cert.id }; save() }
}