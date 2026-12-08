import Foundation

protocol NFCTagWriter {
    func write(tagID: UUID) async throws
}
