import Foundation

/// A single, repeating week. File bytes and original text never enter the training outbox.
struct PlanCSV: Sendable {
    enum Failure: Error { case file, syntax, format, size, alpha, mapping }
    enum Field: Int, CaseIterable {
        case day, exercise, sets, reps, rest

        var aliases: [String] {
            switch self {
            case .day: ["tag", "trainingstag", "day", "workout", "session"]
            case .exercise: ["ubung", "ubungsname", "exercise", "exercisename"]
            case .sets: ["satze", "sets"]
            case .reps: ["wdh", "wiederholungen", "reps", "repetitions"]
            case .rest: ["pauses", "pause", "rest", "restseconds", "rests"]
            }
        }
    }

    struct Record: Sendable {
        let line: Int
        let cells: [String]
    }

    let header: [String]
    let records: [Record]
    let separator: Character
    var columns: [Int]
    static let separators: [Character] = [";", ",", "\t"]

    static func key(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .filter { $0.isLetter || $0.isNumber }
    }

    var valid: Bool {
        let chosen = columns.filter { $0 >= 0 }
        return columns.count == Field.allCases.count && columns[1] >= 0 && Set(chosen).count == chosen.count
            && chosen.allSatisfy(header.indices.contains)
    }

    static func read(_ data: Data, delimiter: Character? = nil, bytes: Int, line: Int, rows: Int) throws -> Self {
        guard data.count <= bytes else { throw Failure.size }
        guard !data.isEmpty, var text = String(data: data, encoding: .utf8), !text.contains("\0") else { throw Failure.file }
        if text.first == "\u{FEFF}" { text.removeFirst() }
        text = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        let first = text.prefix { $0 != "\n" }
        guard first.utf8.count <= line else { throw Failure.size }
        let choices = delimiter.map { [$0] } ?? separators
        let candidates = choices.compactMap { sep -> (Character, Int)? in
            guard let count = try? split(String(first), sep, line, 1).first?.cells.count else { return nil }
            return (sep, count)
        }.sorted { $0.1 > $1.1 }
        guard let best = candidates.first, best.1 == 1 || candidates.dropFirst().first?.1 != best.1 else { throw Failure.syntax }
        var table = try split(text, best.0, line, rows + 1)
        guard table.count > 1 else { throw Failure.file }
        let header = table.removeFirst().cells
        guard table.allSatisfy({ $0.cells.count == header.count }) else { throw Failure.syntax }
        let names = header.map(key)
        let foreign = ["week", "woche", "plan", "planname", "workoutdate", "date", "datum", "set", "satz", "setnumber", "sessionid"]
        guard !names.contains(where: foreign.contains) else { throw Failure.format }
        let columns = Field.allCases.map { field in
            let indices = names.indices.filter { field.aliases.contains(names[$0]) }
            return indices.count == 1 ? indices[0] : -1
        }
        return Self(header: header, records: table, separator: best.0, columns: columns)
    }

    private static func split(_ text: String, _ sep: Character, _ limit: Int, _ maxRows: Int) throws -> [Record] {
        var result: [Record] = []
        var fields: [String] = []
        var value = ""
        var quoted = false
        var closed = false
        var line = 1
        var start = 1
        var length = 0
        for char in text + "\n" {
            if char != "\n" || quoted { length += char.utf8.count }
            guard length <= limit, result.count <= maxRows else { throw Failure.size }
            if char == "\n" { line += 1 }
            if quoted {
                if char == "\"" { quoted = false; closed = true } else { value.append(char) }
            } else if char == sep || char == "\n" {
                fields.append(value.trimmingCharacters(in: .whitespacesAndNewlines))
                value = ""
                closed = false
                if char == "\n" {
                    if length > 0 { result.append(Record(line: start, cells: fields)) }
                    fields = []
                    start = line
                    length = 0
                }
            } else if char == "\"" {
                guard closed || value.isEmpty else { throw Failure.syntax }
                if closed { value.append(char) }
                closed = false
                quoted = true
            } else {
                guard !closed else { throw Failure.syntax }
                value.append(char)
            }
        }
        guard !quoted else { throw Failure.syntax }
        guard result.count <= maxRows else { throw Failure.size }
        return result
    }
}
