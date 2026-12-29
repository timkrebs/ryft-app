import SwiftUI

extension DirectionAddActivity {
    func row(_ key: LocalizedStringKey, value: String, sport: DirectionActivity? = nil, editable: Bool = false,
             previousTitle: String? = nil) -> some View {
        let title = HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            if let sport { sport.tile(ink: DirectionColor.carbon) }
            Text(key, tableName: "Direction").directionText(.bodyLMedium)
        }
        let detail = rowDetail(value, sport: sport, previousTitle: previousTitle)
        return HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: DirectionSurfaceMetrics.tileGap) {
                    title
                    Spacer(minLength: 0)
                    detail
                }
                VStack(alignment: .leading, spacing: DirectionControlMetrics.supportingGap) {
                    title
                    detail.fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if editable {
                DirectionIconView(.right, size: DirectionSurfaceMetrics.settingsIcon)
                    .foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
            }
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.vertical, DirectionActivityMetrics.rowInset)
        .frame(minHeight: DirectionHeight.hitArea)
        .contentShape(Rectangle())
    }

    @ViewBuilder private func rowDetail(_ value: String, sport: DirectionActivity?, previousTitle: String?) -> some View {
        let text = Text(String(previousTitle ?? value)).directionText(.bodyM).foregroundStyle(DirectionColor.muted)
        if sport != nil {
            let reduceMotion = motion.reduceMotion
            text.contentTransition(.opacity)
                .animation(reduceMotion ? nil : DirectionMotion.Week.titleCrossfade(reduceMotion: false), value: previousTitle != nil)
        } else {
            text
        }
    }

    func times(_ form: DirectionActivityForm) -> some View {
        let duration = Duration.seconds(form.duration)
        let units = DirectionDetailFormat.activityDuration(duration, locale: locale)
        let spoken = duration.formatted(.units(allowed: [.hours, .minutes], width: .wide).locale(locale))
        return DirectionCard {
            VStack(spacing: 0) {
                time(.start, form: form)
                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                time(.end, form: form)
                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                let value = [units, form.nextDay].compactMap { $0 }.joined(separator: " ")
                let voice = Text(String([spoken, form.nextDay].compactMap { $0 }.joined(separator: " ")))
                let label = Text("workout_duration", tableName: "Direction")
                if let minutes = form.durationMinutes {
                    Button {
                        focus = nil
                        expanded = expanded == .duration ? nil : .duration
                    } label: { row("workout_duration", value: value, editable: true) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(label).accessibilityValue(voice)
                        .accessibilityIdentifier("addActivity.duration")
                    if expanded == .duration {
                        durationPresets(minutes, duration: duration)
                        DirectionDurationPicker(total: minutes, range: form.durationRange, title: label, idPrefix: "addActivity.duration")
                    }
                } else if let active = form.recordedActive {
                    recordedTime("recording_active_time", active, id: "active")
                    DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                    recordedTime("recording_pauses", form.duration - active, id: "pauses")
                    DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                    recordedTime("recording_total_time", form.duration, id: "duration")
                } else {
                    row("workout_duration", value: value)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(label).accessibilityValue(voice)
                        .accessibilityIdentifier("addActivity.duration")
                }
            }
        }
    }

    private func recordedTime(_ key: LocalizedStringKey, _ seconds: Double, id: String) -> some View {
        let spoken = Duration.seconds(Int(seconds)).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale))
        return row(key, value: DirectionWorkoutFormat.clock(seconds, padded: true))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(key, tableName: "Direction")).accessibilityValue(Text(String(spoken)))
            .accessibilityIdentifier("addActivity." + id)
    }

    private func durationPresets(_ selection: Binding<Int>, duration: Duration) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                ForEach([15, 30, 45, 60], id: \.self) { minutes in
                    let preset = Duration.seconds(minutes * 60)
                    let title = DirectionDetailFormat.activityDuration(preset, locale: locale)
                    let spoken = preset.formatted(.units(allowed: [.hours, .minutes], width: .wide).locale(locale))
                    DirectionFilterChip(Text(String(title)), selected: duration == preset, width: DirectionHeight.hitArea) {
                        selection.wrappedValue = minutes
                    }
                    .accessibilityLabel(Text(String(spoken)))
                    .accessibilityIdentifier("addActivity.duration.preset.\(minutes)")
                }
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
        }
    }

    @ViewBuilder private func time(_ endpoint: Endpoint, form: DirectionActivityForm) -> some View {
        let start = endpoint == .start
        let key: LocalizedStringKey = start ? "activity_start" : "activity_end"
        let id = start ? "addActivity.start" : "addActivity.end"
        let binding = start ? form.start : form.end
        let date = binding.wrappedValue
        let day = DirectionDetailFormat.dayLabel(date, locale: locale, calendar: calendar)
        let clock = DirectionDetailFormat.clock(calendar.dateComponents([.hour, .minute], from: date))
        let value = start || !calendar.isDate(date, inSameDayAs: form.start.wrappedValue) ? day + " · " + clock : clock
        if form.measured == nil {
            Button {
                focus = nil
                expanded = expanded == endpoint ? nil : endpoint
            } label: { row(key, value: value, editable: true) }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(key, tableName: "Direction"))
                .accessibilityValue(Text(String(value)))
                .accessibilityIdentifier(id)
            if expanded == endpoint {
                DatePicker(selection: binding, in: form.range, displayedComponents: [.date, .hourAndMinute]) {
                    Text(key, tableName: "Direction")
                }
                .datePickerStyle(.wheel).labelsHidden()
                .accessibilityIdentifier(id + ".picker")
            }
        } else {
            row(key, value: value).accessibilityElement(children: .combine)
        }
    }

    func issue(_ issue: DirectionActivityForm.Issue) -> some View {
        HStack(alignment: .top, spacing: DirectionSurfaceMetrics.iconGap) {
            DirectionStateDot(DirectionColor.strain, alignedTo: .labelMedium)
                .frame(height: max(DirectionActivityMetrics.dotSlot, DirectionTextStyle.labelMedium.scaledSize(for: size)))
            Text(String(issue.text)).directionText(.labelMedium)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(issue.id)
        }
        .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
    }

    @ViewBuilder func distanceField(_ distance: DirectionActivityForm.Distance) -> some View {
        Group {
            if let measured = distance.measuredValue {
                DirectionLabeledField("activity_distance", readout: measured)
                    .accessibilityIdentifier("addActivity.measuredDistance")
            } else {
                let spoken = [distance.value.wrappedValue, distance.spokenUnit].joined(separator: " ")
                let label = Text(distance.treadmill ? "recording_treadmill" : "activity_distance", tableName: "Direction")
                let shape = RoundedRectangle(cornerRadius: DirectionRadius.field, style: .circular)
                VStack(alignment: .leading, spacing: DirectionControlMetrics.tickGap) {
                    label.directionText(.smallMedium).foregroundStyle(DirectionColor.muted)
                        .fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
                    HStack(spacing: DirectionControlMetrics.supportingGap) {
                        let editing = focus == .distance
                        TextField(text: distance.value, prompt: Text(String(distance.placeholder))) { label }
                            .keyboardType(.decimalPad)
                            .focused($focus, equals: .distance)
                            .accessibilityValue(Text(String(spoken)))
                            .accessibilityIdentifier("addActivity.distance")
                            .foregroundStyle(editing ? DirectionColor.carbon : .clear)
                            .overlay(alignment: .leading) {
                                if !editing && !distance.value.wrappedValue.isEmpty {
                                    Text(String(distance.value.wrappedValue + " " + distance.unit))
                                        .lineLimit(1).allowsHitTesting(false).accessibilityHidden(true)
                                }
                            }
                        if editing || distance.value.wrappedValue.isEmpty {
                            Text(String(distance.unit)).accessibilityHidden(true)
                        }
                    }
                    .directionText(.button)
                }
                .padding(.horizontal, DirectionControlMetrics.textInset)
                .padding(.vertical, DirectionControlMetrics.fieldLabelTop)
                .frame(maxWidth: .infinity, minHeight: DirectionControlMetrics.fieldHeight, alignment: .leading)
                .background(DirectionColor.pure, in: shape)
                .overlay { shape.strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
                .contentShape(Rectangle())
                .onTapGesture { focus = .distance }
            }
        }
        .padding(.trailing, 2 * (DirectionSpacing.controlPadding - DirectionSpacing.cardPadding))
        if let warning = distance.warning { issue(warning) }
    }

    func effort(_ form: DirectionActivityForm) -> some View {
        let binding = form.effort
        let value = binding.wrappedValue
        let range = 1...10
        let label = Text("activity_effort", tableName: "Direction")
        return DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                layout {
                    label.directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let value {
                        let rating = DirectionDetailFormat.integer(value, locale: locale) + " " + DirectionEffortScale.maximum(range, locale: locale)
                        Text(String(rating)).directionText(.labelStrong).fixedSize()
                    }
                }
                .accessibilityHidden(true)
                DirectionEffortScale(value: value.map(Double.init), range: range, clear: { binding.wrappedValue = nil }) {
                    binding.wrappedValue = $0
                }
                .accessibilityLabel(label)
                .accessibilityValue(Text(String(form.spokenEffort)))
                .accessibilityActions {
                    if value != nil {
                        Button { binding.wrappedValue = nil } label: { Text("activity_clear", tableName: "Direction") }
                    }
                }
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.top, DirectionSpacing.cardPadding)
            .padding(.bottom, DirectionControlMetrics.tickGap)
        }
    }

    @ViewBuilder func notes(_ form: DirectionActivityForm) -> some View {
        let label = Text("workout_notes", tableName: "Direction")
        TextField(text: form.notes, prompt: label.foregroundColor(DirectionColor.muted), axis: .vertical) { label }
            .lineLimit(3...6)
            .directionText(.bodyL)
            .focused($focus, equals: .notes)
            .accessibilityIdentifier("addActivity.notes")
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .frame(minHeight: DirectionHeight.hitArea, alignment: .top)
            .padding(.top, DirectionSpacing.cardPadding)
            .frame(maxWidth: .infinity, minHeight: DirectionActivityMetrics.notesHeight, alignment: .topLeading)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.banner, style: .circular))
            .contentShape(Rectangle())
            .onTapGesture { focus = .notes }
        if let count = form.notesCount {
            VStack(alignment: .trailing) {
                if let message = form.notesMessage { Text(String(message)) }
                Text(String(count)).monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .directionText(.caption)
        }
    }
}
