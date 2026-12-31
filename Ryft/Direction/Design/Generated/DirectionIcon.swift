// Regenerate with make direction-icons.
import SwiftUI

enum DirectionIcon: String, CaseIterable {
    case left
    case right
    case down
    case up
    case x
    case plus
    case check
    case more
    case dot
    case dumbbell
    case bowl
    case fork
    case scan
    case drop
    case note
    case sparkle
    case moon
    case pulse
    case wind
    case gauge
    case clock
    case heart
    case run
    case walk
    case bike
    case bell
    case shield
    case lock
    case user
    case watch
    case phone
    case link
    case target
    case mountain
    case flame
    case leaf
    case grain
    case fruit
    case fish
    case book
    case sliders
    case globe
    case star
    case chat
    case doc
    case chart
    case bed
    case sun
    case calendar
    case search
    case info
    case camera
    case bolt
    case download
    case logout
    case sort
    case home
    case zzz
    case thermo
    case share
    case scale
    case rise
    case expand
    case minus
    case go
    case external
    case descend
    case undo
    case retry
    case sync
    case merge
    case send
    case sendUp
    case doneCircle
    case selected
    case verified
    case checkbox
    case emptyBox
    case circle
    case record
    case half
    case pending
    case remove
    case add
    case clear
    case options
    case backspace
    case edit
    case write
    case trash
    case copy
    case play
    case pause
    case pauseCircle
    case stop
    case skip
    case list
    case checklist
    case clipboard
    case grid
    case hash
    case alarm
    case timer
    case history
    case deadline
    case sand
    case nap
    case night
    case battery
    case alertBell
    case mute
    case code
    case readCode
    case mail
    case visible
    case hidden
    case notice
    case error
    case warning
    case syncAlert
    case help
    case folder
    case scheduled
    case draft
    case inbox
    case cloudUp
    case local
    case offline
    case wifi
    case waves
    case desktop
    case server
    case pass
    case connect
    case privacy
    case account
    case approval
    case accountAlert
    case brain
    case health
    case report
    case noHeart
    case energy
    case medical
    case location
    case map
    case flag
    case trophy
    case settings
    case plates
    case stand
    case open
    case lift
    case kettle
    case climb
    case cool
    case core
    case cross
    case stretch
    case interval
    case hike
    case indoorBike
    case pilates
    case swim
    case racket
    case row
    case nordic
    case ski
    case board
    case soccer
    case stairs
    case tennis
    case yoga
    case photo
    case radio
    case watchSync
    case ring
    case band
    case trail
    case treadmill
    case mtb
    case gravel
    case mixed
    case oats
    case supper

    var hasFill: Bool {
        switch self {
        case .more, .dot, .gauge, .run, .walk, .bike, .fish: true
        case .info, .thermo, .selected, .record, .half, .options, .play: true
        case .pause, .stop, .skip, .list, .timer, .deadline, .alertBell: true
        case .notice, .error, .warning, .syncAlert, .help, .folder, .draft: true
        case .offline, .wifi, .waves, .server, .pass, .accountAlert, .stand: true
        case .open, .lift, .climb, .cool, .core, .cross, .stretch: true
        case .interval, .hike, .indoorBike, .pilates, .swim, .racket, .row: true
        case .nordic, .ski, .board, .stairs, .yoga, .photo, .radio: true
        case .watchSync, .trail, .treadmill: true
        default: false
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch self {
        case .left:
            path.move(to: CGPoint(x: 12.6, y: 3.9))
            path.addLine(to: CGPoint(x: 6.9, y: 9))
            path.addQuadCurve(to: CGPoint(x: 6.9, y: 11), control: CGPoint(x: 6, y: 10))
            path.addLine(to: CGPoint(x: 12.6, y: 16.1))
        case .right:
            path.move(to: CGPoint(x: 7.4, y: 3.9))
            path.addLine(to: CGPoint(x: 13.1, y: 9))
            path.addQuadCurve(to: CGPoint(x: 13.1, y: 11), control: CGPoint(x: 14, y: 10))
            path.addLine(to: CGPoint(x: 7.4, y: 16.1))
        case .down:
            path.move(to: CGPoint(x: 3.9, y: 7.4))
            path.addLine(to: CGPoint(x: 9, y: 13))
            path.addQuadCurve(to: CGPoint(x: 11, y: 13), control: CGPoint(x: 10, y: 14))
            path.addLine(to: CGPoint(x: 16.1, y: 7.4))
        case .up:
            path.move(to: CGPoint(x: 10, y: 17))
            path.addLine(to: CGPoint(x: 10, y: 3))
            path.move(to: CGPoint(x: 4.6, y: 8.3))
            path.addLine(to: CGPoint(x: 10, y: 3))
            path.addLine(to: CGPoint(x: 15.4, y: 8.3))
        case .x:
            path.move(to: CGPoint(x: 4.4, y: 4.4))
            path.addLine(to: CGPoint(x: 15.6, y: 15.6))
            path.move(to: CGPoint(x: 4.4, y: 15.6))
            path.addLine(to: CGPoint(x: 15.6, y: 4.4))
        case .plus:
            path.move(to: CGPoint(x: 3.2, y: 10))
            path.addLine(to: CGPoint(x: 16.8, y: 10))
            path.move(to: CGPoint(x: 10, y: 3.2))
            path.addLine(to: CGPoint(x: 10, y: 16.8))
        case .check:
            path.move(to: CGPoint(x: 2.8, y: 10.1))
            path.addLine(to: CGPoint(x: 7.1, y: 14.5))
            path.addQuadCurve(to: CGPoint(x: 8.4, y: 14.4), control: CGPoint(x: 7.8, y: 15.1))
            path.addLine(to: CGPoint(x: 17.3, y: 4.9))
        case .more:
            path.addEllipse(in: CGRect(x: 3.2, y: 9.2, width: 1.6, height: 1.6))
            path.addEllipse(in: CGRect(x: 9.2, y: 9.2, width: 1.6, height: 1.6))
            path.addEllipse(in: CGRect(x: 15.2, y: 9.2, width: 1.6, height: 1.6))
        case .dot:
            path.addEllipse(in: CGRect(x: 7.6, y: 7.6, width: 4.8, height: 4.8))
        case .dumbbell:
            path.move(to: CGPoint(x: 2.2, y: 12.5))
            path.addLine(to: CGPoint(x: 5.1, y: 17.5))
            path.move(to: CGPoint(x: 3.2, y: 9.5))
            path.addLine(to: CGPoint(x: 8.2, y: 18.1))
            path.move(to: CGPoint(x: 6.1, y: 13.1))
            path.addLine(to: CGPoint(x: 13.9, y: 6.9))
            path.move(to: CGPoint(x: 11.8, y: 1.9))
            path.addLine(to: CGPoint(x: 16.8, y: 10.5))
            path.move(to: CGPoint(x: 14.9, y: 2.5))
            path.addLine(to: CGPoint(x: 17.8, y: 7.5))
        case .bowl:
            path.move(to: CGPoint(x: 2, y: 9.3))
            path.addLine(to: CGPoint(x: 18, y: 9.3))
            path.addCurve(to: CGPoint(x: 10, y: 16.4), control1: CGPoint(x: 17.3, y: 14.6), control2: CGPoint(x: 14.8, y: 16.4))
            path.addCurve(to: CGPoint(x: 2, y: 9.3), control1: CGPoint(x: 5.4, y: 16.4), control2: CGPoint(x: 2.7, y: 14.3))
            path.closeSubpath()
            path.move(to: CGPoint(x: 6.8, y: 17.2))
            path.addLine(to: CGPoint(x: 13.2, y: 17.2))
            path.move(to: CGPoint(x: 5, y: 6.5))
            path.addQuadCurve(to: CGPoint(x: 9.1, y: 4.9), control: CGPoint(x: 6, y: 4.5))
            path.move(to: CGPoint(x: 10, y: 9))
            path.addCurve(to: CGPoint(x: 17, y: 2.5), control1: CGPoint(x: 10.8, y: 5), control2: CGPoint(x: 13.5, y: 2.9))
            path.addQuadCurve(to: CGPoint(x: 15.5, y: 6.4), control: CGPoint(x: 17.1, y: 4.8))
        case .fork:
            path.move(to: CGPoint(x: 2.5, y: 2.4))
            path.addLine(to: CGPoint(x: 2.5, y: 6.8))
            path.addQuadCurve(to: CGPoint(x: 5.7, y: 9.5), control: CGPoint(x: 2.5, y: 9.5))
            path.addQuadCurve(to: CGPoint(x: 8.9, y: 6.8), control: CGPoint(x: 8.9, y: 9.5))
            path.addLine(to: CGPoint(x: 8.9, y: 2.4))
            path.move(to: CGPoint(x: 5.7, y: 2.4))
            path.addLine(to: CGPoint(x: 5.7, y: 17.7))
            path.move(to: CGPoint(x: 16.4, y: 17.7))
            path.addLine(to: CGPoint(x: 16.4, y: 2.3))
            path.addCurve(to: CGPoint(x: 12, y: 11), control1: CGPoint(x: 13.7, y: 3.7), control2: CGPoint(x: 12.2, y: 7.2))
            path.addLine(to: CGPoint(x: 16.4, y: 11))
        case .scan:
            path.move(to: CGPoint(x: 2, y: 7))
            path.addLine(to: CGPoint(x: 2, y: 5))
            path.addQuadCurve(to: CGPoint(x: 4.5, y: 2.5), control: CGPoint(x: 2, y: 2.5))
            path.addLine(to: CGPoint(x: 7, y: 2.5))
            path.move(to: CGPoint(x: 13, y: 2.5))
            path.addLine(to: CGPoint(x: 18, y: 2.5))
            path.addLine(to: CGPoint(x: 16.3, y: 6.5))
            path.move(to: CGPoint(x: 18, y: 13))
            path.addLine(to: CGPoint(x: 18, y: 15))
            path.addQuadCurve(to: CGPoint(x: 15.5, y: 17.5), control: CGPoint(x: 18, y: 17.5))
            path.addLine(to: CGPoint(x: 13, y: 17.5))
            path.move(to: CGPoint(x: 7, y: 17.5))
            path.addLine(to: CGPoint(x: 4.5, y: 17.5))
            path.addQuadCurve(to: CGPoint(x: 2, y: 15), control: CGPoint(x: 2, y: 17.5))
            path.addLine(to: CGPoint(x: 2, y: 13))
            path.move(to: CGPoint(x: 4.9, y: 10))
            path.addLine(to: CGPoint(x: 15.1, y: 10))
        case .drop:
            path.move(to: CGPoint(x: 11, y: 1.8))
            path.addCurve(to: CGPoint(x: 16.6, y: 12), control1: CGPoint(x: 10.8, y: 5.3), control2: CGPoint(x: 16.6, y: 8.3))
            path.addCurve(to: CGPoint(x: 10, y: 18.1), control1: CGPoint(x: 16.6, y: 15.7), control2: CGPoint(x: 13.7, y: 18.1))
            path.addCurve(to: CGPoint(x: 3.4, y: 12), control1: CGPoint(x: 6.4, y: 18.1), control2: CGPoint(x: 3.4, y: 15.5))
            path.addCurve(to: CGPoint(x: 11, y: 1.8), control1: CGPoint(x: 3.4, y: 8.3), control2: CGPoint(x: 8, y: 4))
            path.closeSubpath()
            path.move(to: CGPoint(x: 6.7, y: 12.4))
            path.addQuadCurve(to: CGPoint(x: 8.8, y: 14.8), control: CGPoint(x: 6.8, y: 14.3))
        case .note:
            path.move(to: CGPoint(x: 13.5, y: 2.7))
            path.addLine(to: CGPoint(x: 5.4, y: 2.7))
            path.addQuadCurve(to: CGPoint(x: 3, y: 5.1), control: CGPoint(x: 3, y: 2.7))
            path.addLine(to: CGPoint(x: 3, y: 15))
            path.addQuadCurve(to: CGPoint(x: 5.4, y: 17.4), control: CGPoint(x: 3, y: 17.4))
            path.addLine(to: CGPoint(x: 11.4, y: 17.4))
            path.addLine(to: CGPoint(x: 17, y: 11.8))
            path.addLine(to: CGPoint(x: 17, y: 6.3))
            path.move(to: CGPoint(x: 11.4, y: 17.4))
            path.addLine(to: CGPoint(x: 11.4, y: 14))
            path.addQuadCurve(to: CGPoint(x: 13.6, y: 11.8), control: CGPoint(x: 11.4, y: 11.8))
            path.addLine(to: CGPoint(x: 17, y: 11.8))
            path.move(to: CGPoint(x: 6.7, y: 6.7))
            path.addLine(to: CGPoint(x: 12, y: 6.7))
            path.move(to: CGPoint(x: 6.7, y: 9.8))
            path.addLine(to: CGPoint(x: 8.5, y: 9.8))
        case .sparkle:
            path.move(to: CGPoint(x: 8, y: 3.4))
            path.addCurve(to: CGPoint(x: 14.8, y: 10.5), control1: CGPoint(x: 8.6, y: 8.1), control2: CGPoint(x: 9.9, y: 9.5))
            path.addCurve(to: CGPoint(x: 8, y: 17.7), control1: CGPoint(x: 10.4, y: 11.3), control2: CGPoint(x: 8.8, y: 12.6))
            path.addCurve(to: CGPoint(x: 1.6, y: 10.5), control1: CGPoint(x: 7, y: 12.7), control2: CGPoint(x: 5.9, y: 11.4))
            path.addCurve(to: CGPoint(x: 8, y: 3.4), control1: CGPoint(x: 6, y: 9.6), control2: CGPoint(x: 7.2, y: 8.3))
            path.closeSubpath()
            path.move(to: CGPoint(x: 15.8, y: 1.8))
            path.addLine(to: CGPoint(x: 15.8, y: 6.4))
            path.move(to: CGPoint(x: 13.5, y: 4.1))
            path.addLine(to: CGPoint(x: 18.1, y: 4.1))
        case .moon:
            path.move(to: CGPoint(x: 16.7, y: 12.5))
            path.addCurve(to: CGPoint(x: 8.7, y: 2.4), control1: CGPoint(x: 10.6, y: 14.2), control2: CGPoint(x: 5.8, y: 8.4))
            path.addCurve(to: CGPoint(x: 2.1, y: 10), control1: CGPoint(x: 4.8, y: 2.9), control2: CGPoint(x: 2.1, y: 6))
            path.addCurve(to: CGPoint(x: 10, y: 17.9), control1: CGPoint(x: 2.1, y: 14.4), control2: CGPoint(x: 5.8, y: 17.9))
            path.addQuadCurve(to: CGPoint(x: 16.7, y: 12.5), control: CGPoint(x: 15.1, y: 17.9))
            path.closeSubpath()
            path.move(to: CGPoint(x: 14.8, y: 3.2))
            path.addLine(to: CGPoint(x: 14.8, y: 7.9))
            path.move(to: CGPoint(x: 12.5, y: 5.6))
            path.addLine(to: CGPoint(x: 17.2, y: 5.6))
        case .pulse:
            path.move(to: CGPoint(x: 1.5, y: 10.5))
            path.addLine(to: CGPoint(x: 5, y: 10.5))
            path.addLine(to: CGPoint(x: 8.1, y: 3))
            path.addLine(to: CGPoint(x: 11.3, y: 17))
            path.addLine(to: CGPoint(x: 14.2, y: 8.5))
            path.addLine(to: CGPoint(x: 15.3, y: 10.5))
            path.addLine(to: CGPoint(x: 18.5, y: 10.5))
        case .wind:
            path.move(to: CGPoint(x: 2, y: 7))
            path.addLine(to: CGPoint(x: 10.7, y: 7))
            path.addCurve(to: CGPoint(x: 10.9, y: 2), control1: CGPoint(x: 14, y: 7), control2: CGPoint(x: 14, y: 2))
            path.addQuadCurve(to: CGPoint(x: 8.6, y: 3.6), control: CGPoint(x: 9, y: 2))
            path.move(to: CGPoint(x: 1.5, y: 10.2))
            path.addLine(to: CGPoint(x: 15, y: 10.2))
            path.addCurve(to: CGPoint(x: 16.1, y: 4.5), control1: CGPoint(x: 19.2, y: 10.2), control2: CGPoint(x: 19.2, y: 4.5))
            path.move(to: CGPoint(x: 4.3, y: 13.5))
            path.addLine(to: CGPoint(x: 11.2, y: 13.5))
            path.addCurve(to: CGPoint(x: 11.2, y: 18), control1: CGPoint(x: 14.3, y: 13.5), control2: CGPoint(x: 14.2, y: 18))
            path.addQuadCurve(to: CGPoint(x: 9, y: 16.8), control: CGPoint(x: 9.6, y: 18))
        case .gauge:
            path.move(to: CGPoint(x: 4.2, y: 16.1))
            path.addCurve(to: CGPoint(x: 3.3646982, y: 5.7023883), control1: CGPoint(x: 1.3896392, y: 13.3171105),
                          control2: CGPoint(x: 1.0346449, y: 8.8982378))
            path.addCurve(to: CGPoint(x: 13.5195279, y: 3.3175419), control1: CGPoint(x: 5.6947514, y: 2.5065388),
                          control2: CGPoint(x: 10.0104444, y: 1.4930049))
            path.addCurve(to: CGPoint(x: 17.4, y: 13), control1: CGPoint(x: 17.0286113, y: 5.142079), control2: CGPoint(x: 18.6777701, y: 9.2570191))
            path.move(to: CGPoint(x: 10, y: 12.5))
            path.addLine(to: CGPoint(x: 15, y: 5.5))
            path.move(to: CGPoint(x: 5, y: 10))
            path.addLine(to: CGPoint(x: 6.3, y: 10.4))
            path.move(to: CGPoint(x: 8.2, y: 5.9))
            path.addLine(to: CGPoint(x: 8.6, y: 7.2))
        case .clock:
            path.move(to: CGPoint(x: 17.9, y: 9))
            path.addCurve(to: CGPoint(x: 12.901074, y: 17.3328272), control1: CGPoint(x: 18.3410017, y: 12.5951539),
                          control2: CGPoint(x: 16.2806217, y: 16.0296497))
            path.addCurve(to: CGPoint(x: 3.6017943, y: 14.5134893), control1: CGPoint(x: 9.5215264, y: 18.6360047),
                          control2: CGPoint(x: 5.6886931, y: 17.4739736))
            path.addCurve(to: CGPoint(x: 4.0718131, y: 4.8075966), control1: CGPoint(x: 1.5148955, y: 11.553005), control2: CGPoint(x: 1.7086206, y: 7.5525802))
            path.addCurve(to: CGPoint(x: 13.6, y: 2.9), control1: CGPoint(x: 6.4350056, y: 2.062613), control2: CGPoint(x: 10.3621863, y: 1.2763693))
            path.move(to: CGPoint(x: 10, y: 5.7))
            path.addLine(to: CGPoint(x: 10, y: 10))
            path.addLine(to: CGPoint(x: 13.1, y: 12))
            path.move(to: CGPoint(x: 15.5, y: 6.5))
            path.addLine(to: CGPoint(x: 17, y: 4))
        case .heart:
            path.move(to: CGPoint(x: 10, y: 17.1))
            path.addCurve(to: CGPoint(x: 2, y: 7.4), control1: CGPoint(x: 7.2, y: 15.4), control2: CGPoint(x: 2, y: 11.8))
            path.addCurve(to: CGPoint(x: 10, y: 5.5), control1: CGPoint(x: 2, y: 3.2), control2: CGPoint(x: 7.1, y: 1.2))
            path.addCurve(to: CGPoint(x: 18, y: 7.4), control1: CGPoint(x: 12.8, y: 1.3), control2: CGPoint(x: 18, y: 3.2))
            path.addCurve(to: CGPoint(x: 10, y: 17.1), control1: CGPoint(x: 18, y: 10.6), control2: CGPoint(x: 15.4, y: 13.4))
            path.closeSubpath()
            path.move(to: CGPoint(x: 2.9, y: 10.6))
            path.addLine(to: CGPoint(x: 7, y: 10.6))
            path.addLine(to: CGPoint(x: 8.8, y: 8))
            path.addLine(to: CGPoint(x: 10.6, y: 12.1))
            path.addLine(to: CGPoint(x: 12, y: 10.4))
            path.addLine(to: CGPoint(x: 14.1, y: 10.4))
        case .run:
            path.move(to: CGPoint(x: 4.2, y: 8.6))
            path.addLine(to: CGPoint(x: 7.2, y: 5.8))
            path.addLine(to: CGPoint(x: 11, y: 7.2))
            path.addLine(to: CGPoint(x: 13.3, y: 10))
            path.addLine(to: CGPoint(x: 17.7, y: 9))
            path.move(to: CGPoint(x: 11, y: 7.2))
            path.addLine(to: CGPoint(x: 8.4, y: 11.7))
            path.addLine(to: CGPoint(x: 13.2, y: 13.5))
            path.addLine(to: CGPoint(x: 12, y: 17.6))
            path.move(to: CGPoint(x: 8.4, y: 11.7))
            path.addLine(to: CGPoint(x: 5.9, y: 14.8))
            path.addLine(to: CGPoint(x: 1.7, y: 13.3))
        case .walk:
            path.move(to: CGPoint(x: 3.2, y: 11.2))
            path.addLine(to: CGPoint(x: 6.2, y: 7.1))
            path.addLine(to: CGPoint(x: 10, y: 6.2))
            path.addLine(to: CGPoint(x: 13.4, y: 9.9))
            path.addLine(to: CGPoint(x: 16.6, y: 9.9))
            path.move(to: CGPoint(x: 10, y: 6.2))
            path.addLine(to: CGPoint(x: 8.9, y: 11.2))
            path.addLine(to: CGPoint(x: 12.5, y: 13.6))
            path.addLine(to: CGPoint(x: 13.3, y: 18))
            path.move(to: CGPoint(x: 8.9, y: 11.2))
            path.addLine(to: CGPoint(x: 7.1, y: 14.8))
            path.addLine(to: CGPoint(x: 4.1, y: 17.5))
        case .bike:
            path.addEllipse(in: CGRect(x: 1.7, y: 10.7, width: 6.4, height: 6.4))
            path.addEllipse(in: CGRect(x: 12, y: 10.7, width: 6.4, height: 6.4))
            path.move(to: CGPoint(x: 9.8, y: 15.1))
            path.addLine(to: CGPoint(x: 10.5, y: 10.8))
            path.addLine(to: CGPoint(x: 7.2, y: 8))
            path.addLine(to: CGPoint(x: 10.1, y: 4.9))
            path.addLine(to: CGPoint(x: 13.1, y: 8))
            path.addLine(to: CGPoint(x: 16.9, y: 8))
            path.move(to: CGPoint(x: 4.9, y: 13.9))
            path.addLine(to: CGPoint(x: 7.2, y: 8))
        case .bell:
            path.move(to: CGPoint(x: 4.4, y: 8))
            path.addCurve(to: CGPoint(x: 10, y: 2.2), control1: CGPoint(x: 4.4, y: 4.6), control2: CGPoint(x: 6.5, y: 2.2))
            path.addCurve(to: CGPoint(x: 15.6, y: 8), control1: CGPoint(x: 13.5, y: 2.2), control2: CGPoint(x: 15.6, y: 4.6))
            path.addLine(to: CGPoint(x: 15.6, y: 10.5))
            path.addLine(to: CGPoint(x: 17.4, y: 14.1))
            path.addLine(to: CGPoint(x: 2.6, y: 14.1))
            path.addLine(to: CGPoint(x: 4.4, y: 10.5))
            path.addLine(to: CGPoint(x: 4.4, y: 8))
            path.closeSubpath()
            path.move(to: CGPoint(x: 8, y: 17))
            path.addQuadCurve(to: CGPoint(x: 12, y: 17), control: CGPoint(x: 10, y: 19))
            path.move(to: CGPoint(x: 11.9, y: 5.9))
            path.addLine(to: CGPoint(x: 12.6, y: 7.4))
        case .shield:
            path.move(to: CGPoint(x: 10, y: 1.9))
            path.addLine(to: CGPoint(x: 17, y: 4.2))
            path.addLine(to: CGPoint(x: 17, y: 9))
            path.addCurve(to: CGPoint(x: 10, y: 18.2), control1: CGPoint(x: 17, y: 12.6), control2: CGPoint(x: 14.4, y: 15.8))
            path.addCurve(to: CGPoint(x: 3, y: 9), control1: CGPoint(x: 5.7, y: 15.8), control2: CGPoint(x: 3, y: 12.6))
            path.addLine(to: CGPoint(x: 3, y: 4.2))
            path.addLine(to: CGPoint(x: 10, y: 1.9))
            path.closeSubpath()
            path.move(to: CGPoint(x: 6.9, y: 9.6))
            path.addLine(to: CGPoint(x: 9.2, y: 11.8))
            path.addLine(to: CGPoint(x: 13.5, y: 6.9))
        case .lock:
            path.move(to: CGPoint(x: 5.8, y: 8.4))
            path.addLine(to: CGPoint(x: 5.8, y: 6))
            path.addCurve(to: CGPoint(x: 10, y: 1.8000001), control1: CGPoint(x: 5.8, y: 3.6804041), control2: CGPoint(x: 7.6804041, y: 1.8000001))
            path.addCurve(to: CGPoint(x: 14.2, y: 6), control1: CGPoint(x: 12.3195959, y: 1.8000001), control2: CGPoint(x: 14.2, y: 3.6804041))
            path.addLine(to: CGPoint(x: 14.2, y: 8.4))
            path.move(to: CGPoint(x: 10, y: 12))
            path.addLine(to: CGPoint(x: 10, y: 14.1))
            path.addRoundedRect(in: CGRect(x: 3.4, y: 8.4, width: 13.2, height: 9.4),
                                cornerSize: CGSize(width: 2.4, height: 2.4), style: .circular)
        case .user:
            path.addEllipse(in: CGRect(x: 6.3, y: 1.9, width: 7.4, height: 7.4))
            path.move(to: CGPoint(x: 3.2, y: 17.5))
            path.addLine(to: CGPoint(x: 3.2, y: 16.1))
            path.addCurve(to: CGPoint(x: 10, y: 11.9), control1: CGPoint(x: 3.2, y: 13.3), control2: CGPoint(x: 6, y: 11.9))
            path.addCurve(to: CGPoint(x: 16.8, y: 16.1), control1: CGPoint(x: 14, y: 11.9), control2: CGPoint(x: 16.8, y: 13.3))
            path.addLine(to: CGPoint(x: 15.6, y: 17.5))
            path.addLine(to: CGPoint(x: 3.2, y: 17.5))
        case .watch:
            path.addRoundedRect(in: CGRect(x: 3.9, y: 4.4, width: 12.2, height: 11.2),
                                cornerSize: CGSize(width: 3.2, height: 3.2), style: .circular)
            path.move(to: CGPoint(x: 6.1, y: 4.5))
            path.addLine(to: CGPoint(x: 7, y: 1.7))
            path.addLine(to: CGPoint(x: 13, y: 1.7))
            path.addLine(to: CGPoint(x: 13.9, y: 4.5))
            path.move(to: CGPoint(x: 6.1, y: 15.5))
            path.addLine(to: CGPoint(x: 7, y: 18.3))
            path.addLine(to: CGPoint(x: 13, y: 18.3))
            path.addLine(to: CGPoint(x: 13.9, y: 15.5))
            path.move(to: CGPoint(x: 7.2, y: 11.4))
            path.addLine(to: CGPoint(x: 9, y: 8.6))
            path.addLine(to: CGPoint(x: 10.7, y: 11))
            path.addLine(to: CGPoint(x: 12.6, y: 8.2))
        case .phone:
            path.addRoundedRect(in: CGRect(x: 4.8, y: 1.6, width: 10.4, height: 16.8),
                                cornerSize: CGSize(width: 2.7, height: 2.7), style: .circular)
            path.move(to: CGPoint(x: 8.4, y: 4))
            path.addLine(to: CGPoint(x: 11.6, y: 4))
            path.move(to: CGPoint(x: 8.6, y: 15.6))
            path.addLine(to: CGPoint(x: 11.4, y: 15.6))
        case .link:
            path.move(to: CGPoint(x: 8.3, y: 5.9))
            path.addLine(to: CGPoint(x: 10.8, y: 3.4))
            path.addCurve(to: CGPoint(x: 16.6, y: 3.4), control1: CGPoint(x: 12.4016258, y: 1.7983742), control2: CGPoint(x: 14.9983742, y: 1.7983742))
            path.addCurve(to: CGPoint(x: 16.6, y: 9.2), control1: CGPoint(x: 18.2016258, y: 5.0016258), control2: CGPoint(x: 18.2016258, y: 7.5983742))
            path.addLine(to: CGPoint(x: 14, y: 11.8))
            path.move(to: CGPoint(x: 5.9, y: 8.2))
            path.addLine(to: CGPoint(x: 3.4, y: 10.8))
            path.addCurve(to: CGPoint(x: 3.4, y: 16.6), control1: CGPoint(x: 1.7983742, y: 12.4016258), control2: CGPoint(x: 1.7983742, y: 14.9983742))
            path.addCurve(to: CGPoint(x: 9.2, y: 16.6), control1: CGPoint(x: 5.0016258, y: 18.2016258), control2: CGPoint(x: 7.5983742, y: 18.2016258))
            path.addLine(to: CGPoint(x: 11.8, y: 14.1))
            path.move(to: CGPoint(x: 7.2, y: 12.8))
            path.addLine(to: CGPoint(x: 12.8, y: 7.2))
        case .target:
            path.move(to: CGPoint(x: 17.3, y: 9.6))
            path.addCurve(to: CGPoint(x: 12.9573453, y: 16.9910408), control1: CGPoint(x: 17.5417959, y: 12.7297028),
                          control2: CGPoint(x: 15.8089751, y: 15.6789007))
            path.addCurve(to: CGPoint(x: 4.5189827, y: 15.4810173), control1: CGPoint(x: 10.1057154, y: 18.3031808),
                          control2: CGPoint(x: 6.7386115, y: 17.7006462))
            path.addCurve(to: CGPoint(x: 3.0089592, y: 7.0426547), control1: CGPoint(x: 2.2993538, y: 13.2613885),
                          control2: CGPoint(x: 1.6968192, y: 9.8942846))
            path.addCurve(to: CGPoint(x: 10.4, y: 2.7), control1: CGPoint(x: 4.3210993, y: 4.1910249), control2: CGPoint(x: 7.2702972, y: 2.4582041))
            path.move(to: CGPoint(x: 13.3, y: 10.4))
            path.addCurve(to: CGPoint(x: 9.6, y: 14.1), control1: CGPoint(x: 13.3, y: 12.4434536), control2: CGPoint(x: 11.6434536, y: 14.1))
            path.addCurve(to: CGPoint(x: 5.9, y: 10.4), control1: CGPoint(x: 7.5565464, y: 14.1), control2: CGPoint(x: 5.9, y: 12.4434536))
            path.addCurve(to: CGPoint(x: 9.6, y: 6.7), control1: CGPoint(x: 5.9, y: 8.3565464), control2: CGPoint(x: 7.5565464, y: 6.7))
            path.move(to: CGPoint(x: 9.6, y: 10.4))
            path.addLine(to: CGPoint(x: 17.5, y: 2.5))
            path.move(to: CGPoint(x: 14.2, y: 2.5))
            path.addLine(to: CGPoint(x: 17.5, y: 2.5))
            path.addLine(to: CGPoint(x: 17.5, y: 5.8))
        case .mountain:
            path.move(to: CGPoint(x: 1.4, y: 16.4))
            path.addLine(to: CGPoint(x: 8.8, y: 3.1))
            path.addLine(to: CGPoint(x: 16.4, y: 16.4))
            path.addLine(to: CGPoint(x: 1.4, y: 16.4))
            path.closeSubpath()
            path.move(to: CGPoint(x: 11.9, y: 8.4))
            path.addLine(to: CGPoint(x: 14.2, y: 5.8))
            path.addLine(to: CGPoint(x: 18.5, y: 13.5))
            path.move(to: CGPoint(x: 5.8, y: 8.8))
            path.addLine(to: CGPoint(x: 8.3, y: 10.2))
            path.addLine(to: CGPoint(x: 10.8, y: 8.5))
        case .flame:
            path.move(to: CGPoint(x: 10.7, y: 1.6))
            path.addCurve(to: CGPoint(x: 4, y: 12), control1: CGPoint(x: 10.9, y: 5.5), control2: CGPoint(x: 4, y: 7.8))
            path.addCurve(to: CGPoint(x: 10, y: 18), control1: CGPoint(x: 4, y: 15.5), control2: CGPoint(x: 6.4, y: 18))
            path.addCurve(to: CGPoint(x: 16.1, y: 11.5), control1: CGPoint(x: 14.3, y: 18), control2: CGPoint(x: 16.4, y: 15.1))
            path.addQuadCurve(to: CGPoint(x: 14.5, y: 7), control: CGPoint(x: 16, y: 9))
            path.addLine(to: CGPoint(x: 13, y: 9.5))
            path.addQuadCurve(to: CGPoint(x: 10.7, y: 1.6), control: CGPoint(x: 13.9, y: 4.5))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10.1, y: 11.6))
            path.addQuadCurve(to: CGPoint(x: 8.4, y: 15.4), control: CGPoint(x: 7.2, y: 14))
        case .leaf:
            path.move(to: CGPoint(x: 4.5, y: 15.1))
            path.addCurve(to: CGPoint(x: 17.1, y: 2.1), control1: CGPoint(x: 0.7, y: 7.5), control2: CGPoint(x: 7.2, y: 4.6))
            path.addCurve(to: CGPoint(x: 7.8, y: 16), control1: CGPoint(x: 17.5, y: 11), control2: CGPoint(x: 15.3, y: 16.7))
            path.move(to: CGPoint(x: 2.1, y: 18))
            path.addLine(to: CGPoint(x: 12.9, y: 7.3))
            path.move(to: CGPoint(x: 8.5, y: 11.7))
            path.addLine(to: CGPoint(x: 8.5, y: 9.2))
        case .grain:
            path.move(to: CGPoint(x: 2.8, y: 17.3))
            path.addLine(to: CGPoint(x: 14.1, y: 6))
            path.move(to: CGPoint(x: 6.5, y: 13.6))
            path.addQuadCurve(to: CGPoint(x: 2, y: 8.6), control: CGPoint(x: 0.9, y: 13.9))
            path.addQuadCurve(to: CGPoint(x: 6.5, y: 13.6), control: CGPoint(x: 6.6, y: 8.3))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10.2, y: 9.9))
            path.addQuadCurve(to: CGPoint(x: 5.8, y: 5), control: CGPoint(x: 4.6, y: 10.2))
            path.addQuadCurve(to: CGPoint(x: 10.2, y: 9.9), control: CGPoint(x: 10.4, y: 4.5))
            path.closeSubpath()
            path.move(to: CGPoint(x: 11.4, y: 7.9))
            path.addQuadCurve(to: CGPoint(x: 17.5, y: 2.4), control: CGPoint(x: 10.8, y: 1.9))
            path.addQuadCurve(to: CGPoint(x: 11.4, y: 7.9), control: CGPoint(x: 18, y: 8.4))
            path.closeSubpath()
            path.move(to: CGPoint(x: 6.5, y: 13.6))
            path.addQuadCurve(to: CGPoint(x: 11.6, y: 17.7), control: CGPoint(x: 6.2, y: 19))
            path.addQuadCurve(to: CGPoint(x: 6.5, y: 13.6), control: CGPoint(x: 11.8, y: 13.3))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10.2, y: 9.9))
            path.addQuadCurve(to: CGPoint(x: 15.2, y: 14.1), control: CGPoint(x: 10, y: 15.2))
            path.addQuadCurve(to: CGPoint(x: 10.2, y: 9.9), control: CGPoint(x: 15.5, y: 9.8))
            path.closeSubpath()
        case .fruit:
            path.move(to: CGPoint(x: 10, y: 7.4))
            path.addCurve(to: CGPoint(x: 3.9, y: 14.2), control1: CGPoint(x: 4.7, y: 4.2), control2: CGPoint(x: 1.4, y: 8))
            path.addQuadCurve(to: CGPoint(x: 10, y: 17.2), control: CGPoint(x: 5.9, y: 19.5))
            path.addQuadCurve(to: CGPoint(x: 16.1, y: 14.2), control: CGPoint(x: 14.1, y: 19.5))
            path.addCurve(to: CGPoint(x: 10, y: 7.4), control1: CGPoint(x: 18.6, y: 8), control2: CGPoint(x: 15.3, y: 4.2))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10, y: 7.4))
            path.addLine(to: CGPoint(x: 8, y: 3.2))
            path.move(to: CGPoint(x: 10.5, y: 5))
            path.addQuadCurve(to: CGPoint(x: 15.4, y: 1.8), control: CGPoint(x: 11.7, y: 1.3))
            path.addQuadCurve(to: CGPoint(x: 10.5, y: 5), control: CGPoint(x: 14.8, y: 5.5))
            path.closeSubpath()
            path.move(to: CGPoint(x: 6.2, y: 10.7))
            path.addLine(to: CGPoint(x: 6.4, y: 12.1))
        case .fish:
            path.move(to: CGPoint(x: 5.7, y: 10))
            path.addCurve(to: CGPoint(x: 18.2, y: 10), control1: CGPoint(x: 9.9, y: 3.3), control2: CGPoint(x: 15.3, y: 5))
            path.addCurve(to: CGPoint(x: 5.7, y: 10), control1: CGPoint(x: 15.3, y: 15), control2: CGPoint(x: 9.9, y: 16.7))
            path.closeSubpath()
            path.move(to: CGPoint(x: 5.7, y: 10))
            path.addLine(to: CGPoint(x: 1.8, y: 6.9))
            path.addLine(to: CGPoint(x: 1.8, y: 13.1))
            path.addLine(to: CGPoint(x: 5.7, y: 10))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10.1, y: 6.1))
            path.addLine(to: CGPoint(x: 9, y: 3.8))
            path.addLine(to: CGPoint(x: 13.5, y: 5.3))
        case .book:
            path.move(to: CGPoint(x: 10, y: 5))
            path.addCurve(to: CGPoint(x: 1.9, y: 3.5), control1: CGPoint(x: 8, y: 3.5), control2: CGPoint(x: 4.9, y: 3.2))
            path.addLine(to: CGPoint(x: 1.9, y: 15))
            path.addQuadCurve(to: CGPoint(x: 10, y: 16.9), control: CGPoint(x: 6.6, y: 14.3))
            path.addQuadCurve(to: CGPoint(x: 18.1, y: 15), control: CGPoint(x: 13.4, y: 14.3))
            path.addLine(to: CGPoint(x: 18.1, y: 3.5))
            path.addCurve(to: CGPoint(x: 10, y: 5), control1: CGPoint(x: 15.1, y: 3.2), control2: CGPoint(x: 12, y: 3.5))
            path.addLine(to: CGPoint(x: 10, y: 16.9))
            path.move(to: CGPoint(x: 5, y: 7.3))
            path.addLine(to: CGPoint(x: 7, y: 7.8))
        case .sliders:
            path.move(to: CGPoint(x: 2, y: 5))
            path.addLine(to: CGPoint(x: 5, y: 5))
            path.move(to: CGPoint(x: 10, y: 5))
            path.addLine(to: CGPoint(x: 18, y: 5))
            path.move(to: CGPoint(x: 2, y: 10))
            path.addLine(to: CGPoint(x: 11, y: 10))
            path.move(to: CGPoint(x: 16, y: 10))
            path.addLine(to: CGPoint(x: 18, y: 10))
            path.move(to: CGPoint(x: 2, y: 15))
            path.addLine(to: CGPoint(x: 4, y: 15))
            path.move(to: CGPoint(x: 9, y: 15))
            path.addLine(to: CGPoint(x: 18, y: 15))
            path.addEllipse(in: CGRect(x: 5.5, y: 3.1, width: 3.8, height: 3.8))
            path.addEllipse(in: CGRect(x: 11.7, y: 8.1, width: 3.8, height: 3.8))
            path.addEllipse(in: CGRect(x: 4.5, y: 13.1, width: 3.8, height: 3.8))
        case .globe:
            path.addEllipse(in: CGRect(x: 2, y: 2, width: 16, height: 16))
            path.move(to: CGPoint(x: 2.3, y: 10))
            path.addLine(to: CGPoint(x: 17.7, y: 10))
            path.move(to: CGPoint(x: 9.8, y: 2))
            path.addCurve(to: CGPoint(x: 10.2, y: 18), control1: CGPoint(x: 4.8, y: 7), control2: CGPoint(x: 5.2, y: 13.8))
            path.move(to: CGPoint(x: 10.2, y: 2))
            path.addCurve(to: CGPoint(x: 9.8, y: 18), control1: CGPoint(x: 15.2, y: 7), control2: CGPoint(x: 14.8, y: 13.8))
        case .star:
            path.move(to: CGPoint(x: 10, y: 1.9))
            path.addLine(to: CGPoint(x: 12.7, y: 7))
            path.addLine(to: CGPoint(x: 18.3, y: 7.6))
            path.addLine(to: CGPoint(x: 14.2, y: 11.6))
            path.addLine(to: CGPoint(x: 15.3, y: 17.4))
            path.addLine(to: CGPoint(x: 10, y: 14.7))
            path.addLine(to: CGPoint(x: 4.7, y: 17.4))
            path.addLine(to: CGPoint(x: 5.8, y: 11.6))
            path.addLine(to: CGPoint(x: 1.7, y: 7.6))
            path.addLine(to: CGPoint(x: 7.3, y: 7))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10, y: 7.3))
            path.addLine(to: CGPoint(x: 8.7, y: 9.5))
        case .chat:
            path.move(to: CGPoint(x: 3.3, y: 17.6))
            path.addLine(to: CGPoint(x: 4.3, y: 13.9))
            path.addCurve(to: CGPoint(x: 9.9, y: 2.7), control1: CGPoint(x: 0.3, y: 10.1), control2: CGPoint(x: 1.9, y: 2.7))
            path.addCurve(to: CGPoint(x: 18, y: 9.4), control1: CGPoint(x: 15.5, y: 2.7), control2: CGPoint(x: 18, y: 5.7))
            path.addCurve(to: CGPoint(x: 7.9, y: 15.6), control1: CGPoint(x: 18, y: 14.1), control2: CGPoint(x: 13.4, y: 17.1))
            path.addLine(to: CGPoint(x: 3.3, y: 17.6))
            path.closeSubpath()
            path.move(to: CGPoint(x: 6.2, y: 9.7))
            path.addLine(to: CGPoint(x: 7.3, y: 7.9))
            path.move(to: CGPoint(x: 9.4, y: 10.3))
            path.addLine(to: CGPoint(x: 10.6, y: 8.5))
            path.move(to: CGPoint(x: 12.7, y: 10.9))
            path.addLine(to: CGPoint(x: 13.8, y: 9.1))
        case .doc:
            path.move(to: CGPoint(x: 13.5, y: 2))
            path.addLine(to: CGPoint(x: 6, y: 2))
            path.addQuadCurve(to: CGPoint(x: 3.5, y: 4.5), control: CGPoint(x: 3.5, y: 2))
            path.addLine(to: CGPoint(x: 3.5, y: 15.5))
            path.addQuadCurve(to: CGPoint(x: 6, y: 18), control: CGPoint(x: 3.5, y: 18))
            path.addLine(to: CGPoint(x: 14, y: 18))
            path.addQuadCurve(to: CGPoint(x: 16.5, y: 15.5), control: CGPoint(x: 16.5, y: 18))
            path.addLine(to: CGPoint(x: 16.5, y: 7))
            path.addLine(to: CGPoint(x: 11.5, y: 2))
            path.addLine(to: CGPoint(x: 11.5, y: 7))
            path.addLine(to: CGPoint(x: 16.5, y: 7))
            path.move(to: CGPoint(x: 6.7, y: 10))
            path.addLine(to: CGPoint(x: 13.3, y: 10))
            path.move(to: CGPoint(x: 6.7, y: 13.5))
            path.addLine(to: CGPoint(x: 10.6, y: 13.5))
        case .chart:
            path.move(to: CGPoint(x: 2.1, y: 16.9))
            path.addLine(to: CGPoint(x: 17.9, y: 16.9))
            path.move(to: CGPoint(x: 4.6, y: 13.5))
            path.addLine(to: CGPoint(x: 4.6, y: 10.9))
            path.move(to: CGPoint(x: 9.9, y: 13.5))
            path.addLine(to: CGPoint(x: 9.9, y: 7.5))
            path.move(to: CGPoint(x: 15.2, y: 13.5))
            path.addLine(to: CGPoint(x: 15.2, y: 3.3))
            path.addLine(to: CGPoint(x: 12.8, y: 4.7))
        case .bed:
            path.move(to: CGPoint(x: 2, y: 16))
            path.addLine(to: CGPoint(x: 2, y: 4.5))
            path.move(to: CGPoint(x: 2, y: 12.5))
            path.addLine(to: CGPoint(x: 18, y: 12.5))
            path.addLine(to: CGPoint(x: 18, y: 16))
            path.move(to: CGPoint(x: 10.2, y: 12.5))
            path.addLine(to: CGPoint(x: 10.2, y: 6.8))
            path.addLine(to: CGPoint(x: 15, y: 6.8))
            path.addQuadCurve(to: CGPoint(x: 18, y: 10), control: CGPoint(x: 18, y: 6.8))
            path.addLine(to: CGPoint(x: 18, y: 12.5))
            path.addEllipse(in: CGRect(x: 4.4, y: 6.3, width: 3.8, height: 3.8))
        case .sun:
            path.addEllipse(in: CGRect(x: 5.7, y: 5.7, width: 8.6, height: 8.6))
            path.move(to: CGPoint(x: 10, y: 1.4))
            path.addLine(to: CGPoint(x: 10, y: 3.2))
            path.move(to: CGPoint(x: 10, y: 16.8))
            path.addLine(to: CGPoint(x: 10, y: 18.6))
            path.move(to: CGPoint(x: 1.4, y: 10))
            path.addLine(to: CGPoint(x: 3.2, y: 10))
            path.move(to: CGPoint(x: 16.8, y: 10))
            path.addLine(to: CGPoint(x: 18.6, y: 10))
            path.move(to: CGPoint(x: 4, y: 4))
            path.addLine(to: CGPoint(x: 5.3, y: 5.3))
            path.move(to: CGPoint(x: 14.7, y: 14.7))
            path.addLine(to: CGPoint(x: 16, y: 16))
            path.move(to: CGPoint(x: 16, y: 4))
            path.addLine(to: CGPoint(x: 14.7, y: 5.3))
            path.move(to: CGPoint(x: 4, y: 16))
            path.addLine(to: CGPoint(x: 5.3, y: 14.7))
        case .calendar:
            path.addRoundedRect(in: CGRect(x: 2.2, y: 4.1, width: 15.6, height: 13.7),
                                cornerSize: CGSize(width: 2.5, height: 2.5), style: .circular)
            path.move(to: CGPoint(x: 6.1, y: 2))
            path.addLine(to: CGPoint(x: 6.1, y: 6))
            path.move(to: CGPoint(x: 13.9, y: 2))
            path.addLine(to: CGPoint(x: 13.9, y: 6))
            path.move(to: CGPoint(x: 2.4, y: 8.3))
            path.addLine(to: CGPoint(x: 17.6, y: 8.3))
            path.move(to: CGPoint(x: 6.7, y: 13))
            path.addLine(to: CGPoint(x: 8.5, y: 14.6))
            path.addLine(to: CGPoint(x: 12.9, y: 10.9))
        case .search:
            path.addEllipse(in: CGRect(x: 2.3, y: 2.3, width: 12.8, height: 12.8))
            path.move(to: CGPoint(x: 13.4, y: 13.4))
            path.addLine(to: CGPoint(x: 17.9, y: 17.9))
            path.move(to: CGPoint(x: 5.7, y: 8.2))
            path.addQuadCurve(to: CGPoint(x: 7.9, y: 5.7), control: CGPoint(x: 6, y: 6.3))
        case .info:
            path.addEllipse(in: CGRect(x: 2, y: 2, width: 16, height: 16))
            path.move(to: CGPoint(x: 8.8, y: 9.3))
            path.addLine(to: CGPoint(x: 10.3, y: 9.3))
            path.addLine(to: CGPoint(x: 10.3, y: 14.1))
        case .camera:
            path.move(to: CGPoint(x: 1.8, y: 8))
            path.addQuadCurve(to: CGPoint(x: 4.4, y: 5.5), control: CGPoint(x: 1.8, y: 5.5))
            path.addLine(to: CGPoint(x: 5.8, y: 5.5))
            path.addLine(to: CGPoint(x: 7.4, y: 3))
            path.addLine(to: CGPoint(x: 12.6, y: 3))
            path.addLine(to: CGPoint(x: 14.2, y: 5.5))
            path.addLine(to: CGPoint(x: 15.6, y: 5.5))
            path.addQuadCurve(to: CGPoint(x: 18.2, y: 8), control: CGPoint(x: 18.2, y: 5.5))
            path.addLine(to: CGPoint(x: 18.2, y: 14))
            path.addQuadCurve(to: CGPoint(x: 15.6, y: 16.6), control: CGPoint(x: 18.2, y: 16.6))
            path.addLine(to: CGPoint(x: 4.4, y: 16.6))
            path.addQuadCurve(to: CGPoint(x: 1.8, y: 14), control: CGPoint(x: 1.8, y: 16.6))
            path.closeSubpath()
            path.addEllipse(in: CGRect(x: 6.8, y: 7.4, width: 6.4, height: 6.4))
        case .bolt:
            path.move(to: CGPoint(x: 11.9, y: 1.6))
            path.addLine(to: CGPoint(x: 3.8, y: 11))
            path.addLine(to: CGPoint(x: 9.4, y: 11))
            path.addLine(to: CGPoint(x: 8, y: 18.4))
            path.addLine(to: CGPoint(x: 16.3, y: 8.5))
            path.addLine(to: CGPoint(x: 10.6, y: 8.5))
            path.addLine(to: CGPoint(x: 11.9, y: 1.6))
            path.closeSubpath()
        case .download:
            path.move(to: CGPoint(x: 10, y: 1.9))
            path.addLine(to: CGPoint(x: 10, y: 12.3))
            path.move(to: CGPoint(x: 6.1, y: 8.7))
            path.addLine(to: CGPoint(x: 10, y: 12.6))
            path.addLine(to: CGPoint(x: 13.9, y: 8.7))
            path.move(to: CGPoint(x: 2.7, y: 12.7))
            path.addLine(to: CGPoint(x: 2.7, y: 14.7))
            path.addQuadCurve(to: CGPoint(x: 5.6, y: 17.5), control: CGPoint(x: 2.7, y: 17.5))
            path.addLine(to: CGPoint(x: 14.4, y: 17.5))
            path.addQuadCurve(to: CGPoint(x: 17.3, y: 14.7), control: CGPoint(x: 17.3, y: 17.5))
            path.addLine(to: CGPoint(x: 17.3, y: 12.7))
        case .logout:
            path.move(to: CGPoint(x: 9.1, y: 2.5))
            path.addLine(to: CGPoint(x: 5.7, y: 2.5))
            path.addQuadCurve(to: CGPoint(x: 3, y: 5.1), control: CGPoint(x: 3, y: 2.5))
            path.addLine(to: CGPoint(x: 3, y: 14.9))
            path.addQuadCurve(to: CGPoint(x: 5.7, y: 17.5), control: CGPoint(x: 3, y: 17.5))
            path.addLine(to: CGPoint(x: 9.1, y: 17.5))
            path.move(to: CGPoint(x: 8.5, y: 10))
            path.addLine(to: CGPoint(x: 18, y: 10))
            path.move(to: CGPoint(x: 14, y: 6))
            path.addLine(to: CGPoint(x: 18, y: 10))
            path.addLine(to: CGPoint(x: 14, y: 14))
        case .sort:
            path.move(to: CGPoint(x: 5.7, y: 16.7))
            path.addLine(to: CGPoint(x: 5.7, y: 3.3))
            path.move(to: CGPoint(x: 2, y: 7))
            path.addLine(to: CGPoint(x: 5.7, y: 3.3))
            path.addLine(to: CGPoint(x: 9.1, y: 6.7))
            path.move(to: CGPoint(x: 14.3, y: 3.3))
            path.addLine(to: CGPoint(x: 14.3, y: 16.7))
            path.move(to: CGPoint(x: 10.9, y: 13.3))
            path.addLine(to: CGPoint(x: 14.3, y: 16.7))
            path.addLine(to: CGPoint(x: 18, y: 13))
        case .home:
            path.move(to: CGPoint(x: 2.6, y: 8.6))
            path.addLine(to: CGPoint(x: 8.8, y: 2.9))
            path.addQuadCurve(to: CGPoint(x: 11.2, y: 2.9), control: CGPoint(x: 10, y: 1.9))
            path.addLine(to: CGPoint(x: 17.4, y: 8.6))
            path.addLine(to: CGPoint(x: 17.4, y: 15.3))
            path.addQuadCurve(to: CGPoint(x: 15, y: 17.4), control: CGPoint(x: 17.4, y: 17.4))
            path.addLine(to: CGPoint(x: 5, y: 17.4))
            path.addQuadCurve(to: CGPoint(x: 2.6, y: 15.3), control: CGPoint(x: 2.6, y: 17.4))
            path.closeSubpath()
            path.move(to: CGPoint(x: 5.6, y: 13.8))
            path.addLine(to: CGPoint(x: 9, y: 8.6))
            path.addLine(to: CGPoint(x: 12.4, y: 13.8))
            path.move(to: CGPoint(x: 11.2, y: 12))
            path.addLine(to: CGPoint(x: 13, y: 9.7))
            path.addLine(to: CGPoint(x: 14.4, y: 12.1))
        case .zzz:
            path.move(to: CGPoint(x: 2.4, y: 9))
            path.addLine(to: CGPoint(x: 9.4, y: 9))
            path.addLine(to: CGPoint(x: 2.4, y: 17))
            path.addLine(to: CGPoint(x: 9.4, y: 17))
            path.move(to: CGPoint(x: 10.5, y: 3.1))
            path.addLine(to: CGPoint(x: 16.8, y: 3.1))
            path.addLine(to: CGPoint(x: 11, y: 9.5))
            path.addLine(to: CGPoint(x: 17.6, y: 9.5))
        case .thermo:
            path.move(to: CGPoint(x: 7.1, y: 10.6))
            path.addLine(to: CGPoint(x: 7.1, y: 4.7))
            path.addCurve(to: CGPoint(x: 10, y: 1.8), control1: CGPoint(x: 7.1, y: 3.0983742), control2: CGPoint(x: 8.3983742, y: 1.8))
            path.addCurve(to: CGPoint(x: 12.9, y: 4.7), control1: CGPoint(x: 11.6016258, y: 1.8), control2: CGPoint(x: 12.9, y: 3.0983742))
            path.addLine(to: CGPoint(x: 12.9, y: 10.6))
            path.addCurve(to: CGPoint(x: 14.1182487, y: 15.4582806), control1: CGPoint(x: 14.2781194, y: 11.8077521),
                          control2: CGPoint(x: 14.7634391, y: 13.7431691))
            path.addCurve(to: CGPoint(x: 10, y: 18.3090784), control1: CGPoint(x: 13.4730583, y: 17.1733922), control2: CGPoint(x: 11.8324515, y: 18.3090784))
            path.addCurve(to: CGPoint(x: 5.8817513, y: 15.4582806), control1: CGPoint(x: 8.1675485, y: 18.3090784),
                          control2: CGPoint(x: 6.5269417, y: 17.1733922))
            path.addCurve(to: CGPoint(x: 7.1, y: 10.6), control1: CGPoint(x: 5.2365609, y: 13.7431691), control2: CGPoint(x: 5.7218806, y: 11.8077521))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10, y: 8.5))
            path.addLine(to: CGPoint(x: 10, y: 14))
            path.move(to: CGPoint(x: 15.8, y: 5))
            path.addLine(to: CGPoint(x: 17.2, y: 5))
            path.move(to: CGPoint(x: 15.8, y: 8.4))
            path.addLine(to: CGPoint(x: 16.4, y: 8.4))
        case .share:
            path.move(to: CGPoint(x: 6, y: 6))
            path.addLine(to: CGPoint(x: 10, y: 2))
            path.addLine(to: CGPoint(x: 14, y: 6))
            path.move(to: CGPoint(x: 10, y: 2))
            path.addLine(to: CGPoint(x: 10, y: 12.4))
            path.move(to: CGPoint(x: 5.8, y: 8.6))
            path.addLine(to: CGPoint(x: 3, y: 8.6))
            path.addLine(to: CGPoint(x: 3, y: 15.4))
            path.addQuadCurve(to: CGPoint(x: 5.4, y: 17.9), control: CGPoint(x: 3, y: 17.9))
            path.addLine(to: CGPoint(x: 14.6, y: 17.9))
            path.addQuadCurve(to: CGPoint(x: 17, y: 15.4), control: CGPoint(x: 17, y: 17.9))
            path.addLine(to: CGPoint(x: 17, y: 8.6))
            path.addLine(to: CGPoint(x: 14.2, y: 8.6))
        case .scale:
            path.addRoundedRect(in: CGRect(x: 2.1, y: 2.4, width: 15.8, height: 15.2),
                                cornerSize: CGSize(width: 3.5, height: 3.5), style: .circular)
            path.move(to: CGPoint(x: 5.6, y: 7.6))
            path.addQuadCurve(to: CGPoint(x: 14.4, y: 7.6), control: CGPoint(x: 10, y: 3.7))
            path.move(to: CGPoint(x: 10, y: 10.2))
            path.addLine(to: CGPoint(x: 12.1, y: 7))
            path.move(to: CGPoint(x: 5.8, y: 13.9))
            path.addLine(to: CGPoint(x: 7, y: 13.9))
            path.move(to: CGPoint(x: 13, y: 13.9))
            path.addLine(to: CGPoint(x: 14.2, y: 13.9))
        case .rise:
            path.move(to: CGPoint(x: 3.9, y: 12.6))
            path.addLine(to: CGPoint(x: 9, y: 7))
            path.addQuadCurve(to: CGPoint(x: 11, y: 7), control: CGPoint(x: 10, y: 6))
            path.addLine(to: CGPoint(x: 16.1, y: 12.6))
        case .expand:
            path.move(to: CGPoint(x: 5.5, y: 7.3))
            path.addLine(to: CGPoint(x: 10, y: 3))
            path.addLine(to: CGPoint(x: 14.5, y: 7.3))
            path.move(to: CGPoint(x: 5.5, y: 12.7))
            path.addLine(to: CGPoint(x: 10, y: 17))
            path.addLine(to: CGPoint(x: 14.5, y: 12.7))
        case .minus:
            path.move(to: CGPoint(x: 3.2, y: 10))
            path.addLine(to: CGPoint(x: 16.8, y: 10))
        case .go:
            path.move(to: CGPoint(x: 2.6, y: 10))
            path.addLine(to: CGPoint(x: 17.4, y: 10))
            path.addLine(to: CGPoint(x: 11.8, y: 4.5))
            path.move(to: CGPoint(x: 17.4, y: 10))
            path.addLine(to: CGPoint(x: 11.8, y: 15.5))
        case .external:
            path.move(to: CGPoint(x: 4.6, y: 15.4))
            path.addLine(to: CGPoint(x: 15.5, y: 4.5))
            path.move(to: CGPoint(x: 5.6, y: 4.5))
            path.addLine(to: CGPoint(x: 15.5, y: 4.5))
            path.addLine(to: CGPoint(x: 15.5, y: 14.4))
        case .descend:
            path.move(to: CGPoint(x: 10, y: 3))
            path.addLine(to: CGPoint(x: 10, y: 17))
            path.move(to: CGPoint(x: 4.6, y: 11.7))
            path.addLine(to: CGPoint(x: 10, y: 17))
            path.addLine(to: CGPoint(x: 15.4, y: 11.7))
        case .undo:
            path.move(to: CGPoint(x: 6.5, y: 3.9))
            path.addLine(to: CGPoint(x: 2.3, y: 8))
            path.addLine(to: CGPoint(x: 6.5, y: 12.1))
            path.move(to: CGPoint(x: 2.3, y: 8))
            path.addLine(to: CGPoint(x: 12, y: 8))
            path.addQuadCurve(to: CGPoint(x: 17.4, y: 13), control: CGPoint(x: 17.4, y: 8))
            path.addQuadCurve(to: CGPoint(x: 16.3, y: 16.6), control: CGPoint(x: 17.4, y: 15.2))
        case .retry:
            path.move(to: CGPoint(x: 16.8, y: 7.6))
            path.addCurve(to: CGPoint(x: 8.3765455, y: 3.2415297), control1: CGPoint(x: 15.4145591, y: 4.3023119),
                          control2: CGPoint(x: 11.8687161, y: 2.4676191))
            path.addCurve(to: CGPoint(x: 2.583104, y: 10.7506498), control1: CGPoint(x: 4.8843749, y: 4.0154404), control2: CGPoint(x: 2.4456327, y: 7.1763954))
            path.addCurve(to: CGPoint(x: 8.9362019, y: 17.7925954), control1: CGPoint(x: 2.7205753, y: 14.3249043),
                          control2: CGPoint(x: 5.3949042, y: 17.2892028))
            path.addCurve(to: CGPoint(x: 17, y: 12.8), control1: CGPoint(x: 12.4774995, y: 18.295988), control2: CGPoint(x: 15.8719456, y: 16.194361))
            path.move(to: CGPoint(x: 17, y: 3.1))
            path.addLine(to: CGPoint(x: 17, y: 7.9))
            path.addLine(to: CGPoint(x: 12.2, y: 7.9))
        case .sync:
            path.move(to: CGPoint(x: 2.8, y: 8.5))
            path.addCurve(to: CGPoint(x: 9.020453, y: 2.6210938), control1: CGPoint(x: 3.4420359, y: 5.4334631), control2: CGPoint(x: 5.9225808, y: 3.0891177))
            path.addCurve(to: CGPoint(x: 16.7, y: 6.4), control1: CGPoint(x: 12.1183252, y: 2.15307), control2: CGPoint(x: 15.1807165, y: 3.6599934))
            path.addLine(to: CGPoint(x: 17.6, y: 3.5))
            path.move(to: CGPoint(x: 16.7, y: 6.4))
            path.addLine(to: CGPoint(x: 13.1, y: 6.5))
            path.move(to: CGPoint(x: 17.2, y: 11.5))
            path.addCurve(to: CGPoint(x: 10.979547, y: 17.3789062), control1: CGPoint(x: 16.5579641, y: 14.5665369),
                          control2: CGPoint(x: 14.0774192, y: 16.9108823))
            path.addCurve(to: CGPoint(x: 3.3, y: 13.6), control1: CGPoint(x: 7.8816748, y: 17.84693), control2: CGPoint(x: 4.8192835, y: 16.3400066))
            path.addLine(to: CGPoint(x: 2.4, y: 16.5))
            path.move(to: CGPoint(x: 3.3, y: 13.6))
            path.addLine(to: CGPoint(x: 6.9, y: 13.5))
        case .merge:
            path.move(to: CGPoint(x: 4, y: 17.5))
            path.addLine(to: CGPoint(x: 4, y: 15))
            path.addQuadCurve(to: CGPoint(x: 7, y: 11.6), control: CGPoint(x: 4, y: 13.3))
            path.addQuadCurve(to: CGPoint(x: 10, y: 7), control: CGPoint(x: 10, y: 10))
            path.addLine(to: CGPoint(x: 10, y: 2.3))
            path.move(to: CGPoint(x: 16, y: 17.5))
            path.addLine(to: CGPoint(x: 16, y: 15))
            path.addQuadCurve(to: CGPoint(x: 13.2, y: 11.6), control: CGPoint(x: 16, y: 13.3))
            path.move(to: CGPoint(x: 6.1, y: 6.1))
            path.addLine(to: CGPoint(x: 10, y: 2.3))
            path.addLine(to: CGPoint(x: 13.9, y: 6.1))
        case .send:
            path.move(to: CGPoint(x: 2.1, y: 8.2))
            path.addLine(to: CGPoint(x: 17.6, y: 2.3))
            path.addLine(to: CGPoint(x: 12.1, y: 17.9))
            path.addLine(to: CGPoint(x: 8.6, y: 11.5))
            path.addLine(to: CGPoint(x: 2.1, y: 8.2))
            path.closeSubpath()
            path.move(to: CGPoint(x: 8.6, y: 11.5))
            path.addLine(to: CGPoint(x: 13, y: 7))
        case .sendUp:
            path.addEllipse(in: CGRect(x: 2, y: 2, width: 16, height: 16))
            path.move(to: CGPoint(x: 10, y: 14))
            path.addLine(to: CGPoint(x: 10, y: 6))
            path.addLine(to: CGPoint(x: 6.7, y: 9.2))
            path.move(to: CGPoint(x: 10, y: 6))
            path.addLine(to: CGPoint(x: 13.3, y: 9.2))
        case .doneCircle:
            path.move(to: CGPoint(x: 17.7, y: 9))
            path.addCurve(to: CGPoint(x: 13.1932391, y: 17.1329252), control1: CGPoint(x: 18.1543495, y: 12.4079495),
                          control2: CGPoint(x: 16.3237403, y: 15.7114768))
            path.addCurve(to: CGPoint(x: 4.1039037, y: 15.1734999), control1: CGPoint(x: 10.0627379, y: 18.5543735),
                          control2: CGPoint(x: 6.3707246, y: 17.7584711))
            path.addCurve(to: CGPoint(x: 3.3481972, y: 5.906123), control1: CGPoint(x: 1.8370828, y: 12.5885286), control2: CGPoint(x: 1.530121, y: 8.8241964))
            path.addCurve(to: CGPoint(x: 12, y: 2.5), control1: CGPoint(x: 5.1662734, y: 2.9880496), control2: CGPoint(x: 8.6805645, y: 1.6045105))
            path.move(to: CGPoint(x: 6.6, y: 9.3))
            path.addLine(to: CGPoint(x: 9.7, y: 12.3))
            path.addLine(to: CGPoint(x: 17.6, y: 3.2))
        case .selected:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
        case .verified:
            path.move(to: CGPoint(x: 10, y: 1.4))
            path.addLine(to: CGPoint(x: 13.2, y: 3.2))
            path.addLine(to: CGPoint(x: 16.1, y: 3.9))
            path.addLine(to: CGPoint(x: 16.8, y: 7))
            path.addLine(to: CGPoint(x: 18.6, y: 10))
            path.addLine(to: CGPoint(x: 16.8, y: 13))
            path.addLine(to: CGPoint(x: 16.1, y: 16.1))
            path.addLine(to: CGPoint(x: 13, y: 16.8))
            path.addLine(to: CGPoint(x: 10, y: 18.6))
            path.addLine(to: CGPoint(x: 7, y: 16.8))
            path.addLine(to: CGPoint(x: 3.9, y: 16.1))
            path.addLine(to: CGPoint(x: 3.2, y: 13))
            path.addLine(to: CGPoint(x: 1.4, y: 10))
            path.addLine(to: CGPoint(x: 3.2, y: 7))
            path.addLine(to: CGPoint(x: 3.9, y: 3.9))
            path.addLine(to: CGPoint(x: 7, y: 3.2))
            path.closeSubpath()
            path.move(to: CGPoint(x: 6.5, y: 10))
            path.addLine(to: CGPoint(x: 9, y: 12.4))
            path.addLine(to: CGPoint(x: 13.6, y: 7.6))
        case .checkbox:
            path.addRoundedRect(in: CGRect(x: 2.3, y: 2.3, width: 15.4, height: 15.4),
                                cornerSize: CGSize(width: 3.8, height: 3.8), style: .circular)
            path.move(to: CGPoint(x: 5.6, y: 9.9))
            path.addLine(to: CGPoint(x: 8.6, y: 13))
            path.addLine(to: CGPoint(x: 14.4, y: 6.9))
        case .emptyBox:
            path.addRoundedRect(in: CGRect(x: 2.3, y: 2.3, width: 15.4, height: 15.4),
                                cornerSize: CGSize(width: 3.8, height: 3.8), style: .circular)
        case .circle:
            path.addEllipse(in: CGRect(x: 2.2, y: 2.2, width: 15.6, height: 15.6))
        case .record:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
        case .half:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
        case .pending:
            path.move(to: CGPoint(x: 8, y: 2.3))
            path.addCurve(to: CGPoint(x: 12, y: 2.3), control1: CGPoint(x: 9.3118224, y: 1.9612889), control2: CGPoint(x: 10.6881776, y: 1.9612889))
            path.move(to: CGPoint(x: 15.5, y: 4.2))
            path.addQuadCurve(to: CGPoint(x: 17.6, y: 7.5), control: CGPoint(x: 17, y: 5.6))
            path.move(to: CGPoint(x: 17.6, y: 12.5))
            path.addQuadCurve(to: CGPoint(x: 15.5, y: 15.8), control: CGPoint(x: 17, y: 14.5))
            path.move(to: CGPoint(x: 12, y: 17.7))
            path.addQuadCurve(to: CGPoint(x: 8, y: 17.7), control: CGPoint(x: 10, y: 18.3))
            path.move(to: CGPoint(x: 4.5, y: 15.8))
            path.addQuadCurve(to: CGPoint(x: 2.4, y: 12.5), control: CGPoint(x: 3, y: 14.5))
            path.move(to: CGPoint(x: 2.4, y: 7.5))
            path.addQuadCurve(to: CGPoint(x: 4.5, y: 4.2), control: CGPoint(x: 3, y: 5.6))
        case .remove:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
            path.move(to: CGPoint(x: 6.2, y: 10))
            path.addLine(to: CGPoint(x: 13.8, y: 10))
        case .add:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
            path.move(to: CGPoint(x: 6.2, y: 10))
            path.addLine(to: CGPoint(x: 13.8, y: 10))
            path.move(to: CGPoint(x: 10, y: 6.2))
            path.addLine(to: CGPoint(x: 10, y: 13.8))
        case .clear:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
            path.move(to: CGPoint(x: 7.4, y: 7.4))
            path.addLine(to: CGPoint(x: 12.6, y: 12.6))
            path.move(to: CGPoint(x: 7.4, y: 12.6))
            path.addLine(to: CGPoint(x: 12.6, y: 7.4))
        case .options:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
        case .backspace:
            path.move(to: CGPoint(x: 1.5, y: 10))
            path.addLine(to: CGPoint(x: 6.4, y: 3.8))
            path.addLine(to: CGPoint(x: 15.9, y: 3.8))
            path.addQuadCurve(to: CGPoint(x: 18.3, y: 6), control: CGPoint(x: 18.3, y: 3.8))
            path.addLine(to: CGPoint(x: 18.3, y: 14))
            path.addQuadCurve(to: CGPoint(x: 15.9, y: 16.2), control: CGPoint(x: 18.3, y: 16.2))
            path.addLine(to: CGPoint(x: 6.4, y: 16.2))
            path.closeSubpath()
            path.move(to: CGPoint(x: 8.7, y: 7.4))
            path.addLine(to: CGPoint(x: 14, y: 12.6))
            path.move(to: CGPoint(x: 8.7, y: 12.6))
            path.addLine(to: CGPoint(x: 14, y: 7.4))
        case .edit:
            path.move(to: CGPoint(x: 2.2, y: 17.8))
            path.addLine(to: CGPoint(x: 3.7, y: 12.6))
            path.addLine(to: CGPoint(x: 13.7, y: 2.6))
            path.addQuadCurve(to: CGPoint(x: 16.1, y: 2.6), control: CGPoint(x: 14.9, y: 1.4))
            path.addLine(to: CGPoint(x: 17.4, y: 3.9))
            path.addQuadCurve(to: CGPoint(x: 17.4, y: 6.3), control: CGPoint(x: 18.6, y: 5.1))
            path.addLine(to: CGPoint(x: 7.4, y: 16.3))
            path.closeSubpath()
            path.move(to: CGPoint(x: 11.9, y: 4.4))
            path.addLine(to: CGPoint(x: 15.6, y: 8.1))
        case .write:
            path.move(to: CGPoint(x: 9.8, y: 3))
            path.addLine(to: CGPoint(x: 5.4, y: 3))
            path.addQuadCurve(to: CGPoint(x: 2.7, y: 5.5), control: CGPoint(x: 2.7, y: 3))
            path.addLine(to: CGPoint(x: 2.7, y: 14.8))
            path.addQuadCurve(to: CGPoint(x: 5.2, y: 17.3), control: CGPoint(x: 2.7, y: 17.3))
            path.addLine(to: CGPoint(x: 14.6, y: 17.3))
            path.addQuadCurve(to: CGPoint(x: 17.1, y: 14.8), control: CGPoint(x: 17.1, y: 17.3))
            path.addLine(to: CGPoint(x: 17.1, y: 10.6))
            path.move(to: CGPoint(x: 7.1, y: 12.9))
            path.addLine(to: CGPoint(x: 8, y: 9.5))
            path.addLine(to: CGPoint(x: 15.7, y: 1.8))
            path.addLine(to: CGPoint(x: 18.2, y: 4.3))
            path.addLine(to: CGPoint(x: 10.5, y: 12))
            path.closeSubpath()
        case .trash:
            path.move(to: CGPoint(x: 2.6, y: 5.3))
            path.addLine(to: CGPoint(x: 17.4, y: 5.3))
            path.move(to: CGPoint(x: 7.1, y: 5.3))
            path.addLine(to: CGPoint(x: 8, y: 2.4))
            path.addLine(to: CGPoint(x: 12, y: 2.4))
            path.addLine(to: CGPoint(x: 12.9, y: 5.3))
            path.move(to: CGPoint(x: 4.2, y: 5.3))
            path.addLine(to: CGPoint(x: 5.1, y: 15.6))
            path.addQuadCurve(to: CGPoint(x: 7.5, y: 17.8), control: CGPoint(x: 5.3, y: 17.8))
            path.addLine(to: CGPoint(x: 12.5, y: 17.8))
            path.addQuadCurve(to: CGPoint(x: 14.9, y: 15.6), control: CGPoint(x: 14.7, y: 17.8))
            path.addLine(to: CGPoint(x: 15.8, y: 5.3))
            path.move(to: CGPoint(x: 8.4, y: 9))
            path.addLine(to: CGPoint(x: 8.7, y: 14))
            path.move(to: CGPoint(x: 11.6, y: 9))
            path.addLine(to: CGPoint(x: 11.3, y: 14))
        case .copy:
            path.addRoundedRect(in: CGRect(x: 6.8, y: 6.8, width: 11, height: 11),
                                cornerSize: CGSize(width: 2.3, height: 2.3), style: .circular)
            path.move(to: CGPoint(x: 3.7, y: 13.1))
            path.addQuadCurve(to: CGPoint(x: 2, y: 10.4), control: CGPoint(x: 2, y: 12.7))
            path.addLine(to: CGPoint(x: 2, y: 5))
            path.addQuadCurve(to: CGPoint(x: 5, y: 2), control: CGPoint(x: 2, y: 2))
            path.addLine(to: CGPoint(x: 10.4, y: 2))
            path.addQuadCurve(to: CGPoint(x: 13.1, y: 3.7), control: CGPoint(x: 12.7, y: 2))
        case .play:
            path.move(to: CGPoint(x: 5.3, y: 2.9))
            path.addLine(to: CGPoint(x: 17.2, y: 10))
            path.addLine(to: CGPoint(x: 5.3, y: 17.1))
            path.closeSubpath()
        case .pause:
            path.move(to: CGPoint(x: 6.6, y: 3.9))
            path.addLine(to: CGPoint(x: 6.6, y: 16.1))
            path.move(to: CGPoint(x: 13.4, y: 3.9))
            path.addLine(to: CGPoint(x: 13.4, y: 16.1))
        case .pauseCircle:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
            path.move(to: CGPoint(x: 7.8, y: 6.8))
            path.addLine(to: CGPoint(x: 7.8, y: 13.2))
            path.move(to: CGPoint(x: 12.2, y: 6.8))
            path.addLine(to: CGPoint(x: 12.2, y: 13.2))
        case .stop:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
        case .skip:
            path.move(to: CGPoint(x: 3, y: 4))
            path.addLine(to: CGPoint(x: 12.7, y: 10))
            path.addLine(to: CGPoint(x: 3, y: 16))
            path.closeSubpath()
            path.move(to: CGPoint(x: 16.3, y: 3.7))
            path.addLine(to: CGPoint(x: 16.3, y: 16.3))
        case .list:
            path.move(to: CGPoint(x: 7.6, y: 5))
            path.addLine(to: CGPoint(x: 17.9, y: 5))
            path.move(to: CGPoint(x: 7.6, y: 10))
            path.addLine(to: CGPoint(x: 15.3, y: 10))
            path.move(to: CGPoint(x: 7.6, y: 15))
            path.addLine(to: CGPoint(x: 12.7, y: 15))
        case .checklist:
            path.move(to: CGPoint(x: 8.9, y: 5.5))
            path.addLine(to: CGPoint(x: 17.8, y: 5.5))
            path.move(to: CGPoint(x: 8.9, y: 10.4))
            path.addLine(to: CGPoint(x: 14.8, y: 10.4))
            path.move(to: CGPoint(x: 8.9, y: 15.3))
            path.addLine(to: CGPoint(x: 16.7, y: 15.3))
            path.move(to: CGPoint(x: 1.7, y: 5.1))
            path.addLine(to: CGPoint(x: 3.3, y: 6.7))
            path.addLine(to: CGPoint(x: 6.1, y: 3.4))
            path.move(to: CGPoint(x: 1.7, y: 10))
            path.addLine(to: CGPoint(x: 3.3, y: 11.6))
            path.addLine(to: CGPoint(x: 6.1, y: 8.4))
            path.addEllipse(in: CGRect(x: 2.6, y: 14.1, width: 2.6, height: 2.6))
        case .clipboard:
            path.addRoundedRect(in: CGRect(x: 6.9, y: 1.7, width: 6.2, height: 4),
                                cornerSize: CGSize(width: 1.2, height: 1.2), style: .circular)
            path.move(to: CGPoint(x: 6.6, y: 3.5))
            path.addLine(to: CGPoint(x: 5, y: 3.5))
            path.addQuadCurve(to: CGPoint(x: 3.1, y: 6), control: CGPoint(x: 3.1, y: 3.5))
            path.addLine(to: CGPoint(x: 3.1, y: 15.8))
            path.addQuadCurve(to: CGPoint(x: 5.4, y: 18), control: CGPoint(x: 3.1, y: 18))
            path.addLine(to: CGPoint(x: 14.6, y: 18))
            path.addQuadCurve(to: CGPoint(x: 16.9, y: 15.8), control: CGPoint(x: 16.9, y: 18))
            path.addLine(to: CGPoint(x: 16.9, y: 6))
            path.addQuadCurve(to: CGPoint(x: 14.6, y: 3.5), control: CGPoint(x: 16.9, y: 3.5))
            path.addLine(to: CGPoint(x: 13.3, y: 3.5))
            path.move(to: CGPoint(x: 6.9, y: 9.7))
            path.addLine(to: CGPoint(x: 13.1, y: 9.7))
            path.move(to: CGPoint(x: 6.9, y: 13.6))
            path.addLine(to: CGPoint(x: 10.7, y: 13.6))
        case .grid:
            path.addRoundedRect(in: CGRect(x: 2.5, y: 2.5, width: 5.5, height: 5.5),
                                cornerSize: CGSize(width: 1.3, height: 1.3), style: .circular)
            path.addRoundedRect(in: CGRect(x: 12, y: 2.5, width: 5.5, height: 5.5),
                                cornerSize: CGSize(width: 1.3, height: 1.3), style: .circular)
            path.addRoundedRect(in: CGRect(x: 2.5, y: 12, width: 5.5, height: 5.5),
                                cornerSize: CGSize(width: 1.3, height: 1.3), style: .circular)
            path.addRoundedRect(in: CGRect(x: 12, y: 12, width: 5.5, height: 5.5),
                                cornerSize: CGSize(width: 1.3, height: 1.3), style: .circular)
        case .hash:
            path.move(to: CGPoint(x: 8.4, y: 2.5))
            path.addLine(to: CGPoint(x: 5.5, y: 17.5))
            path.move(to: CGPoint(x: 14.4, y: 2.5))
            path.addLine(to: CGPoint(x: 11.5, y: 17.5))
            path.move(to: CGPoint(x: 3.7, y: 7.3))
            path.addLine(to: CGPoint(x: 17.5, y: 7.3))
            path.move(to: CGPoint(x: 2.5, y: 12.7))
            path.addLine(to: CGPoint(x: 16.3, y: 12.7))
        case .alarm:
            path.addEllipse(in: CGRect(x: 3.6, y: 4.4, width: 12.8, height: 12.8))
            path.move(to: CGPoint(x: 2, y: 5))
            path.addLine(to: CGPoint(x: 5.1, y: 2))
            path.move(to: CGPoint(x: 14.9, y: 2))
            path.addLine(to: CGPoint(x: 18, y: 5))
            path.move(to: CGPoint(x: 10, y: 7.6))
            path.addLine(to: CGPoint(x: 10, y: 11))
            path.addLine(to: CGPoint(x: 12.5, y: 12.5))
            path.move(to: CGPoint(x: 5, y: 15.5))
            path.addLine(to: CGPoint(x: 3.8, y: 17.5))
            path.move(to: CGPoint(x: 15, y: 15.5))
            path.addLine(to: CGPoint(x: 16.2, y: 17.5))
        case .timer:
            path.move(to: CGPoint(x: 16.8, y: 10.9))
            path.addCurve(to: CGPoint(x: 12.0197173, y: 17.5980429), control1: CGPoint(x: 16.8916098, y: 13.9528589),
                          control2: CGPoint(x: 14.9365464, y: 16.6922572))
            path.addCurve(to: CGPoint(x: 4.2861962, y: 14.7860092), control1: CGPoint(x: 9.1028882, y: 18.5038286),
                          control2: CGPoint(x: 5.939995, y: 17.3537494))
            path.addCurve(to: CGPoint(x: 4.9245766, y: 6.5819034), control1: CGPoint(x: 2.6323975, y: 12.218269), control2: CGPoint(x: 2.8934854, y: 8.8629138))
            path.addCurve(to: CGPoint(x: 13, y: 5), control1: CGPoint(x: 6.9556678, y: 4.300893), control2: CGPoint(x: 10.2583938, y: 3.6539184))
            path.move(to: CGPoint(x: 8, y: 1.6))
            path.addLine(to: CGPoint(x: 12, y: 1.6))
            path.move(to: CGPoint(x: 10, y: 1.6))
            path.addLine(to: CGPoint(x: 10, y: 4))
            path.move(to: CGPoint(x: 10, y: 11))
            path.addLine(to: CGPoint(x: 16.4, y: 4.7))
        case .history:
            path.move(to: CGPoint(x: 2, y: 4.3))
            path.addLine(to: CGPoint(x: 2, y: 8.7))
            path.addLine(to: CGPoint(x: 6.5, y: 8.7))
            path.move(to: CGPoint(x: 2.4, y: 8.6))
            path.addCurve(to: CGPoint(x: 9.5173429, y: 2.288132), control1: CGPoint(x: 2.9995767, y: 5.0877902), control2: CGPoint(x: 5.9586464, y: 2.4636005))
            path.addCurve(to: CGPoint(x: 17.2210913, y: 7.8692169), control1: CGPoint(x: 13.0760394, y: 2.1126634),
                          control2: CGPoint(x: 16.2789101, y: 4.4330265))
            path.addCurve(to: CGPoint(x: 13.4412949, y: 16.5990157), control1: CGPoint(x: 18.1632726, y: 11.3054073),
                          control2: CGPoint(x: 16.5918039, y: 14.9348634))
            path.addCurve(to: CGPoint(x: 4.1, y: 14.8), control1: CGPoint(x: 10.2907859, y: 18.263168), control2: CGPoint(x: 6.4070973, y: 17.5152185))
            path.move(to: CGPoint(x: 10, y: 6))
            path.addLine(to: CGPoint(x: 10, y: 10))
            path.addLine(to: CGPoint(x: 13, y: 12))
        case .deadline:
            path.move(to: CGPoint(x: 12.6, y: 17))
            path.addCurve(to: CGPoint(x: 4.4453002, y: 14.7836194), control1: CGPoint(x: 9.6846298, y: 18.0086184),
                          control2: CGPoint(x: 6.4490246, y: 17.1292074))
            path.addCurve(to: CGPoint(x: 3.530214, y: 6.3827808), control1: CGPoint(x: 2.4415758, y: 12.4380314), control2: CGPoint(x: 2.0784897, y: 9.1047638))
            path.addCurve(to: CGPoint(x: 11.0164775, y: 2.462662), control1: CGPoint(x: 4.9819382, y: 3.6607978), control2: CGPoint(x: 7.9523226, y: 2.1053811))
            path.addCurve(to: CGPoint(x: 17.4, y: 8), control1: CGPoint(x: 14.0806323, y: 2.8199429), control2: CGPoint(x: 16.6134734, y: 5.0170366))
            path.move(to: CGPoint(x: 9.8, y: 6))
            path.addLine(to: CGPoint(x: 9.8, y: 10))
            path.addLine(to: CGPoint(x: 6.9, y: 12))
            path.move(to: CGPoint(x: 16.5, y: 11))
            path.addLine(to: CGPoint(x: 16.5, y: 14.1))
        case .sand:
            path.move(to: CGPoint(x: 4.6, y: 2.3))
            path.addLine(to: CGPoint(x: 15.4, y: 2.3))
            path.addCurve(to: CGPoint(x: 10, y: 10), control1: CGPoint(x: 15, y: 7), control2: CGPoint(x: 13, y: 8.2))
            path.addCurve(to: CGPoint(x: 4.6, y: 2.3), control1: CGPoint(x: 7, y: 8.2), control2: CGPoint(x: 5, y: 7))
            path.closeSubpath()
            path.move(to: CGPoint(x: 4.6, y: 17.7))
            path.addCurve(to: CGPoint(x: 10, y: 10), control1: CGPoint(x: 5, y: 13), control2: CGPoint(x: 7, y: 11.8))
            path.addCurve(to: CGPoint(x: 15.4, y: 17.7), control1: CGPoint(x: 13, y: 11.8), control2: CGPoint(x: 15, y: 13))
            path.closeSubpath()
            path.move(to: CGPoint(x: 7.9, y: 6.6))
            path.addLine(to: CGPoint(x: 12.1, y: 6.6))
            path.move(to: CGPoint(x: 9.8, y: 14.6))
            path.addLine(to: CGPoint(x: 10.2, y: 14.6))
        case .nap:
            path.move(to: CGPoint(x: 5.2, y: 4.4))
            path.addCurve(to: CGPoint(x: 3.0560394, y: 12.5896693), control1: CGPoint(x: 2.8402138, y: 6.4111632), control2: CGPoint(x: 1.984417, y: 9.6802031))
            path.addCurve(to: CGPoint(x: 10, y: 17.4320511), control1: CGPoint(x: 4.1276618, y: 15.4991355), control2: CGPoint(x: 6.8994568, y: 17.4320511))
            path.addCurve(to: CGPoint(x: 16.9439606, y: 12.5896693), control1: CGPoint(x: 13.1005432, y: 17.4320511),
                          control2: CGPoint(x: 15.8723382, y: 15.4991355))
            path.addCurve(to: CGPoint(x: 14.8, y: 4.4), control1: CGPoint(x: 18.015583, y: 9.6802031), control2: CGPoint(x: 17.1597862, y: 6.4111632))
            path.move(to: CGPoint(x: 10, y: 1.8))
            path.addLine(to: CGPoint(x: 10, y: 10.1))
        case .night:
            path.move(to: CGPoint(x: 15.9, y: 13.9))
            path.addCurve(to: CGPoint(x: 6.6, y: 3.2), control1: CGPoint(x: 9.4, y: 15), control2: CGPoint(x: 4.6, y: 9.6))
            path.addCurve(to: CGPoint(x: 1.0024094, y: 11.0628191), control1: CGPoint(x: 3.1418773, y: 4.2132658),
                          control2: CGPoint(x: 0.8279954, y: 7.4635276))
            path.addCurve(to: CGPoint(x: 7.3340193, y: 18.3475746), control1: CGPoint(x: 1.1768235, y: 14.6621107),
                          control2: CGPoint(x: 3.7941277, y: 17.6734177))
            path.addCurve(to: CGPoint(x: 15.9, y: 13.9), control1: CGPoint(x: 10.8739109, y: 19.0217314), control2: CGPoint(x: 14.4148394, y: 17.1832328))
            path.closeSubpath()
            path.move(to: CGPoint(x: 11.3, y: 3.1))
            path.addLine(to: CGPoint(x: 17.2, y: 3.1))
            path.addLine(to: CGPoint(x: 11.3, y: 9.1))
            path.addLine(to: CGPoint(x: 17.2, y: 9.1))
        case .battery:
            path.addRoundedRect(in: CGRect(x: 1.6, y: 5.3, width: 14.4, height: 9.4),
                                cornerSize: CGSize(width: 2.5, height: 2.5), style: .circular)
            path.move(to: CGPoint(x: 18.5, y: 8.5))
            path.addLine(to: CGPoint(x: 18.5, y: 11.5))
            path.move(to: CGPoint(x: 5, y: 8.3))
            path.addLine(to: CGPoint(x: 5, y: 11.7))
        case .alertBell:
            path.move(to: CGPoint(x: 10, y: 3.1))
            path.addCurve(to: CGPoint(x: 4.4, y: 10), control1: CGPoint(x: 5.4, y: 3.1), control2: CGPoint(x: 4.9, y: 6))
            path.addQuadCurve(to: CGPoint(x: 2.7, y: 14.4), control: CGPoint(x: 4.1, y: 12))
            path.addLine(to: CGPoint(x: 17.3, y: 14.4))
            path.addQuadCurve(to: CGPoint(x: 15.6, y: 10), control: CGPoint(x: 15.9, y: 12.3))
            path.move(to: CGPoint(x: 8, y: 17))
            path.addQuadCurve(to: CGPoint(x: 12, y: 17), control: CGPoint(x: 10, y: 19.2))
        case .mute:
            path.move(to: CGPoint(x: 8, y: 3.3))
            path.addQuadCurve(to: CGPoint(x: 15.3, y: 8), control: CGPoint(x: 14, y: 1.8))
            path.addLine(to: CGPoint(x: 15.6, y: 10.6))
            path.move(to: CGPoint(x: 5.1, y: 6.8))
            path.addQuadCurve(to: CGPoint(x: 2.5, y: 14.3), control: CGPoint(x: 4.9, y: 11.3))
            path.addLine(to: CGPoint(x: 12.4, y: 14.3))
            path.move(to: CGPoint(x: 8.2, y: 17))
            path.addQuadCurve(to: CGPoint(x: 11.8, y: 17), control: CGPoint(x: 10, y: 18.9))
            path.move(to: CGPoint(x: 2.3, y: 2.3))
            path.addLine(to: CGPoint(x: 17.7, y: 17.7))
        case .code:
            path.move(to: CGPoint(x: 2.2, y: 4))
            path.addLine(to: CGPoint(x: 2.2, y: 16))
            path.move(to: CGPoint(x: 5.4, y: 4))
            path.addLine(to: CGPoint(x: 5.4, y: 13.3))
            path.move(to: CGPoint(x: 9, y: 4))
            path.addLine(to: CGPoint(x: 9, y: 16))
            path.move(to: CGPoint(x: 11.5, y: 4))
            path.addLine(to: CGPoint(x: 11.5, y: 13.3))
            path.move(to: CGPoint(x: 14.7, y: 4))
            path.addLine(to: CGPoint(x: 14.7, y: 13.3))
            path.move(to: CGPoint(x: 17.8, y: 4))
            path.addLine(to: CGPoint(x: 17.8, y: 16))
        case .readCode:
            path.move(to: CGPoint(x: 2, y: 7))
            path.addLine(to: CGPoint(x: 2, y: 3.1))
            path.addLine(to: CGPoint(x: 6.3, y: 3.1))
            path.move(to: CGPoint(x: 13.7, y: 3.1))
            path.addLine(to: CGPoint(x: 18, y: 3.1))
            path.addLine(to: CGPoint(x: 18, y: 7))
            path.move(to: CGPoint(x: 18, y: 13))
            path.addLine(to: CGPoint(x: 18, y: 16.9))
            path.addLine(to: CGPoint(x: 13.7, y: 16.9))
            path.move(to: CGPoint(x: 6.3, y: 16.9))
            path.addLine(to: CGPoint(x: 2, y: 16.9))
            path.addLine(to: CGPoint(x: 2, y: 13))
            path.move(to: CGPoint(x: 5.4, y: 7.2))
            path.addLine(to: CGPoint(x: 5.4, y: 12.8))
            path.move(to: CGPoint(x: 8.5, y: 7.2))
            path.addLine(to: CGPoint(x: 8.5, y: 12.8))
            path.move(to: CGPoint(x: 11, y: 7.2))
            path.addLine(to: CGPoint(x: 11, y: 11))
            path.move(to: CGPoint(x: 14.6, y: 7.2))
            path.addLine(to: CGPoint(x: 14.6, y: 12.8))
        case .mail:
            path.addRoundedRect(in: CGRect(x: 2, y: 4, width: 16, height: 12),
                                cornerSize: CGSize(width: 2.8, height: 2.8), style: .circular)
            path.move(to: CGPoint(x: 2.9, y: 5))
            path.addLine(to: CGPoint(x: 8.7, y: 10.3))
            path.addQuadCurve(to: CGPoint(x: 11.3, y: 10.3), control: CGPoint(x: 10, y: 11.4))
            path.addLine(to: CGPoint(x: 17.1, y: 5))
        case .visible:
            path.move(to: CGPoint(x: 1.5, y: 10))
            path.addCurve(to: CGPoint(x: 18.5, y: 10), control1: CGPoint(x: 5.7, y: 2), control2: CGPoint(x: 14.3, y: 2))
            path.addCurve(to: CGPoint(x: 1.5, y: 10), control1: CGPoint(x: 14.3, y: 18), control2: CGPoint(x: 5.7, y: 18))
            path.closeSubpath()
            path.addEllipse(in: CGRect(x: 7.3, y: 7.3, width: 5.4, height: 5.4))
        case .hidden:
            path.move(to: CGPoint(x: 7.3, y: 4.6))
            path.addQuadCurve(to: CGPoint(x: 18.5, y: 10), control: CGPoint(x: 14, y: 2.5))
            path.addLine(to: CGPoint(x: 16, y: 13))
            path.move(to: CGPoint(x: 12.7, y: 15.4))
            path.addQuadCurve(to: CGPoint(x: 1.5, y: 10), control: CGPoint(x: 6.3, y: 17.6))
            path.addLine(to: CGPoint(x: 4.7, y: 6.1))
            path.move(to: CGPoint(x: 2.5, y: 2.2))
            path.addLine(to: CGPoint(x: 17.5, y: 17.8))
        case .notice:
            path.move(to: CGPoint(x: 10, y: 3))
            path.addLine(to: CGPoint(x: 10, y: 11))
        case .error:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
            path.move(to: CGPoint(x: 10, y: 5.8))
            path.addLine(to: CGPoint(x: 10, y: 10.7))
        case .warning:
            path.move(to: CGPoint(x: 8.4, y: 3.6))
            path.addQuadCurve(to: CGPoint(x: 11.6, y: 3.6), control: CGPoint(x: 10, y: 0.7))
            path.addLine(to: CGPoint(x: 18.1, y: 15))
            path.addQuadCurve(to: CGPoint(x: 16.4, y: 17.5), control: CGPoint(x: 19.2, y: 17.5))
            path.addLine(to: CGPoint(x: 3.6, y: 17.5))
            path.addQuadCurve(to: CGPoint(x: 1.9, y: 15), control: CGPoint(x: 0.8, y: 17.5))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10, y: 7.3))
            path.addLine(to: CGPoint(x: 10, y: 10.8))
        case .syncAlert:
            path.move(to: CGPoint(x: 2.2, y: 3.6))
            path.addLine(to: CGPoint(x: 2.2, y: 8))
            path.addLine(to: CGPoint(x: 6.3, y: 8))
            path.move(to: CGPoint(x: 2.5, y: 7.7))
            path.addQuadCurve(to: CGPoint(x: 15.1, y: 3.9), control: CGPoint(x: 5.9, y: -1))
            path.move(to: CGPoint(x: 17.8, y: 16.4))
            path.addLine(to: CGPoint(x: 17.8, y: 12))
            path.addLine(to: CGPoint(x: 13.7, y: 12))
            path.move(to: CGPoint(x: 17.5, y: 12.3))
            path.addQuadCurve(to: CGPoint(x: 4.9, y: 16.1), control: CGPoint(x: 14.1, y: 21))
            path.move(to: CGPoint(x: 10, y: 6))
            path.addLine(to: CGPoint(x: 10, y: 10))
        case .help:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
            path.move(to: CGPoint(x: 7.1, y: 7.4))
            path.addCurve(to: CGPoint(x: 13, y: 7.3), control1: CGPoint(x: 7.2, y: 4), control2: CGPoint(x: 13, y: 4.1))
            path.addCurve(to: CGPoint(x: 10, y: 11.3), control1: CGPoint(x: 13, y: 9.4), control2: CGPoint(x: 10, y: 9.5))
        case .folder:
            path.move(to: CGPoint(x: 16.7, y: 6))
            path.addLine(to: CGPoint(x: 9.8, y: 6))
            path.addLine(to: CGPoint(x: 7.5, y: 3.2))
            path.addLine(to: CGPoint(x: 3.8, y: 3.2))
            path.addQuadCurve(to: CGPoint(x: 2, y: 5), control: CGPoint(x: 2, y: 3.2))
            path.addLine(to: CGPoint(x: 2, y: 15))
            path.addQuadCurve(to: CGPoint(x: 4, y: 17), control: CGPoint(x: 2, y: 17))
            path.addLine(to: CGPoint(x: 16, y: 17))
            path.addQuadCurve(to: CGPoint(x: 18, y: 15), control: CGPoint(x: 18, y: 17))
            path.addLine(to: CGPoint(x: 18, y: 9))
            path.move(to: CGPoint(x: 8.4, y: 9.8))
            path.addCurve(to: CGPoint(x: 12, y: 9.6), control1: CGPoint(x: 8.5, y: 7.6), control2: CGPoint(x: 12, y: 7.8))
            path.addCurve(to: CGPoint(x: 10, y: 12), control1: CGPoint(x: 12, y: 10.9), control2: CGPoint(x: 10, y: 10.8))
        case .scheduled:
            path.move(to: CGPoint(x: 8, y: 17.6))
            path.addLine(to: CGPoint(x: 5.4, y: 17.6))
            path.addQuadCurve(to: CGPoint(x: 3, y: 15.2), control: CGPoint(x: 3, y: 17.6))
            path.addLine(to: CGPoint(x: 3, y: 4.7))
            path.addQuadCurve(to: CGPoint(x: 5.4, y: 2.3), control: CGPoint(x: 3, y: 2.3))
            path.addLine(to: CGPoint(x: 12, y: 2.3))
            path.addLine(to: CGPoint(x: 16, y: 6.3))
            path.move(to: CGPoint(x: 6.5, y: 6.4))
            path.addLine(to: CGPoint(x: 9, y: 6.4))
            path.move(to: CGPoint(x: 6.5, y: 10))
            path.addLine(to: CGPoint(x: 8, y: 10))
            path.addEllipse(in: CGRect(x: 9.8, y: 9.6, width: 8.4, height: 8.4))
            path.move(to: CGPoint(x: 14, y: 12))
            path.addLine(to: CGPoint(x: 14, y: 13.9))
            path.addLine(to: CGPoint(x: 15.5, y: 14.6))
        case .draft:
            path.move(to: CGPoint(x: 15.9, y: 9))
            path.addLine(to: CGPoint(x: 15.9, y: 6.2))
            path.addLine(to: CGPoint(x: 12, y: 2.3))
            path.addLine(to: CGPoint(x: 5.5, y: 2.3))
            path.addQuadCurve(to: CGPoint(x: 3, y: 4.8), control: CGPoint(x: 3, y: 2.3))
            path.addLine(to: CGPoint(x: 3, y: 15))
            path.addQuadCurve(to: CGPoint(x: 5.5, y: 17.7), control: CGPoint(x: 3, y: 17.7))
            path.addLine(to: CGPoint(x: 9.1, y: 17.7))
            path.move(to: CGPoint(x: 6.6, y: 6.4))
            path.addLine(to: CGPoint(x: 9.2, y: 6.4))
            path.move(to: CGPoint(x: 6.6, y: 9.8))
            path.addLine(to: CGPoint(x: 11, y: 9.8))
        case .inbox:
            path.move(to: CGPoint(x: 1.9, y: 11))
            path.addLine(to: CGPoint(x: 5, y: 4))
            path.addLine(to: CGPoint(x: 15, y: 4))
            path.addLine(to: CGPoint(x: 18.1, y: 11))
            path.addLine(to: CGPoint(x: 18.1, y: 14))
            path.addQuadCurve(to: CGPoint(x: 15.4, y: 16.6), control: CGPoint(x: 18.1, y: 16.6))
            path.addLine(to: CGPoint(x: 4.6, y: 16.6))
            path.addQuadCurve(to: CGPoint(x: 1.9, y: 14), control: CGPoint(x: 1.9, y: 16.6))
            path.closeSubpath()
            path.move(to: CGPoint(x: 2, y: 11))
            path.addLine(to: CGPoint(x: 6.3, y: 11))
            path.addLine(to: CGPoint(x: 7.7, y: 13))
            path.addLine(to: CGPoint(x: 12.3, y: 13))
            path.addLine(to: CGPoint(x: 13.7, y: 11))
            path.addLine(to: CGPoint(x: 18, y: 11))
        case .cloudUp:
            path.move(to: CGPoint(x: 5.2, y: 14.8))
            path.addCurve(to: CGPoint(x: 4.5, y: 7.6), control1: CGPoint(x: 0.7, y: 14.7), control2: CGPoint(x: 0.6, y: 8.5))
            path.addCurve(to: CGPoint(x: 15.1, y: 7.4), control1: CGPoint(x: 5.5, y: 1.3), control2: CGPoint(x: 14.3, y: 1.5))
            path.addCurve(to: CGPoint(x: 14.7, y: 14.8), control1: CGPoint(x: 19.2, y: 8.1), control2: CGPoint(x: 19.4, y: 14.8))
            path.move(to: CGPoint(x: 10, y: 17.9))
            path.addLine(to: CGPoint(x: 10, y: 9.5))
            path.move(to: CGPoint(x: 7, y: 12.4))
            path.addLine(to: CGPoint(x: 10, y: 9.5))
            path.addLine(to: CGPoint(x: 13, y: 12.4))
        case .local:
            path.move(to: CGPoint(x: 8, y: 3.8))
            path.addCurve(to: CGPoint(x: 15.1, y: 7.5), control1: CGPoint(x: 11.3, y: 2.1), control2: CGPoint(x: 14.5, y: 4.5))
            path.addQuadCurve(to: CGPoint(x: 17.4, y: 14), control: CGPoint(x: 20, y: 9))
            path.move(to: CGPoint(x: 4.5, y: 7.6))
            path.addCurve(to: CGPoint(x: 5.6, y: 15.7), control1: CGPoint(x: 0.6, y: 8.6), control2: CGPoint(x: 0.8, y: 15.7))
            path.addLine(to: CGPoint(x: 12.5, y: 15.7))
            path.move(to: CGPoint(x: 2, y: 2))
            path.addLine(to: CGPoint(x: 18, y: 18))
        case .offline:
            path.move(to: CGPoint(x: 2.2, y: 2.2))
            path.addLine(to: CGPoint(x: 17.8, y: 17.8))
            path.move(to: CGPoint(x: 8.6, y: 4.6))
            path.addQuadCurve(to: CGPoint(x: 18.3, y: 7.6), control: CGPoint(x: 14.1, y: 3.9))
            path.move(to: CGPoint(x: 1.7, y: 7.6))
            path.addLine(to: CGPoint(x: 4.3, y: 5.9))
            path.move(to: CGPoint(x: 4.9, y: 10.6))
            path.addLine(to: CGPoint(x: 7.5, y: 9.7))
            path.move(to: CGPoint(x: 13, y: 9.2))
            path.addLine(to: CGPoint(x: 15.1, y: 10.6))
        case .wifi:
            path.move(to: CGPoint(x: 1.6, y: 7))
            path.addQuadCurve(to: CGPoint(x: 14, y: 4.9), control: CGPoint(x: 7, y: 2.3))
            path.move(to: CGPoint(x: 4.1, y: 10.7))
            path.addQuadCurve(to: CGPoint(x: 12.7, y: 9.3), control: CGPoint(x: 8.2, y: 7.5))
            path.move(to: CGPoint(x: 17, y: 7))
            path.addLine(to: CGPoint(x: 17, y: 12.3))
        case .waves:
            path.move(to: CGPoint(x: 5.9, y: 7.7))
            path.addQuadCurve(to: CGPoint(x: 5.9, y: 12.3), control: CGPoint(x: 7.6, y: 10))
            path.move(to: CGPoint(x: 9.6, y: 5.1))
            path.addQuadCurve(to: CGPoint(x: 9.6, y: 14.9), control: CGPoint(x: 13.4, y: 10))
            path.move(to: CGPoint(x: 13.5, y: 2.6))
            path.addQuadCurve(to: CGPoint(x: 13.5, y: 17.4), control: CGPoint(x: 19.6, y: 10))
        case .desktop:
            path.addRoundedRect(in: CGRect(x: 1.9, y: 3.1, width: 16.2, height: 10.3),
                                cornerSize: CGSize(width: 2.5, height: 2.5), style: .circular)
            path.move(to: CGPoint(x: 10, y: 13.4))
            path.addLine(to: CGPoint(x: 10, y: 17))
            path.move(to: CGPoint(x: 6.4, y: 17))
            path.addLine(to: CGPoint(x: 13.6, y: 17))
            path.move(to: CGPoint(x: 12.7, y: 6.2))
            path.addLine(to: CGPoint(x: 14.6, y: 6.2))
        case .server:
            path.addRoundedRect(in: CGRect(x: 2.1, y: 2.8, width: 15.8, height: 5.8),
                                cornerSize: CGSize(width: 1.9, height: 1.9), style: .circular)
            path.addRoundedRect(in: CGRect(x: 2.1, y: 11.4, width: 15.8, height: 5.8),
                                cornerSize: CGSize(width: 1.9, height: 1.9), style: .circular)
            path.move(to: CGPoint(x: 5.4, y: 5.7))
            path.addLine(to: CGPoint(x: 7.4, y: 5.7))
            path.move(to: CGPoint(x: 5.4, y: 14.3))
            path.addLine(to: CGPoint(x: 7.4, y: 14.3))
        case .pass:
            path.move(to: CGPoint(x: 8.3, y: 12.3))
            path.addLine(to: CGPoint(x: 3, y: 17.6))
            path.move(to: CGPoint(x: 4.9, y: 15.7))
            path.addLine(to: CGPoint(x: 3, y: 13.8))
            path.move(to: CGPoint(x: 7.3, y: 13.3))
            path.addLine(to: CGPoint(x: 5.4, y: 11.4))
            path.addEllipse(in: CGRect(x: 7.3, y: 1.8, width: 10.6, height: 10.6))
        case .connect:
            path.move(to: CGPoint(x: 12.8, y: 9.2))
            path.addLine(to: CGPoint(x: 15.2, y: 6.8))
            path.addCurve(to: CGPoint(x: 11.5, y: 2.8), control1: CGPoint(x: 18.2, y: 3.9), control2: CGPoint(x: 14.1, y: 0.2))
            path.addLine(to: CGPoint(x: 8.3, y: 6))
            path.move(to: CGPoint(x: 6.9, y: 10.1))
            path.addLine(to: CGPoint(x: 3.2, y: 13.8))
            path.addCurve(to: CGPoint(x: 7.2, y: 17.3), control1: CGPoint(x: 0.5, y: 16.7), control2: CGPoint(x: 4.4, y: 20.1))
            path.addLine(to: CGPoint(x: 10.3, y: 14.2))
            path.move(to: CGPoint(x: 7.3, y: 12.7))
            path.addLine(to: CGPoint(x: 11.9, y: 8.1))
            path.move(to: CGPoint(x: 15.9, y: 12.1))
            path.addLine(to: CGPoint(x: 15.9, y: 17.7))
            path.move(to: CGPoint(x: 13.1, y: 14.9))
            path.addLine(to: CGPoint(x: 18.6, y: 14.9))
        case .privacy:
            path.move(to: CGPoint(x: 5, y: 10.1))
            path.addLine(to: CGPoint(x: 5, y: 5.7))
            path.addCurve(to: CGPoint(x: 6.5, y: 4.2), control1: CGPoint(x: 5, y: 4.8715729), control2: CGPoint(x: 5.6715729, y: 4.2))
            path.addCurve(to: CGPoint(x: 8, y: 5.7), control1: CGPoint(x: 7.3284271, y: 4.2), control2: CGPoint(x: 8, y: 4.8715729))
            path.addLine(to: CGPoint(x: 8, y: 9))
            path.addLine(to: CGPoint(x: 8, y: 3.4))
            path.addCurve(to: CGPoint(x: 9.5, y: 1.9), control1: CGPoint(x: 8, y: 2.5715729), control2: CGPoint(x: 8.6715729, y: 1.9))
            path.addCurve(to: CGPoint(x: 11, y: 3.4), control1: CGPoint(x: 10.3284271, y: 1.9), control2: CGPoint(x: 11, y: 2.5715729))
            path.addLine(to: CGPoint(x: 11, y: 9))
            path.addLine(to: CGPoint(x: 11, y: 4.2))
            path.addCurve(to: CGPoint(x: 12.5, y: 2.7), control1: CGPoint(x: 11, y: 3.3715729), control2: CGPoint(x: 11.6715729, y: 2.7))
            path.addCurve(to: CGPoint(x: 14, y: 4.2), control1: CGPoint(x: 13.3284271, y: 2.7), control2: CGPoint(x: 14, y: 3.3715729))
            path.addLine(to: CGPoint(x: 14, y: 9))
            path.addLine(to: CGPoint(x: 14, y: 6))
            path.addCurve(to: CGPoint(x: 15.5, y: 4.5), control1: CGPoint(x: 14, y: 5.1715729), control2: CGPoint(x: 14.6715729, y: 4.5))
            path.addCurve(to: CGPoint(x: 17, y: 6), control1: CGPoint(x: 16.3284271, y: 4.5), control2: CGPoint(x: 17, y: 5.1715729))
            path.addLine(to: CGPoint(x: 17, y: 12))
            path.addQuadCurve(to: CGPoint(x: 10.8, y: 18), control: CGPoint(x: 16.6, y: 18))
            path.addQuadCurve(to: CGPoint(x: 4.7, y: 14.9), control: CGPoint(x: 6.9, y: 18))
            path.addLine(to: CGPoint(x: 2.1, y: 10.6))
            path.addQuadCurve(to: CGPoint(x: 3.5, y: 8.7), control: CGPoint(x: 1.4, y: 8.1))
            path.addLine(to: CGPoint(x: 6.9, y: 11.9))
        case .account:
            path.addEllipse(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8))
            path.addEllipse(in: CGRect(x: 7.55, y: 5.75, width: 4.9, height: 4.9))
            path.move(to: CGPoint(x: 4.8, y: 15.6))
            path.addCurve(to: CGPoint(x: 15.2, y: 15.6), control1: CGPoint(x: 6, y: 11.5), control2: CGPoint(x: 14, y: 11.5))
        case .approval:
            path.move(to: CGPoint(x: 8.9, y: 17.6))
            path.addCurve(to: CGPoint(x: 2.1534707, y: 9.9823433), control1: CGPoint(x: 5.0547005, y: 17.1201714),
                          control2: CGPoint(x: 2.1650894, y: 13.8574471))
            path.addCurve(to: CGPoint(x: 8.8541992, y: 2.3243679), control1: CGPoint(x: 2.1418521, y: 6.1072396), control2: CGPoint(x: 5.0118462, y: 2.8272463))
            path.addCurve(to: CGPoint(x: 17.3, y: 8), control1: CGPoint(x: 12.6965523, y: 1.8214895), control2: CGPoint(x: 16.3139796, y: 4.2524237))
            path.addEllipse(in: CGRect(x: 7.3, y: 5.5, width: 5, height: 5))
            path.move(to: CGPoint(x: 4.6, y: 15.4))
            path.addQuadCurve(to: CGPoint(x: 9, y: 12.5), control: CGPoint(x: 5.5, y: 12.5))
            path.move(to: CGPoint(x: 11.6, y: 15))
            path.addLine(to: CGPoint(x: 13.9, y: 17.3))
            path.addLine(to: CGPoint(x: 18.2, y: 12.1))
        case .accountAlert:
            path.move(to: CGPoint(x: 11, y: 17.6))
            path.addCurve(to: CGPoint(x: 2.3767205, y: 11.3261243), control1: CGPoint(x: 6.9082028, y: 18.1596577),
                          control2: CGPoint(x: 3.1035256, y: 15.391561))
            path.addCurve(to: CGPoint(x: 8.2920842, y: 2.4530788), control1: CGPoint(x: 1.6499154, y: 7.2606877), control2: CGPoint(x: 4.259833, y: 3.3458112))
            path.addCurve(to: CGPoint(x: 17.4, y: 8), control1: CGPoint(x: 12.3243354, y: 1.5603464), control2: CGPoint(x: 16.342839, y: 4.0077035))
            path.addEllipse(in: CGRect(x: 7.3, y: 5.5, width: 5, height: 5))
            path.move(to: CGPoint(x: 4.6, y: 15.4))
            path.addQuadCurve(to: CGPoint(x: 12, y: 12.7), control: CGPoint(x: 6.2, y: 11.3))
            path.move(to: CGPoint(x: 16.4, y: 10.8))
            path.addLine(to: CGPoint(x: 16.4, y: 14))
        case .brain:
            path.move(to: CGPoint(x: 10, y: 5))
            path.addCurve(to: CGPoint(x: 7, y: 2), control1: CGPoint(x: 10, y: 3.3431458), control2: CGPoint(x: 8.6568542, y: 2))
            path.addCurve(to: CGPoint(x: 4, y: 5), control1: CGPoint(x: 5.3431458, y: 2), control2: CGPoint(x: 4, y: 3.3431458))
            path.addQuadCurve(to: CGPoint(x: 2.8, y: 10), control: CGPoint(x: 0.5, y: 7))
            path.addQuadCurve(to: CGPoint(x: 5.2, y: 15.1), control: CGPoint(x: 0.4, y: 14.5))
            path.addCurve(to: CGPoint(x: 10, y: 15), control1: CGPoint(x: 5.7, y: 19.3), control2: CGPoint(x: 10, y: 18.4))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10, y: 5))
            path.addCurve(to: CGPoint(x: 13, y: 2), control1: CGPoint(x: 10, y: 3.3431458), control2: CGPoint(x: 11.3431458, y: 2))
            path.addCurve(to: CGPoint(x: 16, y: 5), control1: CGPoint(x: 14.6568542, y: 2), control2: CGPoint(x: 16, y: 3.3431458))
            path.addQuadCurve(to: CGPoint(x: 17.2, y: 10), control: CGPoint(x: 19.5, y: 7))
            path.addQuadCurve(to: CGPoint(x: 14.8, y: 15.1), control: CGPoint(x: 19.6, y: 14.5))
            path.addCurve(to: CGPoint(x: 10, y: 15), control1: CGPoint(x: 14.3, y: 19.3), control2: CGPoint(x: 10, y: 18.4))
            path.move(to: CGPoint(x: 4, y: 5))
            path.addLine(to: CGPoint(x: 6, y: 7))
            path.move(to: CGPoint(x: 14, y: 9))
            path.addLine(to: CGPoint(x: 17.2, y: 10))
            path.move(to: CGPoint(x: 5.2, y: 15.1))
            path.addLine(to: CGPoint(x: 6.6, y: 12.4))
        case .health:
            path.addRoundedRect(in: CGRect(x: 2.1, y: 2.1, width: 15.8, height: 15.8),
                                cornerSize: CGSize(width: 3.8, height: 3.8), style: .circular)
            path.move(to: CGPoint(x: 10, y: 13.7))
            path.addCurve(to: CGPoint(x: 10, y: 7.3), control1: CGPoint(x: 0.9, y: 7), control2: CGPoint(x: 7.9, y: 4.2))
            path.addCurve(to: CGPoint(x: 10, y: 13.7), control1: CGPoint(x: 12.1, y: 4.2), control2: CGPoint(x: 19.1, y: 7))
            path.closeSubpath()
        case .report:
            path.move(to: CGPoint(x: 5.7, y: 3.9))
            path.addQuadCurve(to: CGPoint(x: 3, y: 6.5), control: CGPoint(x: 3, y: 3.9))
            path.addLine(to: CGPoint(x: 3, y: 15.5))
            path.addQuadCurve(to: CGPoint(x: 5.5, y: 18), control: CGPoint(x: 3, y: 18))
            path.addLine(to: CGPoint(x: 14.5, y: 18))
            path.addQuadCurve(to: CGPoint(x: 17, y: 15.5), control: CGPoint(x: 17, y: 18))
            path.addLine(to: CGPoint(x: 17, y: 6.5))
            path.addQuadCurve(to: CGPoint(x: 14.3, y: 3.9), control: CGPoint(x: 17, y: 3.9))
            path.addRoundedRect(in: CGRect(x: 7, y: 1.8, width: 6, height: 3.4),
                                cornerSize: CGSize(width: 1.4, height: 1.4), style: .circular)
            path.move(to: CGPoint(x: 6.5, y: 11.6))
            path.addLine(to: CGPoint(x: 8.1, y: 11.6))
            path.addLine(to: CGPoint(x: 9.6, y: 8.5))
            path.addLine(to: CGPoint(x: 11.3, y: 14.1))
            path.addLine(to: CGPoint(x: 12.5, y: 11.5))
            path.addLine(to: CGPoint(x: 13.8, y: 11.5))
        case .noHeart:
            path.move(to: CGPoint(x: 8, y: 3.7))
            path.addLine(to: CGPoint(x: 10, y: 5.3))
            path.addCurve(to: CGPoint(x: 17.4, y: 10.2), control1: CGPoint(x: 14, y: 1), control2: CGPoint(x: 19.7, y: 4.9))
            path.addLine(to: CGPoint(x: 16.3, y: 12.1))
            path.move(to: CGPoint(x: 2.6, y: 6.5))
            path.addCurve(to: CGPoint(x: 10, y: 17.4), control1: CGPoint(x: 0.7, y: 10), control2: CGPoint(x: 6.6, y: 15.4))
            path.addLine(to: CGPoint(x: 12.8, y: 15.4))
            path.move(to: CGPoint(x: 2, y: 2))
            path.addLine(to: CGPoint(x: 18, y: 18))
        case .energy:
            path.move(to: CGPoint(x: 7.8, y: 4))
            path.addCurve(to: CGPoint(x: 10, y: 17.5), control1: CGPoint(x: 3.5, y: 0.8), control2: CGPoint(x: -3.2, y: 8.4))
            path.addCurve(to: CGPoint(x: 16.8, y: 4.7), control1: CGPoint(x: 13.5, y: 15.2), control2: CGPoint(x: 20.7, y: 8.8))
            path.addQuadCurve(to: CGPoint(x: 13.8, y: 3.5), control: CGPoint(x: 15.5, y: 3.2))
            path.move(to: CGPoint(x: 11.5, y: 2.4))
            path.addLine(to: CGPoint(x: 7.7, y: 8.6))
            path.addLine(to: CGPoint(x: 12, y: 8.6))
            path.addLine(to: CGPoint(x: 9.9, y: 13.1))
        case .medical:
            path.move(to: CGPoint(x: 4.6, y: 2.6))
            path.addLine(to: CGPoint(x: 2.7, y: 2.6))
            path.addLine(to: CGPoint(x: 2.7, y: 7))
            path.addCurve(to: CGPoint(x: 7.1, y: 11.4), control1: CGPoint(x: 2.7, y: 9.4300529), control2: CGPoint(x: 4.6699471, y: 11.4))
            path.addCurve(to: CGPoint(x: 11.5, y: 7), control1: CGPoint(x: 9.5300529, y: 11.4), control2: CGPoint(x: 11.5, y: 9.4300529))
            path.addLine(to: CGPoint(x: 11.5, y: 2.6))
            path.addLine(to: CGPoint(x: 9.6, y: 2.6))
            path.move(to: CGPoint(x: 7.1, y: 11.5))
            path.addLine(to: CGPoint(x: 7.1, y: 13.3))
            path.addCurve(to: CGPoint(x: 11.6, y: 17.8), control1: CGPoint(x: 7.1, y: 15.7852814), control2: CGPoint(x: 9.1147186, y: 17.8))
            path.addCurve(to: CGPoint(x: 16.1, y: 13.3), control1: CGPoint(x: 14.0852814, y: 17.8), control2: CGPoint(x: 16.1, y: 15.7852814))
            path.addLine(to: CGPoint(x: 16.1, y: 11.1))
            path.addEllipse(in: CGRect(x: 13.9, y: 6.5, width: 4.4, height: 4.4))
        case .location:
            path.move(to: CGPoint(x: 2.3, y: 9.2))
            path.addLine(to: CGPoint(x: 17.8, y: 2.3))
            path.addLine(to: CGPoint(x: 10.9, y: 17.8))
            path.addLine(to: CGPoint(x: 9.2, y: 10.8))
            path.closeSubpath()
        case .map:
            path.move(to: CGPoint(x: 1.9, y: 5))
            path.addLine(to: CGPoint(x: 7.4, y: 2.8))
            path.addLine(to: CGPoint(x: 12.6, y: 5.1))
            path.addLine(to: CGPoint(x: 18.1, y: 2.8))
            path.addLine(to: CGPoint(x: 18.1, y: 15))
            path.addLine(to: CGPoint(x: 12.6, y: 17.2))
            path.addLine(to: CGPoint(x: 7.4, y: 14.9))
            path.addLine(to: CGPoint(x: 1.9, y: 17.2))
            path.closeSubpath()
            path.move(to: CGPoint(x: 7.4, y: 2.8))
            path.addLine(to: CGPoint(x: 7.4, y: 14.9))
            path.move(to: CGPoint(x: 12.6, y: 5.1))
            path.addLine(to: CGPoint(x: 12.6, y: 17.2))
        case .flag:
            path.move(to: CGPoint(x: 3.3, y: 18.1))
            path.addLine(to: CGPoint(x: 3.3, y: 3))
            path.addQuadCurve(to: CGPoint(x: 10.7, y: 3), control: CGPoint(x: 6.6, y: 0.8))
            path.addQuadCurve(to: CGPoint(x: 17.1, y: 3), control: CGPoint(x: 13.7, y: 4.8))
            path.addLine(to: CGPoint(x: 15.6, y: 10.3))
            path.addQuadCurve(to: CGPoint(x: 10.1, y: 10.3), control: CGPoint(x: 13.5, y: 12))
            path.addQuadCurve(to: CGPoint(x: 3.3, y: 10.4), control: CGPoint(x: 6.8, y: 8.6))
        case .trophy:
            path.move(to: CGPoint(x: 5.2, y: 2.4))
            path.addLine(to: CGPoint(x: 14.8, y: 2.4))
            path.addQuadCurve(to: CGPoint(x: 10, y: 12.6), control: CGPoint(x: 15.2, y: 12.6))
            path.addQuadCurve(to: CGPoint(x: 5.2, y: 2.4), control: CGPoint(x: 4.8, y: 12.6))
            path.closeSubpath()
            path.move(to: CGPoint(x: 5, y: 4.8))
            path.addLine(to: CGPoint(x: 1.9, y: 4.8))
            path.addQuadCurve(to: CGPoint(x: 6.7, y: 10.4), control: CGPoint(x: 2, y: 10.9))
            path.move(to: CGPoint(x: 15, y: 4.8))
            path.addLine(to: CGPoint(x: 18.1, y: 4.8))
            path.addQuadCurve(to: CGPoint(x: 13.3, y: 10.4), control: CGPoint(x: 18, y: 10.9))
            path.move(to: CGPoint(x: 10, y: 12.6))
            path.addLine(to: CGPoint(x: 10, y: 17.6))
            path.move(to: CGPoint(x: 6.4, y: 17.6))
            path.addLine(to: CGPoint(x: 13.6, y: 17.6))
        case .settings:
            path.move(to: CGPoint(x: 10, y: 1.6))
            path.addLine(to: CGPoint(x: 12, y: 3.6))
            path.addLine(to: CGPoint(x: 15, y: 3.5))
            path.addLine(to: CGPoint(x: 15.8, y: 6.5))
            path.addLine(to: CGPoint(x: 18.4, y: 8.2))
            path.addLine(to: CGPoint(x: 17, y: 11))
            path.addLine(to: CGPoint(x: 17.2, y: 14))
            path.addLine(to: CGPoint(x: 14.2, y: 15))
            path.addLine(to: CGPoint(x: 12.6, y: 17.8))
            path.addLine(to: CGPoint(x: 10, y: 16.9))
            path.addLine(to: CGPoint(x: 7.4, y: 17.8))
            path.addLine(to: CGPoint(x: 5.8, y: 15))
            path.addLine(to: CGPoint(x: 2.8, y: 14))
            path.addLine(to: CGPoint(x: 3, y: 11))
            path.addLine(to: CGPoint(x: 1.6, y: 8.2))
            path.addLine(to: CGPoint(x: 4.2, y: 6.5))
            path.addLine(to: CGPoint(x: 5, y: 3.5))
            path.addLine(to: CGPoint(x: 8, y: 3.6))
            path.closeSubpath()
            path.addEllipse(in: CGRect(x: 6.7, y: 6.7, width: 6.6, height: 6.6))
        case .plates:
            path.addEllipse(in: CGRect(x: 2.2, y: 2.2, width: 15.6, height: 15.6))
            path.addEllipse(in: CGRect(x: 7.6, y: 7.6, width: 4.8, height: 4.8))
            path.move(to: CGPoint(x: 8, y: 5.1))
            path.addQuadCurve(to: CGPoint(x: 12, y: 5.1), control: CGPoint(x: 10, y: 4.3))
            path.move(to: CGPoint(x: 8, y: 14.9))
            path.addQuadCurve(to: CGPoint(x: 12, y: 14.9), control: CGPoint(x: 10, y: 15.7))
            path.move(to: CGPoint(x: 5, y: 10))
            path.addLine(to: CGPoint(x: 5.1, y: 10))
            path.move(to: CGPoint(x: 15, y: 10))
            path.addLine(to: CGPoint(x: 14.9, y: 10))
        case .stand:
            path.move(to: CGPoint(x: 4.9, y: 11))
            path.addLine(to: CGPoint(x: 6.5, y: 6.4))
            path.addLine(to: CGPoint(x: 13.5, y: 6.4))
            path.addLine(to: CGPoint(x: 15.1, y: 11))
            path.move(to: CGPoint(x: 8.2, y: 6.4))
            path.addLine(to: CGPoint(x: 8.6, y: 11.6))
            path.addLine(to: CGPoint(x: 7.6, y: 18))
            path.move(to: CGPoint(x: 11.8, y: 6.4))
            path.addLine(to: CGPoint(x: 11.4, y: 11.6))
            path.addLine(to: CGPoint(x: 12.4, y: 18))
        case .open:
            path.move(to: CGPoint(x: 2, y: 4.8))
            path.addLine(to: CGPoint(x: 6.3, y: 7))
            path.addLine(to: CGPoint(x: 13.7, y: 7))
            path.addLine(to: CGPoint(x: 18, y: 4.8))
            path.move(to: CGPoint(x: 10, y: 7))
            path.addLine(to: CGPoint(x: 10, y: 11))
            path.addLine(to: CGPoint(x: 5.7, y: 17.9))
            path.move(to: CGPoint(x: 10, y: 11))
            path.addLine(to: CGPoint(x: 14.3, y: 17.9))
        case .lift:
            path.move(to: CGPoint(x: 1.7, y: 2))
            path.addLine(to: CGPoint(x: 1.7, y: 6.4))
            path.move(to: CGPoint(x: 18.3, y: 2))
            path.addLine(to: CGPoint(x: 18.3, y: 6.4))
            path.move(to: CGPoint(x: 1.8, y: 4.2))
            path.addLine(to: CGPoint(x: 18.2, y: 4.2))
            path.move(to: CGPoint(x: 5, y: 4.2))
            path.addLine(to: CGPoint(x: 6.2, y: 9.8))
            path.addLine(to: CGPoint(x: 10, y: 11.3))
            path.addLine(to: CGPoint(x: 13.8, y: 9.8))
            path.addLine(to: CGPoint(x: 15, y: 4.2))
            path.move(to: CGPoint(x: 10, y: 11.3))
            path.addLine(to: CGPoint(x: 10, y: 13.6))
            path.addLine(to: CGPoint(x: 6, y: 15.3))
            path.addLine(to: CGPoint(x: 5.4, y: 18.1))
            path.move(to: CGPoint(x: 10, y: 13.6))
            path.addLine(to: CGPoint(x: 14, y: 15.3))
            path.addLine(to: CGPoint(x: 14.6, y: 18.1))
        case .kettle:
            path.move(to: CGPoint(x: 5.8, y: 7.4))
            path.addCurve(to: CGPoint(x: 14.2, y: 7.4), control1: CGPoint(x: 2, y: 1.1), control2: CGPoint(x: 17.9, y: 1.1))
            path.move(to: CGPoint(x: 5, y: 17))
            path.addCurve(to: CGPoint(x: 8.5, y: 7.1), control1: CGPoint(x: 2.9, y: 15.4), control2: CGPoint(x: 1.3, y: 8))
            path.addLine(to: CGPoint(x: 11.5, y: 7.1))
            path.addCurve(to: CGPoint(x: 15, y: 17), control1: CGPoint(x: 18.7, y: 8), control2: CGPoint(x: 17.1, y: 15.4))
            path.closeSubpath()
            path.move(to: CGPoint(x: 7.1, y: 12.8))
            path.addQuadCurve(to: CGPoint(x: 8.7, y: 10.9), control: CGPoint(x: 7, y: 11))
        case .climb:
            path.move(to: CGPoint(x: 3, y: 16.8))
            path.addLine(to: CGPoint(x: 6.5, y: 16.8))
            path.addLine(to: CGPoint(x: 7.8, y: 12))
            path.addLine(to: CGPoint(x: 9.3, y: 7.5))
            path.addLine(to: CGPoint(x: 5.8, y: 6.4))
            path.addLine(to: CGPoint(x: 4.6, y: 3.4))
            path.move(to: CGPoint(x: 9.3, y: 7.5))
            path.addLine(to: CGPoint(x: 14.3, y: 6))
            path.addLine(to: CGPoint(x: 16, y: 1.8))
            path.move(to: CGPoint(x: 7.8, y: 12))
            path.addLine(to: CGPoint(x: 13, y: 10.5))
            path.addLine(to: CGPoint(x: 15.2, y: 14.3))
            path.move(to: CGPoint(x: 13.5, y: 17))
            path.addLine(to: CGPoint(x: 17.5, y: 17))
        case .cool:
            path.move(to: CGPoint(x: 2.2, y: 8.8))
            path.addLine(to: CGPoint(x: 6.9, y: 7.3))
            path.addLine(to: CGPoint(x: 10, y: 7.6))
            path.addLine(to: CGPoint(x: 13.3, y: 6.4))
            path.addLine(to: CGPoint(x: 17.1, y: 3))
            path.move(to: CGPoint(x: 10, y: 7.6))
            path.addLine(to: CGPoint(x: 9.6, y: 12))
            path.addLine(to: CGPoint(x: 4.7, y: 17.8))
            path.move(to: CGPoint(x: 9.6, y: 12))
            path.addLine(to: CGPoint(x: 13.7, y: 13.9))
            path.addLine(to: CGPoint(x: 15.8, y: 17.8))
            path.move(to: CGPoint(x: 2.3, y: 12.4))
            path.addLine(to: CGPoint(x: 4.4, y: 12.4))
        case .core:
            path.move(to: CGPoint(x: 2, y: 16.5))
            path.addLine(to: CGPoint(x: 18, y: 16.5))
            path.move(to: CGPoint(x: 5.5, y: 10.4))
            path.addLine(to: CGPoint(x: 9.5, y: 13.8))
            path.addLine(to: CGPoint(x: 13.2, y: 7.9))
            path.addLine(to: CGPoint(x: 17.5, y: 13.8))
            path.move(to: CGPoint(x: 5.5, y: 10.4))
            path.addLine(to: CGPoint(x: 9.8, y: 8.4))
            path.move(to: CGPoint(x: 5.5, y: 10.4))
            path.addLine(to: CGPoint(x: 5, y: 6.1))
        case .cross:
            path.move(to: CGPoint(x: 2.2, y: 15.4))
            path.addLine(to: CGPoint(x: 7.4, y: 15.4))
            path.addLine(to: CGPoint(x: 11, y: 12))
            path.addLine(to: CGPoint(x: 7.6, y: 9.5))
            path.addLine(to: CGPoint(x: 10.4, y: 5.7))
            path.addLine(to: CGPoint(x: 14.9, y: 7.8))
            path.move(to: CGPoint(x: 7.6, y: 9.5))
            path.addLine(to: CGPoint(x: 5, y: 13.2))
            path.move(to: CGPoint(x: 14.4, y: 3))
            path.addLine(to: CGPoint(x: 16.7, y: 16.4))
            path.addLine(to: CGPoint(x: 11.8, y: 16.4))
            path.move(to: CGPoint(x: 3.5, y: 18))
            path.addLine(to: CGPoint(x: 16.7, y: 18))
        case .stretch:
            path.move(to: CGPoint(x: 4.4, y: 3.1))
            path.addQuadCurve(to: CGPoint(x: 11.8, y: 8), control: CGPoint(x: 10.6, y: 3.2))
            path.addLine(to: CGPoint(x: 10.1, y: 11.8))
            path.addLine(to: CGPoint(x: 3.5, y: 17.4))
            path.move(to: CGPoint(x: 10.1, y: 11.8))
            path.addLine(to: CGPoint(x: 15.9, y: 17.4))
            path.move(to: CGPoint(x: 11.8, y: 8))
            path.addLine(to: CGPoint(x: 16.5, y: 10))
        case .interval:
            path.move(to: CGPoint(x: 2.1, y: 5.5))
            path.addLine(to: CGPoint(x: 6.3, y: 5.5))
            path.move(to: CGPoint(x: 1.7, y: 9))
            path.addLine(to: CGPoint(x: 4.5, y: 9))
            path.move(to: CGPoint(x: 5.7, y: 13.1))
            path.addLine(to: CGPoint(x: 9.7, y: 6.6))
            path.addLine(to: CGPoint(x: 12.2, y: 6.7))
            path.addLine(to: CGPoint(x: 14.1, y: 9.1))
            path.addLine(to: CGPoint(x: 17.8, y: 8.1))
            path.move(to: CGPoint(x: 12, y: 6.8))
            path.addLine(to: CGPoint(x: 8.4, y: 12.1))
            path.addLine(to: CGPoint(x: 13.1, y: 12.3))
            path.addLine(to: CGPoint(x: 10.5, y: 17.6))
            path.move(to: CGPoint(x: 8.4, y: 12.1))
            path.addLine(to: CGPoint(x: 6.4, y: 16.5))
            path.addLine(to: CGPoint(x: 2.1, y: 16.5))
        case .hike:
            path.move(to: CGPoint(x: 4, y: 8.2))
            path.addLine(to: CGPoint(x: 5.8, y: 5.1))
            path.move(to: CGPoint(x: 12, y: 8.6))
            path.addLine(to: CGPoint(x: 9.9, y: 6))
            path.addLine(to: CGPoint(x: 7.2, y: 11.3))
            path.addLine(to: CGPoint(x: 4.3, y: 17.8))
            path.move(to: CGPoint(x: 7.2, y: 11.3))
            path.addLine(to: CGPoint(x: 11.4, y: 13.2))
            path.addLine(to: CGPoint(x: 11, y: 17.8))
            path.move(to: CGPoint(x: 12, y: 8.6))
            path.addLine(to: CGPoint(x: 16.7, y: 7.2))
            path.move(to: CGPoint(x: 16.7, y: 5.1))
            path.addLine(to: CGPoint(x: 14.9, y: 17.8))
        case .indoorBike:
            path.move(to: CGPoint(x: 2, y: 17.9))
            path.addLine(to: CGPoint(x: 17.9, y: 17.9))
            path.move(to: CGPoint(x: 14.3, y: 16.8))
            path.addLine(to: CGPoint(x: 17.5, y: 6.9))
            path.addLine(to: CGPoint(x: 15.9, y: 6.9))
            path.move(to: CGPoint(x: 3.1, y: 10))
            path.addLine(to: CGPoint(x: 8, y: 10))
            path.addLine(to: CGPoint(x: 10.1, y: 16.9))
            path.move(to: CGPoint(x: 6.6, y: 9.8))
            path.addLine(to: CGPoint(x: 10.8, y: 5.7))
            path.addLine(to: CGPoint(x: 12, y: 8.6))
            path.addLine(to: CGPoint(x: 16.6, y: 9.8))
            path.move(to: CGPoint(x: 5.4, y: 10))
            path.addLine(to: CGPoint(x: 4.6, y: 14))
        case .pilates:
            path.move(to: CGPoint(x: 2, y: 17))
            path.addLine(to: CGPoint(x: 18, y: 17))
            path.move(to: CGPoint(x: 5.9, y: 12))
            path.addLine(to: CGPoint(x: 10, y: 14.2))
            path.addLine(to: CGPoint(x: 14.5, y: 7.1))
            path.addLine(to: CGPoint(x: 18, y: 4.7))
            path.move(to: CGPoint(x: 5.9, y: 12))
            path.addLine(to: CGPoint(x: 8.5, y: 8.2))
            path.addLine(to: CGPoint(x: 11.8, y: 8.2))
            path.move(to: CGPoint(x: 10, y: 14.2))
            path.addLine(to: CGPoint(x: 16.6, y: 11.3))
        case .swim:
            path.move(to: CGPoint(x: 1.6, y: 13.1))
            path.addQuadCurve(to: CGPoint(x: 7.2, y: 13.1), control: CGPoint(x: 4.4, y: 10.9))
            path.addQuadCurve(to: CGPoint(x: 12.8, y: 13.1), control: CGPoint(x: 10, y: 15.3))
            path.addQuadCurve(to: CGPoint(x: 18.4, y: 13.1), control: CGPoint(x: 15.6, y: 10.9))
            path.move(to: CGPoint(x: 4.4, y: 17))
            path.addQuadCurve(to: CGPoint(x: 10, y: 17), control: CGPoint(x: 7.2, y: 15.3))
            path.addQuadCurve(to: CGPoint(x: 15.8, y: 17), control: CGPoint(x: 12.8, y: 18.7))
            path.move(to: CGPoint(x: 3.5, y: 9.8))
            path.addLine(to: CGPoint(x: 10.6, y: 8.1))
            path.addLine(to: CGPoint(x: 6.6, y: 4.4))
            path.addLine(to: CGPoint(x: 12, y: 2.6))
        case .racket:
            path.move(to: CGPoint(x: 2, y: 17.8))
            path.addLine(to: CGPoint(x: 8.7, y: 11.1))
            path.move(to: CGPoint(x: 6.1, y: 8.5))
            path.addLine(to: CGPoint(x: 5.8, y: 14.1))
            path.addLine(to: CGPoint(x: 11.5, y: 13.9))
            path.move(to: CGPoint(x: 7, y: 5))
            path.addCurve(to: CGPoint(x: 15, y: 12.4), control1: CGPoint(x: 13.9, y: -2.9), control2: CGPoint(x: 22.9, y: 6.3))
            path.addCurve(to: CGPoint(x: 7, y: 5), control1: CGPoint(x: 9.4, y: 16.5), control2: CGPoint(x: 3.1, y: 10.5))
            path.closeSubpath()
        case .row:
            path.move(to: CGPoint(x: 1.9, y: 13.3))
            path.addLine(to: CGPoint(x: 18.1, y: 13.3))
            path.addLine(to: CGPoint(x: 15.9, y: 16.6))
            path.addLine(to: CGPoint(x: 6, y: 16.6))
            path.move(to: CGPoint(x: 7.9, y: 13))
            path.addLine(to: CGPoint(x: 5.6, y: 7))
            path.addLine(to: CGPoint(x: 10, y: 8.9))
            path.addLine(to: CGPoint(x: 14, y: 7.6))
            path.move(to: CGPoint(x: 10, y: 8.9))
            path.addLine(to: CGPoint(x: 12.2, y: 17.9))
            path.move(to: CGPoint(x: 8.2, y: 3.8))
            path.addLine(to: CGPoint(x: 10, y: 8.9))
            path.move(to: CGPoint(x: 9, y: 13))
            path.addLine(to: CGPoint(x: 13, y: 10.5))
            path.addLine(to: CGPoint(x: 17.1, y: 13))
        case .nordic:
            path.move(to: CGPoint(x: 2, y: 17.4))
            path.addLine(to: CGPoint(x: 17.4, y: 15.2))
            path.move(to: CGPoint(x: 2.5, y: 12))
            path.addLine(to: CGPoint(x: 5, y: 9))
            path.addLine(to: CGPoint(x: 9, y: 6))
            path.addLine(to: CGPoint(x: 13.8, y: 9.2))
            path.addLine(to: CGPoint(x: 17.3, y: 7.5))
            path.move(to: CGPoint(x: 17.3, y: 7.5))
            path.addLine(to: CGPoint(x: 15, y: 16.6))
            path.move(to: CGPoint(x: 9, y: 6))
            path.addLine(to: CGPoint(x: 7.5, y: 10.8))
            path.addLine(to: CGPoint(x: 3.4, y: 14.6))
            path.move(to: CGPoint(x: 7.5, y: 10.8))
            path.addLine(to: CGPoint(x: 12.7, y: 12.1))
            path.addLine(to: CGPoint(x: 14.1, y: 15.6))
        case .ski:
            path.move(to: CGPoint(x: 1.5, y: 11))
            path.addLine(to: CGPoint(x: 14.8, y: 17.6))
            path.addQuadCurve(to: CGPoint(x: 18.2, y: 16.8), control: CGPoint(x: 16.6, y: 18.4))
            path.move(to: CGPoint(x: 15.2, y: 9.6))
            path.addLine(to: CGPoint(x: 10, y: 5))
            path.addLine(to: CGPoint(x: 5.9, y: 8.5))
            path.addLine(to: CGPoint(x: 11.6, y: 10.4))
            path.addLine(to: CGPoint(x: 8.1, y: 14.2))
            path.move(to: CGPoint(x: 3.5, y: 4.6))
            path.addLine(to: CGPoint(x: 15.2, y: 9.6))
        case .board:
            path.move(to: CGPoint(x: 1.8, y: 13.8))
            path.addQuadCurve(to: CGPoint(x: 4.7, y: 16), control: CGPoint(x: 2.7, y: 15.8))
            path.addLine(to: CGPoint(x: 15, y: 17.8))
            path.addQuadCurve(to: CGPoint(x: 18.3, y: 16.4), control: CGPoint(x: 17, y: 18.2))
            path.move(to: CGPoint(x: 2.3, y: 6.3))
            path.addLine(to: CGPoint(x: 9.5, y: 6.8))
            path.addLine(to: CGPoint(x: 16.5, y: 9.7))
            path.move(to: CGPoint(x: 9.5, y: 6.8))
            path.addLine(to: CGPoint(x: 8, y: 11))
            path.addLine(to: CGPoint(x: 5.8, y: 15.9))
            path.move(to: CGPoint(x: 8, y: 11))
            path.addLine(to: CGPoint(x: 13.6, y: 12.1))
            path.addLine(to: CGPoint(x: 12.1, y: 17))
        case .soccer:
            path.addEllipse(in: CGRect(x: 2, y: 2, width: 16, height: 16))
            path.move(to: CGPoint(x: 10, y: 2))
            path.addLine(to: CGPoint(x: 10, y: 6))
            path.addLine(to: CGPoint(x: 14, y: 9))
            path.addLine(to: CGPoint(x: 12.5, y: 13.3))
            path.addLine(to: CGPoint(x: 7.5, y: 13.3))
            path.addLine(to: CGPoint(x: 6, y: 9))
            path.addLine(to: CGPoint(x: 10, y: 6))
            path.move(to: CGPoint(x: 2.4, y: 8))
            path.addLine(to: CGPoint(x: 6, y: 9))
            path.move(to: CGPoint(x: 14, y: 9))
            path.addLine(to: CGPoint(x: 17.6, y: 8))
            path.move(to: CGPoint(x: 7.5, y: 13.3))
            path.addLine(to: CGPoint(x: 5.6, y: 16.5))
            path.move(to: CGPoint(x: 12.5, y: 13.3))
            path.addLine(to: CGPoint(x: 14.4, y: 16.5))
        case .stairs:
            path.move(to: CGPoint(x: 2, y: 17.8))
            path.addLine(to: CGPoint(x: 8, y: 17.8))
            path.addLine(to: CGPoint(x: 8, y: 14.9))
            path.addLine(to: CGPoint(x: 13.6, y: 14.9))
            path.addLine(to: CGPoint(x: 13.6, y: 11.9))
            path.addLine(to: CGPoint(x: 18, y: 11.9))
            path.move(to: CGPoint(x: 7.6, y: 12.3))
            path.addLine(to: CGPoint(x: 9.5, y: 9.6))
            path.addLine(to: CGPoint(x: 13.3, y: 9.2))
            path.move(to: CGPoint(x: 9.5, y: 9.6))
            path.addLine(to: CGPoint(x: 11, y: 5.6))
            path.addLine(to: CGPoint(x: 14, y: 7.1))
            path.addLine(to: CGPoint(x: 17.2, y: 5))
            path.move(to: CGPoint(x: 11, y: 5.6))
            path.addLine(to: CGPoint(x: 7.9, y: 5.3))
            path.addLine(to: CGPoint(x: 4.5, y: 8.6))
        case .tennis:
            path.move(to: CGPoint(x: 3, y: 6))
            path.addQuadCurve(to: CGPoint(x: 14, y: 16.7), control: CGPoint(x: 14, y: 5.2))
            path.move(to: CGPoint(x: 6, y: 3.1))
            path.addQuadCurve(to: CGPoint(x: 16.9, y: 14), control: CGPoint(x: 5.4, y: 14.4))
            path.addEllipse(in: CGRect(x: 2, y: 2, width: 16, height: 16))
        case .yoga:
            path.move(to: CGPoint(x: 3.6, y: 11.7))
            path.addLine(to: CGPoint(x: 6.9, y: 7.7))
            path.addLine(to: CGPoint(x: 10, y: 6.8))
            path.addLine(to: CGPoint(x: 13.1, y: 7.7))
            path.addLine(to: CGPoint(x: 16.4, y: 11.7))
            path.move(to: CGPoint(x: 10, y: 6.8))
            path.addLine(to: CGPoint(x: 10, y: 13))
            path.move(to: CGPoint(x: 8.4, y: 17.2))
            path.addLine(to: CGPoint(x: 16.4, y: 14.1))
            path.addCurve(to: CGPoint(x: 12.3, y: 17.1), control1: CGPoint(x: 20, y: 13.2), control2: CGPoint(x: 18, y: 18.3))
            path.addLine(to: CGPoint(x: 3.6, y: 14.1))
            path.addCurve(to: CGPoint(x: 6, y: 17), control1: CGPoint(x: 0.2, y: 13.2), control2: CGPoint(x: 2.2, y: 18.3))
        case .photo:
            path.addRoundedRect(in: CGRect(x: 2.1, y: 3.2, width: 15.8, height: 13.6),
                                cornerSize: CGSize(width: 3.2, height: 3.2), style: .circular)
            path.move(to: CGPoint(x: 3, y: 15.6))
            path.addLine(to: CGPoint(x: 7.1, y: 10.1))
            path.addLine(to: CGPoint(x: 9.6, y: 12.4))
            path.addLine(to: CGPoint(x: 13.5, y: 7.7))
            path.addLine(to: CGPoint(x: 17.9, y: 13.2))
        case .radio:
            path.move(to: CGPoint(x: 10, y: 8))
            path.addLine(to: CGPoint(x: 10, y: 18))
            path.move(to: CGPoint(x: 6.1, y: 4.7))
            path.addQuadCurve(to: CGPoint(x: 6.1, y: 11.1), control: CGPoint(x: 3.5, y: 7.9))
            path.move(to: CGPoint(x: 13.9, y: 4.7))
            path.addQuadCurve(to: CGPoint(x: 13.9, y: 11.1), control: CGPoint(x: 16.5, y: 7.9))
            path.move(to: CGPoint(x: 4, y: 2))
            path.addQuadCurve(to: CGPoint(x: 4, y: 13.9), control: CGPoint(x: -1.1, y: 7.9))
            path.move(to: CGPoint(x: 16, y: 2))
            path.addQuadCurve(to: CGPoint(x: 16, y: 13.9), control: CGPoint(x: 21.1, y: 7.9))
        case .watchSync:
            path.addRoundedRect(in: CGRect(x: 5.9, y: 5, width: 8.2, height: 10),
                                cornerSize: CGSize(width: 2.4, height: 2.4), style: .circular)
            path.move(to: CGPoint(x: 7.4, y: 5))
            path.addLine(to: CGPoint(x: 8, y: 2))
            path.addLine(to: CGPoint(x: 12, y: 2))
            path.addLine(to: CGPoint(x: 12.6, y: 5))
            path.move(to: CGPoint(x: 7.4, y: 15))
            path.addLine(to: CGPoint(x: 8, y: 18))
            path.addLine(to: CGPoint(x: 12, y: 18))
            path.addLine(to: CGPoint(x: 12.6, y: 15))
            path.move(to: CGPoint(x: 2.9, y: 6))
            path.addQuadCurve(to: CGPoint(x: 2.9, y: 14), control: CGPoint(x: 0.7, y: 10))
            path.move(to: CGPoint(x: 17.1, y: 6))
            path.addQuadCurve(to: CGPoint(x: 17.1, y: 14), control: CGPoint(x: 19.3, y: 10))
        case .ring:
            path.move(to: CGPoint(x: 4.6, y: 4.2))
            path.addCurve(to: CGPoint(x: 16, y: 15.3), control1: CGPoint(x: -3, y: 10.9), control2: CGPoint(x: 8.4, y: 23.7))
            path.addCurve(to: CGPoint(x: 4.6, y: 4.2), control1: CGPoint(x: 22.7, y: 7.4), control2: CGPoint(x: 11.5, y: -2.7))
            path.closeSubpath()
            path.move(to: CGPoint(x: 6.1, y: 5.6))
            path.addCurve(to: CGPoint(x: 14.7, y: 13), control1: CGPoint(x: 2.5, y: 10), control2: CGPoint(x: 10.5, y: 17.5))
            path.addCurve(to: CGPoint(x: 6.1, y: 5.6), control1: CGPoint(x: 18.8, y: 8.4), control2: CGPoint(x: 10.1, y: 1))
            path.closeSubpath()
        case .band:
            path.addRoundedRect(in: CGRect(x: 5.7, y: 4, width: 8.6, height: 12),
                                cornerSize: CGSize(width: 3.9, height: 3.9), style: .circular)
            path.move(to: CGPoint(x: 7.3, y: 4.3))
            path.addLine(to: CGPoint(x: 7.6, y: 1.9))
            path.addLine(to: CGPoint(x: 12.4, y: 1.9))
            path.addLine(to: CGPoint(x: 12.7, y: 4.3))
            path.move(to: CGPoint(x: 7.3, y: 15.7))
            path.addLine(to: CGPoint(x: 7.6, y: 18.1))
            path.addLine(to: CGPoint(x: 12.4, y: 18.1))
            path.addLine(to: CGPoint(x: 12.7, y: 15.7))
            path.move(to: CGPoint(x: 9, y: 11.6))
            path.addLine(to: CGPoint(x: 11, y: 8.4))
        case .trail:
            path.move(to: CGPoint(x: 1.9, y: 17.8))
            path.addLine(to: CGPoint(x: 6.8, y: 14.5))
            path.addLine(to: CGPoint(x: 9.8, y: 15.6))
            path.addLine(to: CGPoint(x: 17.6, y: 12.1))
            path.move(to: CGPoint(x: 2.7, y: 10.4))
            path.addLine(to: CGPoint(x: 5, y: 11.6))
            path.addLine(to: CGPoint(x: 9.2, y: 9.2))
            path.addLine(to: CGPoint(x: 13.4, y: 10.1))
            path.move(to: CGPoint(x: 9.2, y: 9.2))
            path.addLine(to: CGPoint(x: 10.7, y: 5.7))
            path.addLine(to: CGPoint(x: 6.9, y: 5.1))
            path.addLine(to: CGPoint(x: 4.9, y: 6.4))
            path.move(to: CGPoint(x: 10.7, y: 5.7))
            path.addLine(to: CGPoint(x: 13.3, y: 7.7))
            path.addLine(to: CGPoint(x: 17.6, y: 6.6))
        case .treadmill:
            path.move(to: CGPoint(x: 1.7, y: 17.7))
            path.addLine(to: CGPoint(x: 15.2, y: 17.7))
            path.addLine(to: CGPoint(x: 18.3, y: 5.1))
            path.addLine(to: CGPoint(x: 15.7, y: 5.1))
            path.move(to: CGPoint(x: 3.3, y: 6.4))
            path.addLine(to: CGPoint(x: 6.7, y: 5))
            path.addLine(to: CGPoint(x: 9.2, y: 6.8))
            path.addLine(to: CGPoint(x: 12, y: 8.2))
            path.addLine(to: CGPoint(x: 16.8, y: 8.2))
            path.move(to: CGPoint(x: 9.2, y: 6.8))
            path.addLine(to: CGPoint(x: 7.1, y: 10.2))
            path.addLine(to: CGPoint(x: 11.1, y: 11.2))
            path.addLine(to: CGPoint(x: 10.3, y: 14.5))
            path.move(to: CGPoint(x: 7.1, y: 10.2))
            path.addLine(to: CGPoint(x: 4.7, y: 13.5))
            path.addLine(to: CGPoint(x: 2.1, y: 13.5))
        case .mtb:
            path.addEllipse(in: CGRect(x: 1.8, y: 11.5, width: 6.4, height: 6.4))
            path.addEllipse(in: CGRect(x: 11.8, y: 9.4, width: 6.4, height: 6.4))
            path.move(to: CGPoint(x: 5, y: 14.7))
            path.addLine(to: CGPoint(x: 6.8, y: 9))
            path.addLine(to: CGPoint(x: 11.7, y: 8.2))
            path.addLine(to: CGPoint(x: 15, y: 12.6))
            path.move(to: CGPoint(x: 11.7, y: 8.2))
            path.addLine(to: CGPoint(x: 10.8, y: 5.4))
            path.addLine(to: CGPoint(x: 13.6, y: 4.7))
            path.move(to: CGPoint(x: 2.2, y: 7.6))
            path.addLine(to: CGPoint(x: 6.6, y: 2.4))
            path.addLine(to: CGPoint(x: 9, y: 5.1))
            path.move(to: CGPoint(x: 6.8, y: 9))
            path.addLine(to: CGPoint(x: 9.6, y: 12.4))
        case .gravel:
            path.addEllipse(in: CGRect(x: 1.9, y: 10.1, width: 6, height: 6))
            path.addEllipse(in: CGRect(x: 12.1, y: 10.1, width: 6, height: 6))
            path.move(to: CGPoint(x: 5, y: 13.1))
            path.addLine(to: CGPoint(x: 7.1, y: 7.5))
            path.addLine(to: CGPoint(x: 12, y: 7.5))
            path.addLine(to: CGPoint(x: 15.1, y: 13.1))
            path.move(to: CGPoint(x: 12, y: 7.5))
            path.addLine(to: CGPoint(x: 11.1, y: 4.2))
            path.addLine(to: CGPoint(x: 15, y: 4.2))
            path.addQuadCurve(to: CGPoint(x: 16.3, y: 6.6), control: CGPoint(x: 17.5, y: 4.2))
            path.move(to: CGPoint(x: 5.2, y: 4.8))
            path.addLine(to: CGPoint(x: 8, y: 4.8))
            path.move(to: CGPoint(x: 7.1, y: 7.5))
            path.addLine(to: CGPoint(x: 9.7, y: 12.3))
            path.move(to: CGPoint(x: 8.2, y: 18.1))
            path.addLine(to: CGPoint(x: 10.7, y: 18.1))
            path.move(to: CGPoint(x: 13, y: 18.1))
            path.addLine(to: CGPoint(x: 13.4, y: 18.1))
        case .mixed:
            path.move(to: CGPoint(x: 17.5, y: 9.2))
            path.addCurve(to: CGPoint(x: 12.7658472, y: 17.1021092), control1: CGPoint(x: 17.8799295, y: 12.5992433),
                          control2: CGPoint(x: 15.9422927, y: 15.8334898))
            path.addCurve(to: CGPoint(x: 3.8905552, y: 14.6353856), control1: CGPoint(x: 9.5894017, y: 18.3707287),
                          control2: CGPoint(x: 5.9568421, y: 17.3611257))
            path.addCurve(to: CGPoint(x: 3.9128643, y: 5.4237062), control1: CGPoint(x: 1.8242683, y: 11.9096454),
                          control2: CGPoint(x: 1.8333992, y: 8.1394062))
            path.addCurve(to: CGPoint(x: 12.8, y: 3), control1: CGPoint(x: 5.9923294, y: 2.7080063), control2: CGPoint(x: 9.6297365, y: 1.71601))
            path.move(to: CGPoint(x: 5.2, y: 11.6))
            path.addLine(to: CGPoint(x: 7, y: 11.6))
            path.addLine(to: CGPoint(x: 9, y: 7.5))
            path.addLine(to: CGPoint(x: 11.6, y: 12.6))
            path.addLine(to: CGPoint(x: 16.9, y: 3.5))
        case .oats:
            path.move(to: CGPoint(x: 1.9, y: 9.5))
            path.addLine(to: CGPoint(x: 18.1, y: 9.5))
            path.addCurve(to: CGPoint(x: 10, y: 17.1), control1: CGPoint(x: 17.6, y: 14.3), control2: CGPoint(x: 14.3, y: 17.1))
            path.addCurve(to: CGPoint(x: 1.9, y: 9.5), control1: CGPoint(x: 5.7, y: 17.1), control2: CGPoint(x: 2.4, y: 14.3))
            path.closeSubpath()
            path.move(to: CGPoint(x: 12.3, y: 9.2))
            path.addLine(to: CGPoint(x: 17.6, y: 2.1))
            path.move(to: CGPoint(x: 3.3, y: 9))
            path.addQuadCurve(to: CGPoint(x: 7.3, y: 5.9), control: CGPoint(x: 3.1, y: 4.2))
            path.addQuadCurve(to: CGPoint(x: 12.1, y: 5.6), control: CGPoint(x: 9.3, y: 2.4))
            path.move(to: CGPoint(x: 6.5, y: 13))
            path.addQuadCurve(to: CGPoint(x: 9.7, y: 14.3), control: CGPoint(x: 7.8, y: 14.3))
        case .supper:
            path.move(to: CGPoint(x: 2, y: 12.4))
            path.addCurve(to: CGPoint(x: 18, y: 12.4), control1: CGPoint(x: 2, y: 8.3), control2: CGPoint(x: 18, y: 8.3))
            path.addCurve(to: CGPoint(x: 2, y: 12.4), control1: CGPoint(x: 18, y: 16.3), control2: CGPoint(x: 2, y: 16.3))
            path.closeSubpath()
            path.move(to: CGPoint(x: 2.5, y: 13.6))
            path.addLine(to: CGPoint(x: 5, y: 16.5))
            path.addQuadCurve(to: CGPoint(x: 15, y: 16.5), control: CGPoint(x: 10, y: 19))
            path.addLine(to: CGPoint(x: 17.5, y: 13.6))
            path.move(to: CGPoint(x: 7.5, y: 6.6))
            path.addCurve(to: CGPoint(x: 7.2, y: 2.6), control1: CGPoint(x: 8.7, y: 5), control2: CGPoint(x: 5.8, y: 4.5))
            path.move(to: CGPoint(x: 12.5, y: 6.6))
            path.addCurve(to: CGPoint(x: 12.2, y: 2.6), control1: CGPoint(x: 13.7, y: 5), control2: CGPoint(x: 10.8, y: 4.5))
        }
        let transform = CGAffineTransform(a: rect.width / 20, b: 0, c: 0, d: rect.height / 20,
                                          tx: rect.minX, ty: rect.minY)
        return path.applying(transform)
    }

    func filledPath(in rect: CGRect) -> Path {
        var path = Path()
        switch self {
        case .more:
            path.addEllipse(in: CGRect(x: 3.2, y: 9.2, width: 1.6, height: 1.6))
            path.addEllipse(in: CGRect(x: 9.2, y: 9.2, width: 1.6, height: 1.6))
            path.addEllipse(in: CGRect(x: 15.2, y: 9.2, width: 1.6, height: 1.6))
        case .dot:
            path.addEllipse(in: CGRect(x: 7.6, y: 7.6, width: 4.8, height: 4.8))
        case .gauge:
            path.addEllipse(in: CGRect(x: 8.9, y: 11.4, width: 2.2, height: 2.2))
        case .run:
            path.addEllipse(in: CGRect(x: 11.99, y: 2.29, width: 3.02, height: 3.02))
        case .walk:
            path.addEllipse(in: CGRect(x: 9.64, y: 1.34, width: 2.92, height: 2.92))
        case .bike:
            path.addEllipse(in: CGRect(x: 12.25, y: 1.55, width: 2.9, height: 2.9))
        case .fish:
            path.addEllipse(in: CGRect(x: 13.04, y: 8.44, width: 1.72, height: 1.72))
        case .info:
            path.addEllipse(in: CGRect(x: 8.96, y: 5.06, width: 2.08, height: 2.08))
        case .thermo:
            path.addEllipse(in: CGRect(x: 9.3, y: 13.3, width: 1.4, height: 1.4))
        case .selected:
            path.move(to: CGPoint(x: 10, y: 2.1))
            path.addCurve(to: CGPoint(x: 17.8949996, y: 10.0024984), control1: CGPoint(x: 14.3620724, y: 2.1027608),
                          control2: CGPoint(x: 17.89638, y: 5.6404254))
            path.addCurve(to: CGPoint(x: 9.995, y: 17.8999984), control1: CGPoint(x: 17.8936192, y: 14.3645714),
                          control2: CGPoint(x: 14.3570732, y: 17.8999984))
            path.addCurve(to: CGPoint(x: 2.0950004, y: 10.0024984), control1: CGPoint(x: 5.6329268, y: 17.8999984),
                          control2: CGPoint(x: 2.0963808, y: 14.3645714))
            path.addCurve(to: CGPoint(x: 9.99, y: 2.1), control1: CGPoint(x: 2.09362, y: 5.6404254), control2: CGPoint(x: 5.6279276, y: 2.1027608))
            path.closeSubpath()
            path.move(to: CGPoint(x: 4.8, y: 10.1))
            path.addLine(to: CGPoint(x: 8.9, y: 14.1))
            path.addLine(to: CGPoint(x: 15.4, y: 7.3))
            path.addLine(to: CGPoint(x: 14, y: 5.9))
            path.addLine(to: CGPoint(x: 8.9, y: 11.3))
            path.addLine(to: CGPoint(x: 6.2, y: 8.8))
            path.closeSubpath()
        case .record:
            path.addEllipse(in: CGRect(x: 6.75, y: 6.75, width: 6.5, height: 6.5))
        case .half:
            path.move(to: CGPoint(x: 10, y: 2.1))
            path.addCurve(to: CGPoint(x: 2.1000001, y: 10), control1: CGPoint(x: 5.6369505, y: 2.1000001), control2: CGPoint(x: 2.1000001, y: 5.6369505))
            path.addCurve(to: CGPoint(x: 10, y: 17.9), control1: CGPoint(x: 2.1000001, y: 14.3630495), control2: CGPoint(x: 5.6369505, y: 17.8999999))
            path.closeSubpath()
        case .options:
            path.addEllipse(in: CGRect(x: 5.03, y: 8.93, width: 2.14, height: 2.14))
            path.addEllipse(in: CGRect(x: 8.93, y: 8.93, width: 2.14, height: 2.14))
            path.addEllipse(in: CGRect(x: 12.83, y: 8.93, width: 2.14, height: 2.14))
        case .play:
            path.move(to: CGPoint(x: 5.3, y: 2.9))
            path.addLine(to: CGPoint(x: 17.2, y: 10))
            path.addLine(to: CGPoint(x: 5.3, y: 17.1))
            path.closeSubpath()
        case .pause:
            path.addRoundedRect(in: CGRect(x: 6, y: 3.7, width: 1.2, height: 12.6),
                                cornerSize: CGSize(width: 0.6, height: 0.6), style: .circular)
            path.addRoundedRect(in: CGRect(x: 12.8, y: 3.7, width: 1.2, height: 12.6),
                                cornerSize: CGSize(width: 0.6, height: 0.6), style: .circular)
        case .stop:
            path.addRoundedRect(in: CGRect(x: 7.7, y: 7.7, width: 4.6, height: 4.6),
                                cornerSize: CGSize(width: 0.6, height: 0.6), style: .circular)
        case .skip:
            path.move(to: CGPoint(x: 3, y: 4))
            path.addLine(to: CGPoint(x: 12.7, y: 10))
            path.addLine(to: CGPoint(x: 3, y: 16))
            path.closeSubpath()
        case .list:
            path.addEllipse(in: CGRect(x: 1.9, y: 3.9, width: 2.2, height: 2.2))
            path.addEllipse(in: CGRect(x: 1.9, y: 8.9, width: 2.2, height: 2.2))
            path.addEllipse(in: CGRect(x: 1.9, y: 13.9, width: 2.2, height: 2.2))
        case .timer:
            path.addEllipse(in: CGRect(x: 9, y: 10, width: 2, height: 2))
        case .deadline:
            path.addEllipse(in: CGRect(x: 15.5, y: 16.3, width: 2, height: 2))
        case .alertBell:
            path.addEllipse(in: CGRect(x: 12.7, y: 1.8, width: 5.6, height: 5.6))
        case .notice:
            path.addEllipse(in: CGRect(x: 8.65, y: 14.55, width: 2.7, height: 2.7))
        case .error:
            path.addEllipse(in: CGRect(x: 8.9, y: 12.9, width: 2.2, height: 2.2))
        case .warning:
            path.addEllipse(in: CGRect(x: 9, y: 13, width: 2, height: 2))
        case .syncAlert:
            path.addEllipse(in: CGRect(x: 9, y: 12.4, width: 2, height: 2))
        case .help:
            path.addEllipse(in: CGRect(x: 9, y: 13.5, width: 2, height: 2))
        case .folder:
            path.addEllipse(in: CGRect(x: 9.15, y: 13.65, width: 1.7, height: 1.7))
        case .draft:
            path.addEllipse(in: CGRect(x: 9.7, y: 13.6, width: 2, height: 2))
            path.addEllipse(in: CGRect(x: 13.2, y: 13.6, width: 2, height: 2))
            path.addEllipse(in: CGRect(x: 16.7, y: 13.6, width: 2, height: 2))
        case .offline:
            path.addEllipse(in: CGRect(x: 8.5, y: 13.9, width: 3, height: 3))
        case .wifi:
            path.addEllipse(in: CGRect(x: 7.95, y: 13.45, width: 3.3, height: 3.3))
            path.addEllipse(in: CGRect(x: 15.9, y: 14.5, width: 2.2, height: 2.2))
        case .waves:
            path.addEllipse(in: CGRect(x: 1.3, y: 8.8, width: 2.4, height: 2.4))
        case .server:
            path.addEllipse(in: CGRect(x: 13.7, y: 4.8, width: 1.8, height: 1.8))
            path.addEllipse(in: CGRect(x: 13.7, y: 13.4, width: 1.8, height: 1.8))
        case .pass:
            path.addEllipse(in: CGRect(x: 13, y: 4.9, width: 2, height: 2))
        case .accountAlert:
            path.addEllipse(in: CGRect(x: 15.4, y: 16.3, width: 2, height: 2))
        case .stand:
            path.addEllipse(in: CGRect(x: 8.4, y: 1.3, width: 3.2, height: 3.2))
        case .open:
            path.addEllipse(in: CGRect(x: 8.4, y: 1.6, width: 3.2, height: 3.2))
        case .lift:
            path.addEllipse(in: CGRect(x: 8.65, y: 6.25, width: 2.7, height: 2.7))
        case .climb:
            path.addEllipse(in: CGRect(x: 7.75, y: 1.95, width: 3.1, height: 3.1))
        case .cool:
            path.addEllipse(in: CGRect(x: 8.6, y: 1.9, width: 3.2, height: 3.2))
        case .core:
            path.addEllipse(in: CGRect(x: 1.2, y: 7, width: 2.8, height: 2.8))
        case .cross:
            path.addEllipse(in: CGRect(x: 9.5, y: 1.1, width: 2.8, height: 2.8))
        case .stretch:
            path.addEllipse(in: CGRect(x: 12.45, y: 3.25, width: 3.1, height: 3.1))
        case .interval:
            path.addEllipse(in: CGRect(x: 12.95, y: 1.65, width: 2.9, height: 2.9))
        case .hike:
            path.addEllipse(in: CGRect(x: 9.55, y: 1.15, width: 3.1, height: 3.1))
        case .indoorBike:
            path.addEllipse(in: CGRect(x: 10.7, y: 1.1, width: 3, height: 3))
        case .pilates:
            path.addEllipse(in: CGRect(x: 1.95, y: 7.85, width: 3.1, height: 3.1))
        case .swim:
            path.addEllipse(in: CGRect(x: 12.7, y: 5.9, width: 4, height: 4))
        case .racket:
            path.addEllipse(in: CGRect(x: 15.25, y: 15.15, width: 2.9, height: 2.9))
        case .row:
            path.addEllipse(in: CGRect(x: 3.4, y: 2, width: 3, height: 3))
        case .nordic:
            path.addEllipse(in: CGRect(x: 9.15, y: 1.45, width: 2.7, height: 2.7))
        case .ski:
            path.addEllipse(in: CGRect(x: 12.45, y: 2.05, width: 3.1, height: 3.1))
        case .board:
            path.addEllipse(in: CGRect(x: 9.9, y: 1.8, width: 3.2, height: 3.2))
        case .stairs:
            path.addEllipse(in: CGRect(x: 10.3, y: 1, width: 2.6, height: 2.6))
        case .yoga:
            path.addEllipse(in: CGRect(x: 8.45, y: 1.45, width: 3.1, height: 3.1))
        case .photo:
            path.addEllipse(in: CGRect(x: 5, y: 5.9, width: 2.8, height: 2.8))
        case .radio:
            path.addEllipse(in: CGRect(x: 8.4, y: 6.3, width: 3.2, height: 3.2))
        case .watchSync:
            path.addEllipse(in: CGRect(x: 8.75, y: 8.75, width: 2.5, height: 2.5))
        case .trail:
            path.addEllipse(in: CGRect(x: 11.3, y: 1.1, width: 2.8, height: 2.8))
        case .treadmill:
            path.addEllipse(in: CGRect(x: 9.7, y: 1.7, width: 2.8, height: 2.8))
        default: break
        }
        let transform = CGAffineTransform(a: rect.width / 20, b: 0, c: 0, d: rect.height / 20,
                                          tx: rect.minX, ty: rect.minY)
        return path.applying(transform)
    }
}

struct DirectionIconShape: Shape {
    let icon: DirectionIcon

    func path(in rect: CGRect) -> Path { icon.path(in: rect) }
}

struct DirectionIconView: View {
    let icon: DirectionIcon
    let size: CGFloat

    init(_ icon: DirectionIcon, size: CGFloat = 20) {
        self.icon = icon
        self.size = size
    }

    var body: some View {
        ZStack {
            if icon.hasFill {
                icon.filledPath(in: CGRect(x: 0, y: 0, width: size, height: size)).fill(style: FillStyle(eoFill: true))
            }
            DirectionIconShape(icon: icon)
                .stroke(style: StrokeStyle(lineWidth: 1.65 * size / 20, lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
    }
}
