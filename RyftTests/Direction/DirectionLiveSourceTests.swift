import Foundation
import Testing

@MainActor
struct DirectionLiveSourceTests {
    @Test func bothDirectionFoldersUseOnlyExistingReadAndWritePaths() throws {
        let live = try DirectionSources.files(under: "Ryft/DirectionLive")
        let sources = try DirectionSources.direction() + live
        let clients = #"\b(APIClient|PlatformAPI|URLSession|HealthKitManager|\w*Uploader|uploader|mealOutbox)\b"#
        for file in sources {
            #expect(try !DirectionSources.contains(clients, in: file.bare), "\(file.path)")
        }
        let root = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveRoot.swift")
        #expect(root.bare.contains("AppRootContent") && root.bare.contains("pullToRefresh"))
    }

    @Test func directionHasNoLegacySignInRoutes() throws {
        let sources = try DirectionSources.direction() + DirectionSources.files(under: "Ryft/DirectionLive")
        let routes = #"\b(?:AuthRoute|CreateAccountView|LogInView|ForgotPasswordView|CheckInboxView|SetNewPasswordView|AccountHintSheet)\b|\.\s*(?:createAccount|logIn|forgotPassword|checkInbox)\b"#
        let copy = #"(?i)"[^"\n]*(?:create account|\blog in\b|sign in with email|forgot password|check your inbox|email and password)[^"\n]*""#
        for file in sources {
            #expect(try !DirectionSources.contains(routes, in: file.bare), "\(file.path)")
            #expect(try !DirectionSources.contains(copy, in: file.text), "\(file.path)")
        }
        let signIn = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveSignIn.swift")
        #expect(try DirectionSources.captures(#"accessibilityIdentifier\("welcome\.(apple|google)"\)"#, in: signIn.text) == ["apple", "google"])
        let root = try DirectionSources.file("Ryft/App/RyftApp.swift")
        #expect(root.bare.contains("!direction && auth.needsNewPassword"))
    }

    @Test func measurementAdaptersDoNotLogHealthOrSourceValues() throws {
        let measurementAdapters = ["DirectionLiveMeasurements", "DirectionLiveSleep", "DirectionLiveDevices",
                                   "DirectionLiveEffort", "DirectionLiveTrain", "DirectionLiveTrainCatalog", "DirectionLiveWorkout",
                                   "DirectionLiveRefresh", "DirectionLiveSyncLine", "DirectionWelcomeCardStore"]
        for name in measurementAdapters {
            let file = try DirectionSources.file("Ryft/DirectionLive/" + name + ".swift")
            let logging = #"\b(?:Logger|OSLog|NSLog|print|track|breadcrumb)\s*\("#
            #expect(try !DirectionSources.contains(logging, in: file.bare), "\(file.path)")
        }
    }

    @Test func comingSoonScreensHaveNoPurchaseOrNutritionClient() throws {
        let paths = ["Ryft/Direction/Screens/Fuel/DirectionFuel.swift", "Ryft/Direction/Screens/Profile/DirectionRyftPlus.swift"]
        for path in paths {
            let file = try DirectionSources.file(path)
            let clients = #"\b(StoreKit|PlusStore|Product|Transaction|NutritionSource|NutritionStore)\b"#
            #expect(try !DirectionSources.contains(clients, in: file.bare), "\(file.path)")
        }
        let legal = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveProfileResources.swift")
        #expect(legal.bare.contains("SafariView(url: LegalPage.terms.url)"))
        #expect(legal.bare.contains("SafariView(url: model.policyPage.url)"))
    }

    @Test func directionUsesTheSharedProfileLogOutPrompt() throws {
        let live = try DirectionSources.files(under: "Ryft/DirectionLive")
        for file in live {
            #expect(try !DirectionSources.contains(#"\b(?:signOut|logOut)\s*\("#, in: file.bare), "\(file.path)")
        }
        let root = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveRoot.swift")
        let liveProfile = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveProfile.swift")
        let scope = try DirectionSources.file("Ryft/Features/Profile/ProfileAccountScope.swift")
        let profile = try DirectionSources.file("Ryft/Features/Profile/ProfileView.swift")
        #expect(root.bare.contains("ProfileAccountScope(") && liveProfile.bare.contains("prompts.requestLogOut(model)"))
        #expect(scope.bare.contains(".profileLogOutConfirmation(") && profile.bare.contains(".profileLogOutConfirmation("))
    }

    @Test func liveViewsStoreOnlyPresentationStateAndAccountScopedFormDrafts() throws {
        let live = try DirectionSources.files(under: "Ryft/DirectionLive")
        let viewLayer = try DirectionSources.direction().filter { !DirectionDebugOnlyRules.isDebugOnly($0.path) }
        let stateProperty = #"@State(?:\([^)]*\))?\s+(?:private\s+)?var\s+(\w+)"#
        let allowedLiveState: [String: Set<String>] = [
            "LaunchControlView.swift": ["confirmation"], // The choice of destructive confirmation dialog only.
            "DirectionLiveFuelHost.swift": ["model"],
            // Debug-only, signed-out synthetic session and its sheet. No account data or credentials.
            "ActivityFriendsDemo.swift": ["showing", "round", "sport", "online", "cover", "manage", "recorder"],
            "JourneyPilot.swift": ["model", "presented"],
            // Opt-in internal album, owned by the account-bound tabs. No network state.
            "RitualPilot.swift": ["book", "page", "now", "failed"],
            "DirectionLiveRoot.swift": ["demoCompanion", "showsAccount", "showsDeveloperFlags", "sheet", "clockTick", "effort", "trainReads", "trainRetry", "activity",
                                        "refresh", "syncPresentation", "followsScoring", "visibleDay", "closedWelcome",
                                        // Which tab is drawn while Fuel (Coming soon) has no app tab: presentation only.
                                        "workoutExport", "fuelNavigationRevision", "pullHide",
                                        // A visibility preference from Today's load card, never its readings.
                                        "todayTrainLoadMounted"],
            // The preview's presentation only. The live recorder belongs to the host session.
            "DirectionRecordingPage+Recorder.swift": ["previewRecording"],
            // `navigation`: a counter of the screen's own selections, for Replace's late answer (owner round 2).
            "DirectionLiveRecording.swift": ["transferred"],
            "DirectionLiveWorkout.swift": ["selected", "navigation", "refreshCatalog", "loadingCatalog", "showsEffort", "effort"],
            "DirectionLiveSignIn.swift": ["path", "page", "legal", "attempt"],
            "DirectionLiveGates.swift": ["legal", "addingMethod"],
            "DirectionLivePermissionGates.swift": ["legal", "operation", "edits", "committing", "failed"],
            "DirectionLiveAboutYou.swift": ["draft", "legal"],
            "DirectionLiveAge.swift": ["showsMethod"], // The method sheet's presentation only.
            "DirectionLiveProfileBody.swift": ["policy"], // The Safari sheet's presentation only.
            "DirectionLiveTrackers.swift": ["destination", "fixture", "attempted"],
            // `model`: Devices & sync's read of this account's direct connections; `setAccount` and the page's lifetime scope it.
            "DirectionLiveDirectConnection.swift": ["model"],
            "DirectionLiveMilestone.swift": ["draftGoal", "goalsShown"],
            // `dismissed`: whether the check-in overlay already finished, so it finishes once (presentation only).
            "DirectionLiveNoDevice.swift": ["model", "soreness", "quality", "issue", "dismissed"],
            // The pushed item owns its existing model and nested presentations until the account shell closes.
            "DirectionLiveTrainDetails.swift": ["model", "sessionID", "exerciseID"],
            "DirectionLiveActivityDetail.swift": ["model", "editing", "confirmsDelete", "workout"],
            "DirectionLiveJournal.swift": ["model", "page", "choosingDay", "pending", "failure"],
        ]
        let storedAccountData = #"(?m)^\s*(?:private\s+)?(?:let|var)\s+\w+\s*:\s*(?:User\b|DailyScore\b|DayDetail\b|AccountBinding\b|Session\b)(?:\?|\s*$)"#
        for file in live + viewLayer {
            #expect(try !DirectionSources.contains(storedAccountData, in: file.bare), "\(file.path)")
        }
        let gates = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveGates.swift")
        #expect(gates.bare.contains("content(account).id(account)"))
        for file in live {
            let properties = Set(try DirectionSources.captures(stateProperty, in: file.bare))
            let allowed = allowedLiveState[URL(fileURLWithPath: file.path).lastPathComponent] ?? []
            #expect(properties.isSubset(of: allowed), "\(file.path) stores \(properties.subtracting(allowed))")
            #expect(try !DirectionSources.contains(#"\b\w*Fixtures\b|\bDirectionRoot\b|\bDirectionAppData\b"#, in: file.bare), "\(file.path)")
        }
    }

    @Test func activityFriendsRequireAnIsolatedDebugSession() throws {
        let root = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveRoot.swift")
        #expect(root.bare.contains("ActivityFriendsDemo { owner.demo && owner.account == nil && owner.isCurrent(in: env) }"))
        let demo = try DirectionSources.file("Ryft/DirectionLive/ActivityFriendsDemo.swift")
        #expect(DirectionDebugOnlyRules.problems(path: demo.path, text: demo.text).isEmpty)
        #expect(demo.text.contains("-RyftActivityFriends"))
        #expect(demo.bare.contains("ActivityRouteRecorder(source: DemoSource(), permitsGPS: { _ in false })"))
        let liveAccess = #"\b(AccountBinding|AppEnvironment|AppState|AuthService|HealthKit|Analytics|ActivityCoreLocationSource|ActivityStore)\b"#
        #expect(try !DirectionSources.contains(liveAccess, in: demo.bare))
    }

    @Test func companionRitualsStayLocalAndExplicitlyEnabled() throws {
        let root = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveRoot.swift")
        #expect(root.bare.contains("RitualPilot { owner.isCurrent(in: env) }"))
        for name in ["RitualPilot", "RitualBook"] {
            let file = try DirectionSources.file("Ryft/DirectionLive/\(name).swift")
            #expect(DirectionDebugOnlyRules.problems(path: file.path, text: file.text).isEmpty)
            #expect(try !DirectionSources.contains(#"\b(HealthKit|Analytics|UserDefaults|URLSession|AppState)\b"#, in: file.bare))
            if name == "RitualPilot" {
                #expect(file.text.contains("arguments.contains(\"-RyftCompanionRituals\")"))
            }
        }
    }

    @Test func companionJourneyIsAnIsolatedDemo() throws {
        let root = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveRoot.swift")
        #expect(root.bare.contains("JourneyPilot { owner.demo && owner.account == nil && owner.isCurrent(in: env) }"))
        let pilot = try DirectionSources.file("Ryft/DirectionLive/JourneyPilot.swift")
        #expect(DirectionDebugOnlyRules.problems(path: pilot.path, text: pilot.text).isEmpty)
        #expect(pilot.text.contains("-RyftCompanionJourney"))
        #expect(try !DirectionSources.contains(#"\b(AccountBinding|AppEnvironment|AppState|AuthService|HealthKit|Analytics)\b"#, in: pilot.bare))
    }

    @Test func recordingPresentationStateIsConfinedToTheDebugPreview() throws {
        let file = try DirectionSources.file("Ryft/DirectionLive/DirectionRecordingPage+Recorder.swift")
        let preview = try #require(try DirectionSources.slice(in: file.text, startingAt: #"#Preview\b"#))
        let states = try DirectionSources.matches(#"@State\b"#, in: file.bare)
        try #require(states.count == 1)
        let offset = states[0].range.location
        #expect(NSLocationInRange(offset, preview.range))
        #expect(DirectionSources.debugLines(file.bare)[DirectionSources.line(ofOffset: offset, in: file.bare)])
        #expect(preview.bare.contains("@Previewable @State var previewRecording: ActivityRouteRecorder?"))
    }
}
