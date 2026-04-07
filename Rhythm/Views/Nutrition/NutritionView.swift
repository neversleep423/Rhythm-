// NutritionView.swift
// Rhythm Bio-Assistant — iOS

import SwiftUI

struct NutritionView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var cycleStore: CycleStore

    private var phase: CyclePhase { cycleStore.today.phase }

    private var phaseKey: String {
        switch phase {
        case .ovulatory:  return "ovulatory"
        case .follicular: return "follicular"
        case .lutealEarly, .lutealLate: return "luteal"
        case .menstrual:  return "menstrual"
        }
    }

    private var nutrients: [String] {
        ["nutrition.\(phaseKey).n1", "nutrition.\(phaseKey).n2", "nutrition.\(phaseKey).n3"]
    }

    private var avoidList: [String] {
        ["nutrition.avoid.processed", "nutrition.avoid.sugar", "nutrition.avoid.caffeine",
         "nutrition.avoid.alcohol", "nutrition.avoid.cold_food"]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Metabolic state
                VStack(alignment: .leading, spacing: 6) {
                    Text(lm.string("nutrition.metabolic"))
                        .font(.caption).foregroundColor(.gray)
                    Text(lm.string("nutrition.\(phaseKey).metabolic"))
                        .font(.system(size: 15)).foregroundColor(.white)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(phase.color.opacity(0.15))
                .cornerRadius(14)
                .padding(.horizontal)

                // Key nutrients
                VStack(alignment: .leading, spacing: 10) {
                    Text(lm.string("nutrition.key_nutrients"))
                        .font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                    HStack(spacing: 10) {
                        ForEach(nutrients, id: \.self) { key in
                            Text(lm.string(key))
                                .font(.system(size: 13, weight: .medium))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(phase.color.opacity(0.25))
                                .foregroundColor(.white)
                                .cornerRadius(20)
                        }
                    }
                }
                .padding(16)
                .background(Color.white.opacity(0.07))
                .cornerRadius(14)
                .padding(.horizontal)

                // Seed syncing
                VStack(alignment: .leading, spacing: 8) {
                    Text(lm.string("nutrition.seed_syncing"))
                        .font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                    let seedKey = (phase == .follicular || phase == .ovulatory)
                        ? "nutrition.seed.flax_pumpkin"
                        : "nutrition.seed.sesame_sunflower"
                    Text(lm.string(seedKey))
                        .font(.system(size: 14)).foregroundColor(.gray)
                }
                .padding(16)
                .background(Color.white.opacity(0.07))
                .cornerRadius(14)
                .padding(.horizontal)

                // Avoid list
                VStack(alignment: .leading, spacing: 8) {
                    Text(lm.string("nutrition.avoid"))
                        .font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                    ForEach(avoidList, id: \.self) { key in
                        HStack(spacing: 8) {
                            Image(systemName: "xmark.circle.fill").foregroundColor(.red.opacity(0.7))
                            Text(lm.string(key)).font(.system(size: 13)).foregroundColor(.gray)
                        }
                    }
                }
                .padding(16)
                .background(Color.white.opacity(0.07))
                .cornerRadius(14)
                .padding(.horizontal)

                Spacer(minLength: 40)
            }
            .padding(.top, 8)
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(lm.string("nutrition.title"))
        .navigationBarTitleDisplayMode(.large)
        .preferredColorScheme(.dark)
    }
}
