// Shared/Engine/RecommendationEngine.swift
// Rhythm — 生理节律助理

import Foundation

public struct RecommendationEngine {

    // MARK: - Generate daily recommendation
    public static func generate(
        cycleDayData: CycleDayData,
        config: CycleConfig,
        biometrics: Biometrics,
        profile: UserProfile
    ) -> DailyRecommendation {

        let phase = cycleDayData.phase
        let cycleDay = cycleDayData.cycleDay
        let lutealLength = config.cycleLength - config.menstrualDays - config.follicularDays - config.ovulatoryDays
        let daysIntoLuteal = max(0, cycleDay - config.menstrualDays - config.follicularDays - config.ovulatoryDays)
        let lutealSeverity = lutealLength > 0 ? Double(daysIntoLuteal) / Double(lutealLength) : 0

        // Cognitive scores
        let cognitive = computeCognitive(phase: phase, biometrics: biometrics, profile: profile, lutealSeverity: lutealSeverity)

        // Energy score
        var energy = cycleDayData.score
        if biometrics.hrvDropPercent > 0.2 { energy = Int(Double(energy) * 0.85) }
        if biometrics.sleepScore < 60 { energy = Int(Double(energy) * 0.90) }
        energy = min(99, max(10, energy))

        // Watch summary
        let watchSummary = buildWatchSummary(phase: phase, energy: energy, cognitive: cognitive, biometrics: biometrics, profile: profile)

        // Actions
        let actions = buildActions(phase: phase, cognitive: cognitive, biometrics: biometrics, profile: profile, lutealSeverity: lutealSeverity)

        // Movement
        let movement = buildMovement(phase: phase, lutealSeverity: lutealSeverity, profile: profile)

        // Nutrition
        let nutrition = buildNutrition(phase: phase)

        // Quiet risk
        let quietRisk = computeQuietRisk(phase: phase, biometrics: biometrics, lutealSeverity: lutealSeverity)

        return DailyRecommendation(
            phase: phase,
            phaseLabel: cycleDayData.phaseLabel,
            cycleDay: cycleDay,
            energyScore: energy,
            watchSummary: watchSummary,
            actions: actions,
            cognitiveScores: cognitive,
            movementRec: movement,
            nutritionRec: nutrition,
            quietRisk: quietRisk
        )
    }

    // MARK: - Cognitive Scores
    private static func computeCognitive(phase: PhaseType, biometrics: Biometrics, profile: UserProfile, lutealSeverity: Double) -> CognitiveScores {
        let base: (verbal: Double, decision: Double, creativity: Double, focus: Double, emotional: Double)
        switch phase {
        case .ovulatory:
            base = (95, 85, 78, 72, 82)
        case .follicular:
            base = (78, 75, 82, 80, 76)
        case .luteal:
            let d = lutealSeverity
            base = (
                max(45, 78 - d * 30),
                max(40, 72 - d * 32),
                max(50, 75 - d * 25),
                max(38, 70 - d * 32),
                max(32, 72 - d * 40)
            )
        case .menstrual:
            base = (55, 50, 60, 45, 40)
        }

        // HRV adjustment
        let hrvFactor = biometrics.hrvDropPercent > 0.2 ? 0.85 : 1.0
        // Sleep adjustment
        let sleepFactor = biometrics.sleepScore < 60 ? 0.90 : 1.0
        // Work type bonus
        var verbalBonus = 1.0
        var decisionBonus = 1.0
        var focusBonus = 1.0
        var emotionalBonus = 1.0
        switch profile.workType {
        case .lawyer, .sales:       verbalBonus = 1.08
        case .executive, .investor: decisionBonus = 1.06
        case .tech, .medical:       focusBonus = 1.05
        case .creative:             break
        default:                    break
        }

        func clamp(_ v: Double) -> Int { min(99, max(10, Int(v * hrvFactor * sleepFactor))) }

        return CognitiveScores(
            verbal:    clamp(base.verbal    * verbalBonus),
            decision:  clamp(base.decision  * decisionBonus),
            creativity: clamp(base.creativity),
            focus:     clamp(base.focus     * focusBonus),
            emotional: clamp(base.emotional * emotionalBonus)
        )
    }

    // MARK: - Watch Summary
    private static func buildWatchSummary(phase: PhaseType, energy: Int, cognitive: CognitiveScores, biometrics: Biometrics, profile: UserProfile) -> String {
        if biometrics.hrvDropPercent > 0.3 {
            return NSLocalizedString("watch.summary.hrv_low", comment: "")
        }
        switch phase {
        case .ovulatory:
            return NSLocalizedString("watch.summary.ovulatory", comment: "")
        case .follicular:
            return NSLocalizedString("watch.summary.follicular", comment: "")
        case .luteal:
            if energy < 55 {
                return NSLocalizedString("watch.summary.luteal_low", comment: "")
            }
            return NSLocalizedString("watch.summary.luteal_high", comment: "")
        case .menstrual:
            return NSLocalizedString("watch.summary.menstrual", comment: "")
        }
    }

    // MARK: - Action Items
    private static func buildActions(phase: PhaseType, cognitive: CognitiveScores, biometrics: Biometrics, profile: UserProfile, lutealSeverity: Double) -> [ActionItem] {
        var items: [ActionItem] = []
        switch phase {
        case .ovulatory:
            items = [
                ActionItem(time: NSLocalizedString("time.morning", comment: ""), action: NSLocalizedString("action.ovulatory.1", comment: ""), priority: .high),
                ActionItem(time: NSLocalizedString("time.afternoon", comment: ""), action: NSLocalizedString("action.ovulatory.2", comment: ""), priority: .high),
                ActionItem(time: NSLocalizedString("time.evening", comment: ""), action: NSLocalizedString("action.ovulatory.3", comment: ""), priority: .medium),
            ]
        case .follicular:
            items = [
                ActionItem(time: NSLocalizedString("time.morning", comment: ""), action: NSLocalizedString("action.follicular.1", comment: ""), priority: .high),
                ActionItem(time: NSLocalizedString("time.afternoon", comment: ""), action: NSLocalizedString("action.follicular.2", comment: ""), priority: .medium),
                ActionItem(time: NSLocalizedString("time.evening", comment: ""), action: NSLocalizedString("action.follicular.3", comment: ""), priority: .low),
            ]
        case .luteal:
            if lutealSeverity > 0.7 {
                items = [
                    ActionItem(time: NSLocalizedString("time.morning", comment: ""), action: NSLocalizedString("action.luteal_late.1", comment: ""), priority: .high),
                    ActionItem(time: NSLocalizedString("time.afternoon", comment: ""), action: NSLocalizedString("action.luteal_late.2", comment: ""), priority: .medium),
                    ActionItem(time: NSLocalizedString("time.evening", comment: ""), action: NSLocalizedString("action.luteal_late.3", comment: ""), priority: .low),
                ]
            } else {
                items = [
                    ActionItem(time: NSLocalizedString("time.morning", comment: ""), action: NSLocalizedString("action.luteal_early.1", comment: ""), priority: .high),
                    ActionItem(time: NSLocalizedString("time.afternoon", comment: ""), action: NSLocalizedString("action.luteal_early.2", comment: ""), priority: .medium),
                    ActionItem(time: NSLocalizedString("time.evening", comment: ""), action: NSLocalizedString("action.luteal_early.3", comment: ""), priority: .low),
                ]
            }
        case .menstrual:
            items = [
                ActionItem(time: NSLocalizedString("time.morning", comment: ""), action: NSLocalizedString("action.menstrual.1", comment: ""), priority: .medium),
                ActionItem(time: NSLocalizedString("time.afternoon", comment: ""), action: NSLocalizedString("action.menstrual.2", comment: ""), priority: .low),
                ActionItem(time: NSLocalizedString("time.evening", comment: ""), action: NSLocalizedString("action.menstrual.3", comment: ""), priority: .low),
            ]
        }
        if biometrics.hrvDropPercent > 0.2 {
            items.insert(ActionItem(time: NSLocalizedString("time.allday", comment: ""), action: NSLocalizedString("action.hrv_low", comment: ""), priority: .high), at: 0)
        }
        return Array(items.prefix(4))
    }

    // MARK: - Movement
    private static func buildMovement(phase: PhaseType, lutealSeverity: Double, profile: UserProfile) -> MovementRecommendation {
        switch phase {
        case .ovulatory:
            return MovementRecommendation(
                primary: NSLocalizedString("movement.ovulatory.primary", comment: ""),
                alternatives: [
                    NSLocalizedString("movement.ovulatory.alt1", comment: ""),
                    NSLocalizedString("movement.ovulatory.alt2", comment: "")
                ],
                intensity: 5,
                durationMin: 50,
                note: NSLocalizedString("movement.ovulatory.note", comment: "")
            )
        case .follicular:
            return MovementRecommendation(
                primary: NSLocalizedString("movement.follicular.primary", comment: ""),
                alternatives: [
                    NSLocalizedString("movement.follicular.alt1", comment: ""),
                    NSLocalizedString("movement.follicular.alt2", comment: "")
                ],
                intensity: 4,
                durationMin: 40,
                note: NSLocalizedString("movement.follicular.note", comment: "")
            )
        case .luteal:
            let intensity = lutealSeverity > 0.7 ? 2 : 3
            return MovementRecommendation(
                primary: lutealSeverity > 0.7
                    ? NSLocalizedString("movement.luteal_late.primary", comment: "")
                    : NSLocalizedString("movement.luteal_early.primary", comment: ""),
                alternatives: [
                    NSLocalizedString("movement.luteal.alt1", comment: ""),
                    NSLocalizedString("movement.luteal.alt2", comment: "")
                ],
                intensity: intensity,
                durationMin: lutealSeverity > 0.7 ? 20 : 35,
                note: NSLocalizedString("movement.luteal.note", comment: "")
            )
        case .menstrual:
            return MovementRecommendation(
                primary: NSLocalizedString("movement.menstrual.primary", comment: ""),
                alternatives: [
                    NSLocalizedString("movement.menstrual.alt1", comment: ""),
                    NSLocalizedString("movement.menstrual.alt2", comment: "")
                ],
                intensity: 1,
                durationMin: 20,
                note: NSLocalizedString("movement.menstrual.note", comment: "")
            )
        }
    }

    // MARK: - Nutrition
    private static func buildNutrition(phase: PhaseType) -> NutritionRecommendation {
        switch phase {
        case .ovulatory:
            return NutritionRecommendation(
                metabolicNote: NSLocalizedString("nutrition.ovulatory.metabolic", comment: ""),
                keyNutrients: [
                    NSLocalizedString("nutrition.ovulatory.n1", comment: ""),
                    NSLocalizedString("nutrition.ovulatory.n2", comment: ""),
                    NSLocalizedString("nutrition.ovulatory.n3", comment: "")
                ],
                seedSyncing: NSLocalizedString("nutrition.seed.flax_pumpkin", comment: ""),
                avoidList: [NSLocalizedString("nutrition.avoid.processed", comment: "")]
            )
        case .follicular:
            return NutritionRecommendation(
                metabolicNote: NSLocalizedString("nutrition.follicular.metabolic", comment: ""),
                keyNutrients: [
                    NSLocalizedString("nutrition.follicular.n1", comment: ""),
                    NSLocalizedString("nutrition.follicular.n2", comment: ""),
                    NSLocalizedString("nutrition.follicular.n3", comment: "")
                ],
                seedSyncing: NSLocalizedString("nutrition.seed.flax_pumpkin", comment: ""),
                avoidList: [NSLocalizedString("nutrition.avoid.sugar", comment: "")]
            )
        case .luteal:
            return NutritionRecommendation(
                metabolicNote: NSLocalizedString("nutrition.luteal.metabolic", comment: ""),
                keyNutrients: [
                    NSLocalizedString("nutrition.luteal.n1", comment: ""),
                    NSLocalizedString("nutrition.luteal.n2", comment: ""),
                    NSLocalizedString("nutrition.luteal.n3", comment: "")
                ],
                seedSyncing: NSLocalizedString("nutrition.seed.sesame_sunflower", comment: ""),
                avoidList: [
                    NSLocalizedString("nutrition.avoid.caffeine", comment: ""),
                    NSLocalizedString("nutrition.avoid.alcohol", comment: "")
                ]
            )
        case .menstrual:
            return NutritionRecommendation(
                metabolicNote: NSLocalizedString("nutrition.menstrual.metabolic", comment: ""),
                keyNutrients: [
                    NSLocalizedString("nutrition.menstrual.n1", comment: ""),
                    NSLocalizedString("nutrition.menstrual.n2", comment: ""),
                    NSLocalizedString("nutrition.menstrual.n3", comment: "")
                ],
                seedSyncing: NSLocalizedString("nutrition.seed.sesame_sunflower", comment: ""),
                avoidList: [
                    NSLocalizedString("nutrition.avoid.cold_food", comment: ""),
                    NSLocalizedString("nutrition.avoid.caffeine", comment: "")
                ]
            )
        }
    }

    // MARK: - Quiet Risk
    private static func computeQuietRisk(phase: PhaseType, biometrics: Biometrics, lutealSeverity: Double) -> QuietRisk {
        if biometrics.hrvDropPercent > 0.3 || (phase == .luteal && lutealSeverity > 0.7 && biometrics.restingHR > 68) {
            return .high
        }
        if biometrics.hrvDropPercent > 0.1 || (phase == .luteal && lutealSeverity > 0.4) {
            return .medium
        }
        return .low
    }
}
