import CoreGraphics

// Skeleton rectangles and section slots measured in the saved 393 pt frame reads.
enum DirectionLoadingMetrics {

    // 137:1033
    static let today: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 58, content: .cards([
            // Morning briefing
            .init(14, 365, 20, route: .recoveryDetail, marks: [
                .init(10, 10, 38, 38, 12), .init(60, 14, 96, 10, 5), .init(60, 34, 185, 8, 4),
                .init(335, 19, 20, 20, 10),
            ]),
        ])),
        .init(gap: 10, height: DirectionTodayMetrics.scoreHeight, content: .cards([
            // Recovery
            .init(14, 177.5, 24, route: .recoveryDetail, marks: [
                .init(16, 17, 54, 10, 5), .init(124, 12, 39, 20, 10), .init(14, 48, 55, 38, 6),
                .init(81, 76, 24, 11, 5.5), .init(16, 100, 146, 50, 12), .init(16, 161, 35, 8, 4),
                .init(62, 161, 48, 8, 4),
            ]),
            // Strain
            .init(201.5, 177.5, 24, marks: [
                .init(16, 17, 35, 10, 5), .init(118, 20, 38, 8, 4), .init(14, 48, 48, 38, 6),
                .init(72, 76, 24, 11, 5.5), .init(16, 112, 146, 52, 12),
            ]),
        ])),
        .init(gap: 10, height: DirectionTodayMetrics.nightHeight, content: .cards([
            // Sleep
            .init(14, 365, 24, route: .sleepDetail, marks: [
                .init(18, 18, 35, 11, 5.5), .init(272, 19, 65, 9, 4.5), .init(16, 48, 42, 32, 6),
                .init(70, 70, 24, 11, 5.5), .init(95, 69, 43, 10, 5), .init(16, 94, 150, 19, 6),
                .init(16, 145, 84, 10, 5), .init(277, 145, 70, 10, 5),
            ]),
        ])),
        .init(gap: 10, height: 150, content: .cards([
            // My Focus
            .init(14, 365, 24, marks: [
                .init(18, 18, 60, 11, 5.5), .init(18, 38, 90, 8, 4), .init(8, 58, 349, 48, 12),
            ]),
        ])),
    ]

    // 137:1205
    static let train: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 176, content: .cards([
            // Steps
            .init(14, 177.5, 24, marks: [
                .init(16, 17, 34, 10, 5), .init(127, 12, 36, 20, 10), .init(15, 50, 76, 26, 6),
                .init(16, 96, 146, 38, 12),
            ]),
            // Active time
            .init(201.5, 177.5, 24, marks: [
                .init(16, 17, 65, 10, 5), .init(117, 12, 46, 20, 10), .init(15, 50, 34, 26, 6),
                .init(61, 66, 24, 10, 5), .init(16, 92, 146, 44, 12),
            ]),
        ])),
        .init(gap: 10, height: 172, content: .cards([
            // Today
            .init(14, 365, 24, route: .effort, marks: [
                .init(18, 18, 38, 11, 5.5), .init(286, 19, 53, 9, 4.5), .init(16, 48, 44, 44, 12),
                .init(74, 54, 128, 10, 5), .init(74, 75, 96, 8, 4), .init(319, 56, 28, 28, 12),
                .init(323, 60, 20, 20, 10), .init(16, 114, 44, 44, 12), .init(74, 120, 71, 10, 5),
                .init(74, 141, 111, 8, 4), .init(327, 126, 20, 20, 10),
            ]),
        ])),
        .init(gap: 10, height: 232, content: .cards([
            // Strain performance
            .init(14, 365, 24, route: .trainLoad, marks: [
                .init(18, 18, 120, 11, 5.5), .init(276, 12, 71, 20, 10), .init(16, 52, 74, 32, 6),
                .init(127, 74, 83, 9, 4.5), .init(16, 104, 334, 88, 12),
            ]),
        ])),
    ]

    // 137:1342
    static let fuel: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 204, content: .cards([
            // Daily balance
            .init(14, 365, 24, route: .nutritionScore, marks: [
                .init(18, 18, 82, 11, 5.5), .init(18, 47, 26, 8, 4), .init(17, 66, 65, 22, 6),
                .init(138, 47, 32, 8, 4), .init(137, 66, 69, 22, 6), .init(124, 46, 1, 40, 0),
                .init(262, 47, 46, 8, 4), .init(261, 66, 47, 22, 6), .init(248, 46, 1, 40, 0),
                .init(18, 117, 35, 9, 4.5), .init(84, 117, 176, 9, 4.5), .init(292, 118, 48, 8, 4),
                .init(18, 144, 29, 9, 4.5), .init(84, 144, 176, 9, 4.5), .init(288, 145, 51, 8, 4),
                .init(18, 171, 24, 9, 4.5), .init(84, 171, 176, 9, 4.5), .init(300, 172, 41, 8, 4),
            ]),
        ])),
        .init(gap: 10, height: 206, content: .cards([
            // Meals
            .init(14, 365, 24, marks: [
                .init(18, 18, 37, 11, 5.5), .init(283, 12, 64, 20, 10), .init(22, 58, 20, 20, 10),
                .init(58, 53, 55, 10, 5), .init(58, 73, 118, 8, 4), .init(252, 57, 66, 23, 11.5),
                .init(327, 59, 20, 20, 10), .init(22, 110, 20, 20, 10), .init(58, 105, 36, 10, 5),
                .init(58, 125, 149, 8, 4), .init(251, 109, 67, 23, 11.5), .init(327, 111, 20, 20, 10),
                .init(22, 162, 20, 20, 10), .init(58, 157, 38, 10, 5), .init(58, 177, 95, 8, 4),
                .init(253, 161, 65, 23, 11.5), .init(327, 163, 20, 20, 10),
            ]),
        ])),
        // Three shortcut tiles since owner D12 removed "AI log": the frame's 365 pt row and 8 pt gaps, marks centred.
        .init(gap: 10, height: 78, content: .cards([
            // Scan
            .init(14, 116.33, 20, marks: [
                .init(47.17, 16, 22, 22, 11), .init(45.67, 51, 25, 9, 4.5),
            ]),
            // Search
            .init(138.33, 116.33, 20, marks: [
                .init(47.17, 16, 22, 22, 11), .init(41.17, 51, 34, 9, 4.5),
            ]),
            // Add food
            .init(262.67, 116.33, 20, marks: [
                .init(47.17, 16, 22, 22, 11), .init(35.67, 51, 45, 9, 4.5),
            ]),
        ])),
    ]

    // 137:1501
    static let health: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 116, content: .cards([
            // My Focus
            .init(14, 365, 24, marks: [
                .init(18, 16, 60, 11, 5.5), .init(18, 37, 148, 8, 4), .init(327, 18, 20, 20, 10),
                .init(12, 58, 63, 48, 12), .init(81, 58, 63, 48, 12), .init(150, 58, 63, 48, 12),
                .init(219, 58, 63, 48, 12), .init(288, 58, 63, 48, 12),
            ]),
        ])),
        .init(gap: 10, height: 140, content: .cards([
            // Heart
            .init(14, 365, 24, marks: [
                .init(16, 12, 16, 16, 8), .init(40, 14, 24, 10, 5), .init(39, 36, 24, 13, 6),
                .init(66, 42, 24, 8, 4), .init(99, 42, 49, 8, 4), .init(225, 30, 124, 30, 12),
                .init(16, 84, 16, 16, 8), .init(40, 86, 100, 10, 5), .init(40, 108, 24, 13, 6),
                .init(66, 114, 24, 8, 4), .init(106, 114, 64, 8, 4), .init(225, 100, 124, 30, 12),
            ]),
        ])),
        .init(gap: 10, height: 88, content: .cards([
            // Sleep
            .init(14, 177.5, 20, route: .sleepDetail, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 31, 10, 5), .init(14, 42, 56, 13, 6),
                .init(24, 67, 24, 8, 4), .init(96, 44, 70, 30, 12),
            ]),
            // SpO₂
            .init(201.5, 177.5, 20, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 28, 10, 5), .init(14, 42, 33, 13, 6),
                .init(96, 44, 70, 30, 12),
            ]),
        ])),
        .init(gap: 10, height: 88, content: .cards([
            // Temp
            .init(14, 177.5, 20, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 31, 10, 5), .init(14, 42, 56, 13, 6),
                .init(24, 67, 63, 8, 4), .init(100, 36, 66, 26, 12),
            ]),
            // Trends
            .init(201.5, 177.5, 20, route: .ryftAge, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 37, 10, 5), .init(38, 43, 76, 9, 4.5),
                .init(146, 34, 20, 20, 10),
            ]),
        ])),
        .init(gap: 10, height: 132, content: .cards([
            // Measurement timeline
            .init(14, 365, 24, marks: [
                .init(18, 18, 138, 11, 5.5), .init(18, 45, 30, 9, 4.5), .init(16, 66, 24, 24, 12),
                .init(50, 73, 30, 10, 5), .init(272, 73, 40, 10, 5), .init(327, 68, 20, 20, 10),
            ]),
        ])),
    ]

    // 144:1322
    static let recoveryDetail: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 58, content: .cards([
            // Briefing
            .init(14, 365, 20, marks: [
                .init(10, 10, 38, 38, 12), .init(60, 14, 95, 10, 5), .init(60, 34, 134, 8, 4),
            ]),
        ])),
        .init(gap: 10, height: 150, content: .cards([
            // Recovery score
            .init(14, 365, 24, marks: [
                .init(16, 17, 54, 10, 5), .init(310, 12, 39, 20, 10), .init(14, 47, 55, 38, 6),
                .init(82, 70, 24, 11, 5.5), .init(16, 123, 92, 8, 4), .init(188, 66, 161, 64, 12),
            ]),
        ])),
        .init(gap: 10, height: 226, content: .cards([
            // What moved it
            .init(14, 365, 24, marks: [
                .init(18, 18, 89, 11, 5.5), .init(208, 19, 118, 9, 4.5), .init(18, 55, 24, 10, 5),
                .init(136, 50, 130, 20, 10), .init(308, 55, 33, 10, 5), .init(18, 97, 59, 10, 5),
                .init(136, 92, 130, 20, 10), .init(299, 97, 41, 10, 5), .init(18, 139, 30, 10, 5),
                .init(136, 134, 130, 20, 10), .init(318, 139, 25, 10, 5), .init(18, 181, 87, 10, 5),
                .init(136, 176, 130, 20, 10), .init(320, 181, 24, 10, 5),
            ]),
        ])),
        .init(gap: 10, height: 76, content: .cards([
            // Resp. rate
            .init(14, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 54, 10, 5), .init(14, 43, 31, 13, 6),
                .init(54, 49, 24, 8, 4), .init(130, 49, 29, 8, 4),
            ]),
            // Skin temp
            .init(202, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 54, 10, 5), .init(14, 43, 35, 13, 6),
                .init(58, 49, 24, 8, 4), .init(121, 49, 37, 8, 4),
            ]),
        ])),
    ]

    // 144:1480
    static let sleepDetail: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 58, content: .cards([
            // Tonight
            .init(14, 365, 20, marks: [
                .init(10, 10, 38, 38, 12), .init(60, 14, 77, 10, 5), .init(60, 34, 160, 8, 4),
                .init(335, 19, 20, 20, 10),
            ]),
        ])),
        .init(gap: 10, height: 206, content: .cards([
            // Sleep score
            .init(14, 365, 24, marks: [
                .init(18, 18, 73, 11, 5.5), .init(272, 19, 65, 9, 4.5), .init(16, 48, 42, 32, 6),
                .init(70, 70, 24, 11, 5.5), .init(95, 69, 43, 10, 5), .init(62, 94, 284, 90, 12),
            ]),
        ])),
        .init(gap: 10, height: 150, content: .cards([
            // Stages
            .init(14, 365, 24, marks: [
                .init(18, 18, 43, 11, 5.5), .init(275, 19, 61, 9, 4.5), .init(34, 49, 32, 9, 4.5),
                .init(92, 51, 150, 6, 3), .init(281, 49, 24, 9, 4.5), .init(329, 49, 24, 9, 4.5),
                .init(34, 74, 24, 9, 4.5), .init(92, 76, 150, 6, 3), .init(263, 74, 37, 9, 4.5),
                .init(322, 74, 24, 9, 4.5), .init(92, 101, 150, 6, 3), .init(261, 99, 38, 9, 4.5),
                .init(322, 99, 24, 9, 4.5), .init(34, 124, 26, 9, 4.5), .init(92, 126, 150, 6, 3),
                .init(263, 124, 37, 9, 4.5), .init(322, 124, 24, 9, 4.5),
            ]),
        ])),
        .init(gap: 10, height: 76, content: .cards([
            // Efficiency
            .init(14, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 54, 10, 5), .init(14, 43, 24, 13, 6),
                .init(39, 49, 24, 8, 4), .init(107, 49, 48, 8, 4),
            ]),
            // HRV
            .init(202, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 24, 10, 5), .init(14, 43, 24, 13, 6),
                .init(41, 49, 24, 8, 4), .init(106, 49, 49, 8, 4),
            ]),
        ])),
        .init(gap: 8, height: 76, content: .cards([
            // Resp. rate
            .init(14, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 54, 10, 5), .init(14, 43, 31, 13, 6),
                .init(54, 49, 24, 8, 4), .init(130, 49, 29, 8, 4),
            ]),
            // Sleep debt
            .init(202, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 58, 10, 5), .init(14, 43, 57, 13, 6),
                .init(100, 49, 54, 8, 4),
            ]),
        ])),
    ]

    // 144:1690
    static let trainLoad: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 188, content: .cards([
            // Cardio load
            .init(14, 178, 24, marks: [
                .init(16, 17, 36, 10, 5), .init(26, 36, 50, 11, 5.5), .init(148, 14, 16, 16, 8),
                .init(29, 62, 120, 120, 12), .init(73, 105, 27, 22, 6), .init(49, 163, 69, 8, 4),
            ]),
            // Muscular load
            .init(202, 178, 24, marks: [
                .init(16, 17, 50, 10, 5), .init(26, 36, 50, 11, 5.5), .init(148, 14, 16, 16, 8),
                .init(29, 62, 120, 120, 12), .init(73, 105, 28, 22, 6), .init(49, 163, 69, 8, 4),
            ]),
        ])),
        .init(gap: 18, height: 32, content: .section("cardio")),
        .init(gap: 0, height: 76, content: .cards([
            // Active time
            .init(14, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 60, 10, 5), .init(14, 43, 42, 13, 6),
                .init(66, 49, 24, 8, 4), .init(140, 49, 24, 8, 4),
            ]),
            // Active energy
            .init(202, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 75, 10, 5), .init(14, 43, 42, 13, 6),
                .init(66, 49, 24, 8, 4), .init(140, 49, 24, 8, 4),
            ]),
        ])),
        .init(gap: 8, height: 76, content: .cards([
            // VO₂ max
            .init(14, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 47, 10, 5), .init(14, 43, 24, 13, 6),
                .init(41, 49, 44, 8, 4),
            ]),
            // HR recovery
            .init(202, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 65, 10, 5), .init(14, 43, 24, 13, 6),
                .init(40, 49, 24, 8, 4), .init(150, 49, 24, 8, 4),
            ]),
        ])),
        .init(gap: 18, height: 32, content: .section("strength")),
        .init(gap: 0, height: 76, content: .cards([
            // Total sets
            .init(14, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 53, 10, 5), .init(14, 43, 24, 13, 6),
                .init(129, 49, 30, 8, 4),
            ]),
            // Volume
            .init(202, 178, 24, marks: [
                .init(14, 12, 16, 16, 8), .init(38, 14, 41, 10, 5), .init(14, 43, 44, 13, 6),
                .init(69, 49, 24, 8, 4), .init(140, 49, 24, 8, 4),
            ]),
        ])),
        .init(gap: 10, height: 130, content: .cards([
            // Muscle freshness
            .init(14, 365, 24, marks: [
                .init(18, 18, 110, 11, 5.5), .init(331, 14, 16, 16, 8), .init(18, 49, 31, 10, 5),
                .init(142, 50, 26, 8, 4), .init(18, 60, 155, 20, 10), .init(192, 49, 24, 10, 5),
                .init(321, 50, 24, 8, 4), .init(192, 60, 155, 20, 10), .init(18, 89, 35, 10, 5),
                .init(147, 90, 24, 8, 4), .init(18, 100, 155, 20, 10), .init(192, 89, 35, 10, 5),
                .init(321, 90, 24, 8, 4), .init(192, 100, 155, 20, 10),
            ]),
        ])),
    ]

    // 144:1901
    static let nutritionScore: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 150, content: .cards([
            // Nutrition score
            .init(14, 365, 24, marks: [
                .init(18, 20, 110, 110, 12), .init(52, 59, 37, 26, 6), .init(58, 95, 26, 9, 4.5),
                .init(150, 31, 65, 10, 5), .init(331, 31, 24, 10, 5), .init(150, 46, 197, 20, 10),
                .init(150, 89, 82, 10, 5), .init(321, 89, 24, 10, 5), .init(150, 104, 197, 20, 10),
            ]),
        ])),
        .init(gap: 10, height: 196, content: .cards([
            // Targets
            .init(14, 365, 24, marks: [
                .init(18, 18, 48, 11, 5.5), .init(239, 19, 92, 9, 4.5), .init(18, 44, 329, 20, 10),
                .init(18, 93, 35, 9, 4.5), .init(84, 93, 176, 9, 4.5), .init(291, 94, 48, 8, 4),
                .init(18, 127, 29, 9, 4.5), .init(84, 127, 176, 9, 4.5), .init(287, 128, 51, 8, 4),
                .init(18, 161, 24, 9, 4.5), .init(84, 161, 176, 9, 4.5), .init(299, 162, 41, 8, 4),
            ]),
        ])),
        .init(gap: 10, height: 118, content: .cards([
            // Net energy
            .init(14, 365, 24, marks: [
                .init(18, 18, 68, 11, 5.5), .init(18, 44, 73, 13, 6), .init(205, 49, 121, 9, 4.5),
                .init(18, 70, 329, 20, 10),
            ]),
        ])),
        .init(gap: 10, height: 104, content: .cards([
            // Shortcuts
            .init(14, 365, 24, marks: [
                .init(14, 10, 32, 32, 12), .init(58, 21, 57, 11, 5.5), .init(335, 18, 16, 16, 8),
                .init(272, 21, 48, 10, 5), .init(14, 62, 32, 32, 12), .init(58, 73, 77, 11, 5.5),
                .init(335, 70, 16, 16, 8), .init(272, 73, 48, 10, 5),
            ]),
        ])),
    ]

    // 144:2054
    static let ryftAge: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 186, content: .cards([
            // RYFT Age
            .init(14, 365, 24, marks: [
                .init(15, 27, 94, 38, 6), .init(131, 50, 34, 11, 5.5), .init(16, 88, 273, 26, 12),
                .init(18, 128, 329, 20, 10), .init(182, 131, 2, 14, 7),
            ]),
        ])),
        .init(gap: 10, height: 284, content: .cards([
            // What shapes it
            .init(14, 365, 24, marks: [
                .init(18, 18, 93, 11, 5.5), .init(302, 19, 38, 9, 4.5), .init(14, 58, 32, 32, 12),
                .init(58, 59, 110, 11, 5.5), .init(58, 79, 37, 9, 4.5), .init(315, 68, 27, 11, 5.5),
                .init(14, 118, 32, 32, 12), .init(58, 119, 35, 11, 5.5), .init(58, 139, 94, 9, 4.5),
                .init(313, 128, 29, 11, 5.5), .init(14, 178, 32, 32, 12), .init(58, 179, 47, 11, 5.5),
                .init(58, 199, 71, 9, 4.5), .init(313, 188, 29, 11, 5.5), .init(14, 238, 32, 32, 12),
                .init(58, 239, 53, 11, 5.5), .init(58, 259, 64, 9, 4.5), .init(313, 248, 29, 11, 5.5),
            ]),
        ])),
        .init(gap: 12, height: 28, content: .ageNote),
        .init(gap: 0, height: 52, content: .cards([
            // How it works
            .init(14, 365, 24, marks: [
                .init(14, 10, 32, 32, 12), .init(58, 21, 132, 11, 5.5), .init(335, 18, 16, 16, 8),
            ]),
        ])),
    ]

    // 144:2197
    static let selectActivity: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 36, content: .cards([
            // Chip Running
            .init(16, 83, 18, marks: [
                .init(14, 13, 47, 10, 5),
            ]),
            // Chip Walking
            .init(107, 81, 18, marks: [
                .init(14, 13, 45, 10, 5),
            ]),
            // Chip Cycling
            .init(196, 78, 18, marks: [
                .init(14, 13, 43, 10, 5),
            ]),
            // Chip Strength
            .init(282, 87, 18, marks: [
                .init(14, 13, 50, 10, 5),
            ]),
            // Chip Swimming
            .init(377, 98, 18, marks: [
                .init(14, 13, 60, 10, 5),
            ]),
        ])),
        .init(gap: 18, height: 24, content: .heading("most_frequent")),
        .init(gap: 0, height: 156, content: .cards([
            // Most frequent
            .init(14, 365, 24, marks: [
                .init(14, 10, 32, 32, 12), .init(58, 21, 103, 11, 5.5), .init(335, 18, 16, 16, 8),
                .init(14, 62, 32, 32, 12), .init(58, 73, 74, 11, 5.5), .init(335, 70, 16, 16, 8),
                .init(14, 114, 32, 32, 12), .init(58, 125, 82, 11, 5.5), .init(335, 122, 16, 16, 8),
            ]),
        ])),
        .init(gap: 20, height: 24, content: .heading("running")),
        .init(gap: 0, height: 156, content: .cards([
            // Running
            .init(14, 365, 24, marks: [
                .init(14, 10, 32, 32, 12), .init(58, 21, 63, 11, 5.5), .init(335, 18, 16, 16, 8),
                .init(14, 62, 32, 32, 12), .init(58, 73, 50, 11, 5.5), .init(335, 70, 16, 16, 8),
                .init(14, 114, 32, 32, 12), .init(58, 125, 58, 11, 5.5), .init(335, 122, 16, 16, 8),
            ]),
        ])),
        .init(gap: 20, height: 24, content: .heading("cycling")),
        .init(gap: 0, height: 104, content: .cards([
            // Cycling
            .init(14, 365, 24, marks: [
                .init(14, 10, 32, 32, 12), .init(58, 21, 77, 11, 5.5), .init(335, 18, 16, 16, 8),
                .init(14, 62, 32, 32, 12), .init(58, 73, 66, 11, 5.5), .init(335, 70, 16, 16, 8),
            ]),
        ])),
        .init(gap: 20, height: 24, content: .heading("walking")),
        .init(gap: 0, height: 104, content: .cards([
            // Walking
            .init(14, 365, 24, marks: [
                .init(14, 10, 32, 32, 12), .init(58, 21, 71, 11, 5.5), .init(335, 18, 16, 16, 8),
                .init(14, 62, 32, 32, 12), .init(58, 73, 27, 11, 5.5), .init(335, 70, 16, 16, 8),
            ]),
        ])),
    ]

    static let activitySearch = DirectionSkeletonCard(16, 361, 26, marks: [
        .init(18, 16, 20, 20, 10),
        .init(48, 21, 99, 11, 5.5),
    ])

    // 144:2372
    static let muscleGroups: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 36, content: .segments),
        .init(gap: 12, height: 360, content: .cards([
            // Skeleton
            .init(34, 150, 24, ground: true, marks: []),
            // Skeleton
            .init(209, 150, 24, ground: true, marks: []),
        ])),
        .init(gap: 14, height: 32, content: .cards([
            // Chip All
            .init(16, 44, 16, marks: [
                .init(14, 11, 24, 10, 5),
            ]),
            // Chip Fresh
            .init(68, 73, 16, marks: [
                .init(24, 11, 30, 10, 5),
            ]),
            // Chip Recovering
            .init(149, 108, 16, marks: [
                .init(24, 11, 60, 10, 5),
            ]),
            // Chip Loaded
            .init(265, 85, 16, marks: [
                .init(24, 11, 40, 10, 5),
            ]),
        ])),
        .init(gap: 10, height: 36, content: .pager([
            // Date
            .init(56, 241, 18, marks: [
                .init(74, 12, 80, 10, 5),
            ]),
        ])),
        .init(gap: 18, height: 28, content: .muscleTitle),
        .init(gap: 0, height: 220, content: .cards([
            // Muscle list
            .init(14, 365, 24, marks: [
                .init(18, 24, 12, 12, 6), .init(42, 15, 40, 11, 5.5), .init(42, 35, 125, 9, 4.5),
                .init(245, 20, 102, 20, 10), .init(18, 84, 12, 12, 6), .init(42, 75, 37, 11, 5.5),
                .init(42, 95, 111, 9, 4.5), .init(245, 80, 102, 20, 10), .init(18, 144, 12, 12, 6),
                .init(42, 135, 24, 11, 5.5), .init(42, 155, 138, 9, 4.5), .init(245, 140, 102, 20, 10),
            ]),
        ])),
    ]

    // 144:2569
    static let profile: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 84, content: .cards([
            // Identity
            .init(14, 365, 24, marks: [
                .init(16, 16, 52, 52, 12), .init(31, 36, 24, 11, 5.5), .init(82, 23, 47, 13, 6),
                .init(94, 49, 175, 9, 4.5),
            ]),
        ])),
        .init(gap: 10, height: 76, content: .cards([
            // RYFT Plus
            .init(14, 365, 24, marks: [
                .init(16, 15, 44, 22, 11), .init(70, 21, 63, 11, 5.5), .init(16, 49, 174, 9, 4.5),
                .init(333, 28, 20, 20, 10),
            ]),
        ])),
        .init(gap: 18, height: 24, content: .heading("you")),
        .init(gap: 0, height: 104, content: .cards([
            // You
            .init(14, 365, 24, marks: [
                .init(14, 10, 32, 32, 12), .init(58, 21, 119, 11, 5.5), .init(335, 18, 16, 16, 8),
                .init(14, 62, 32, 32, 12), .init(58, 73, 28, 11, 5.5), .init(335, 70, 16, 16, 8),
                .init(291, 73, 32, 10, 5), .init(0, 0, 365, 52, 12), .init(0, 52, 365, 52, 12),
            ]),
        ])),
        .init(gap: 18, height: 24, content: .heading("general")),
        .init(gap: 0, height: 312, content: .cards([
            // General
            .init(14, 365, 24, marks: [
                .init(14, 10, 32, 32, 12), .init(58, 21, 51, 11, 5.5), .init(335, 18, 16, 16, 8),
                .init(14, 62, 32, 32, 12), .init(58, 73, 78, 11, 5.5), .init(335, 70, 16, 16, 8),
                .init(310, 73, 24, 10, 5), .init(14, 114, 32, 32, 12), .init(58, 125, 105, 11, 5.5),
                .init(335, 122, 16, 16, 8), .init(286, 125, 37, 10, 5), .init(14, 166, 32, 32, 12),
                .init(58, 177, 49, 11, 5.5), .init(335, 174, 16, 16, 8), .init(14, 218, 32, 32, 12),
                .init(58, 229, 46, 11, 5.5), .init(335, 226, 16, 16, 8), .init(14, 270, 32, 32, 12),
                .init(58, 281, 112, 11, 5.5), .init(335, 278, 16, 16, 8), .init(240, 281, 76, 10, 5),
                .init(0, 0, 365, 52, 12), .init(0, 52, 365, 52, 12), .init(0, 104, 365, 52, 12),
                .init(0, 156, 365, 52, 12), .init(0, 208, 365, 52, 12), .init(0, 260, 365, 52, 12),
            ]),
        ])),
    ]

    // 144:2739
    static let ryftPlus: [DirectionSkeletonRow] = [
        .init(gap: 0, height: 72, content: .cards([
            // Plan Yearly
            .init(16, 176, 20, marks: [
                .init(15, 15, 70, 12, 6), .init(15, 41, 100, 10, 5),
            ]),
            // Plan Monthly
            .init(201, 176, 20, marks: [
                .init(15, 15, 70, 12, 6), .init(15, 41, 100, 10, 5),
            ]),
        ])),
    ]
}
