// MovementView.swift
// Rhythm Bio-Assistant — iOS

import SwiftUI

struct MovementView: View {
    @EnvironmentObject var lm: LocalizationManager
    @EnvironmentObject var cycleStore: CycleStore

    private var phase: CyclePhase { cycleStore.today.phase }

    private var primaryKey: String {
        switch phase {
        case .ovulatory:   return "movement.ovulatory.primary"
        case .follicular:  return "movement.follicular.primary"
        case .lutealEarly: return "movement.luteal_early.primary"
        case .lutealLate:  return "movement.luteal_late.primary"
        case .menstrual:   return "movement.menstrual.primary"
        }
    }

    private var altKeys: [String] {
        switch phase {
        case .ovulatory:  return ["movement.ovulatory.alt1", "movement.ovulatory.alt2"]
        case .follicular: return ["movement.follicular.alt1", "movement.follicular.alt2"]
        case .lutealEarly, .lutealLate: return ["movement.luteal.alt1", "movement.luteal.alt2"]
        case .menstrual:  return ["movement.menstrual.alt1", "movement.menstrual.alt2"]
        }
    }

    private var noteKey: String {
        switch phase {
        case .ovulatory:  return "movement.ovulatory.note"
        case .follicular: return "movement.follicular.note"
        case .lutealEarly, .lutealLate: return "movement.luteal.note"
        case .menstrual:  return "movement.menstrual.note"
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Primary recommendation
                VStack(alignment: .leading, spacing: 10) {
                    Text(lm.string("movement.primary"))
                        .font(.caption).foregroundColor(.gray)
                    Text(lm.string(primaryKey))
                        .font(.system(size: 24, weight: .bold)).foregroundColor(.white)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(phase.color.opacity(0.2))
                .cornerRadius(16)
                .padding(.horizontal)

                // Alternatives
                VStack(alignment: .leading, spacing: 8) {
                    Text(lm.string("movement.alternatives"))
                        .font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                    ForEach(altKeys, id: \.self) { key in
                        HStack {
                            Image(systemName: "checkmark.circle").foregroundColor(phase.color)
                            Text(lm.string(key)).foregroundColor(.white)
                        }
                    }
                }
                .padding(16)
                .background(Color.white.opacity(0.07))
                .cornerRadius(14)
                .padding(.horizontal)

                // Note
                HStack(spacing: 10) {
                    Image(systemName: "info.circle").foregroundColor(.orange)
                    Text(lm.string(noteKey))
                        .font(.system(size: 13)).foregroundColor(.gray)
                }
                .padding(14)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)

                Spacer(minLength: 40)
            }
            .padding(.top, 8)
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(lm.string("movement.title"))
        .navigationBarTitleDisplayMode(.large)
        .preferredColorScheme(.dark)
    }
}
