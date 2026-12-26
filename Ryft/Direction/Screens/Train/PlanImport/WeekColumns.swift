import SwiftUI

extension WeekStudio {
    func read(url: URL? = nil, example: Data? = nil, separator: Character? = nil) {
        guard !busy else { return }
        busy = true
        error = nil
        task = Task {
            defer { busy = false }
            do {
                let bytes: Data
                if let url { bytes = try await inputs.load(url) }
                else if let supplied = example ?? data { bytes = supplied }
                else { throw PlanCSV.Failure.file }
                guard inputs.current(), !Task.isCancelled else { return }
                if separator == nil { filename = url?.lastPathComponent ?? t("example") }
                data = bytes
                let parsed = try await inputs.read(bytes, separator)
                guard inputs.current(), !Task.isCancelled else { return }
                table = parsed
                mapped = nil
                if path.last != .columns { path.append(.columns) }
            } catch PlanCSV.Failure.alpha { error = "alpha" }
            catch PlanCSV.Failure.size { error = "size" }
            catch PlanCSV.Failure.format { error = "format" }
            catch PlanCSV.Failure.syntax { error = "syntax" }
            catch { self.error = "file" }
        }
    }

    var delimiters: some View {
        Menu {
            ForEach(PlanCSV.separators.indices, id: \.self) { i in
                Button(t("sep\(i)")) { read(separator: PlanCSV.separators[i]) }
            }
        } label: { Label(t("delimiter"), systemImage: "chevron.down").frame(minHeight: 44) }
    }

    @ViewBuilder var columns: some View {
        if let table {
            Text(String(t("map"))).font(.largeTitle.bold())
            Text(String(filename + " · \(table.records.count) " + t("rows"))).font(.caption)
            Text(String(t("map_info"))).weekCard()
            VStack(alignment: .leading, spacing: 10) {
                ForEach(PlanCSV.Field.allCases, id: \.rawValue) { field in
                    let i = field.rawValue
                    let label = t("col\(i)")
                    Text(String(label)).font(.subheadline.bold())
                    Picker(label, selection: Binding(get: { table.columns[i] }, set: { self.table?.columns[i] = $0 })) {
                        Text(String(t("default\(i)"))).tag(-1)
                        ForEach(table.header.indices, id: \.self) { index in
                            let used = table.columns.contains(index) && table.columns[i] != index
                            let title = table.header[index] + " · " + (table.records.first?.cells[index] ?? "")
                            Text(String((used ? "✓ " : "") + title)).tag(index)
                        }
                    }.frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .background(C.cloud, in: RoundedRectangle(cornerRadius: 12))
                }
                delimiters
            }.weekCard()
            let unused = table.header.indices.filter { !table.columns.contains($0) }.map { table.header[$0] }
            if !unused.isEmpty { Text(String(t("unused") + " " + unused.joined(separator: ", "))).font(.footnote) }
            if !table.valid { Text(String(t("mapping"))).bold() }
            action("check", disabled: !table.valid) {
                if mapped == table.columns {
                    path.append(.review)
                } else if !week.rows.isEmpty {
                    remap = true
                } else {
                    mapColumns()
                }
            }
        }
    }

    func mapColumns() {
        guard let table else { return }
        do {
            var next = try PlanWeek.mapped(table, locale: locale, fallback: t("fallback"), match: inputs.match)
            next.name = t("title")
            week = next
            undo = nil
            selected = week.days.first ?? ""
            mapped = table.columns
            revision += 1
            path.append(.review)
        } catch { self.error = "mapping" }
    }

    var unresolved: [WeekRow] { week.rows.filter { $0.problem != nil } }

    @ViewBuilder var review: some View {
        Text(String(t("review_title"))).font(.largeTitle.bold())
        let done = week.rows.count - unresolved.count
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(String("\(done) / \(week.rows.count)")).font(.largeTitle.bold())
                Spacer()
                Text(String("\(unresolved.count) " + t("open")))
            }
            ProgressView(value: Double(done), total: Double(max(1, week.rows.count))).tint(C.volt)
            Text(String(t("review_info"))).font(.footnote)
        }.foregroundStyle(C.pure).weekCard(C.carbon).accessibilityElement(children: .combine)
            .animation(quiet ? nil : .easeInOut(duration: 0.25), value: done)
        if inputs.checkout?.canEnter(.review) == true && unresolved.contains(where: { $0.move == nil && $0.suggestion == nil }) {
            action("ask", lime: false) { present(.review) }
        }
        ForEach(unresolved) { row in editLink(row) }
        DisclosureGroup(t("matched") + " · \(done)", isExpanded: $expanded) {
            ForEach(week.rows.filter { $0.problem == nil }) { row in editLink(row) }
        }.frame(minHeight: 44)
        if let first = unresolved.first {
            action("next") { editing = first }
        } else {
            action("see") {
                selected = week.days.first ?? ""
                path.append(.week)
            }
        }
    }

    func editLink(_ row: WeekRow) -> some View {
        Button { editing = row } label: {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(String(row.move?.name ?? row.original)).font(.headline)
                    if row.line > 0 { Text(String(t("line") + " \(row.line) · " + row.original)).font(.caption) }
                    Text(String("\(row.day) · \(row.sets) × \(row.reps) · \(row.rest) s")).font(.subheadline)
                    if let problem = row.problem { Text(String(t(problem))).bold() }
                    else if !row.targetValid { Text(String(t("target_missing"))).bold() }
                    else { Text(String(row.value + " " + t(row.target))).font(.caption) }
                }
                Spacer()
                Image(systemName: row.problem == nil ? "chevron.right" : "exclamationmark.triangle")
            }.multilineTextAlignment(.leading)
                .weekCard(row.problem == nil ? C.pure : DawnPalette.sun)
        }.buttonStyle(.plain).accessibilityIdentifier("week.row."+String(row.line))
    }
}
