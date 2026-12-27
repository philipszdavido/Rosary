//
//  BeadStrip.swift
//  Rosary
//
//  Compact bead counter. Beads are grouped into "runs" (consecutive bead steps,
//  e.g. a decade). The map is computed once per session, so each render is O(run).
//

import SwiftUI

struct BeadMap {
    /// Step indices of each run of consecutive beads.
    let runs: [[Int]]
    /// For each step, the run to display (-1 if none).
    let runForStep: [Int]
    /// Whether the first run is a short opening run (e.g. 1 + 3 beads).
    let hasOpening: Bool

    init(steps: [Prayer]) {
        var runs: [[Int]] = []
        var current: [Int] = []
        for (i, s) in steps.enumerated() {
            if s.type == .bead {
                current.append(i)
            } else if !current.isEmpty {
                runs.append(current); current = []
            }
        }
        if !current.isEmpty { runs.append(current) }

        // Non-bead steps show the upcoming run (or the last one once past it).
        var map = Array(repeating: -1, count: steps.count)
        var r = 0
        for i in steps.indices where !runs.isEmpty {
            while r < runs.count - 1, let last = runs[r].last, i > last { r += 1 }
            map[i] = r
        }
        self.runs = runs
        self.runForStep = map
        let longest = runs.map(\.count).max() ?? 0
        self.hasOpening = runs.count > 1 && (runs.first?.count ?? 0) < longest
    }

    var isEmpty: Bool { runs.isEmpty }

    func label(forRun r: Int) -> String {
        if hasOpening {
            return r == 0 ? "Opening" : "Decade \(r) of \(runs.count - 1)"
        }
        return runs.count > 1 ? "Decade \(r + 1) of \(runs.count)" : "Beads"
    }
}

struct BeadStrip: View {
    let map: BeadMap
    let steps: [Prayer]
    let index: Int
    let isFinished: Bool
    var onTap: (Int) -> Void

    var body: some View {
        let r = map.runForStep.indices.contains(index) ? map.runForStep[index] : -1
        if r >= 0 {
            let run = map.runs[r]
            let position = run.firstIndex(of: index)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(map.label(forRun: r)).kickerStyle()
                    Spacer()
                    if let position {
                        Text("\(position + 1) / \(run.count)")
                            .font(.system(.caption, design: .rounded, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(Color.inkSecondary)
                            .contentTransition(.numericText())
                    }
                }
                HStack(spacing: 0) {
                    ForEach(Array(run.enumerated()), id: \.element) { offset, stepIndex in
                        let isLead = offset == 0 && run.count > 1 && steps[stepIndex].name != steps[run[min(1, run.count - 1)]].name
                        let done = isFinished || stepIndex < index
                        let active = stepIndex == index
                        Button { onTap(stepIndex) } label: {
                            BeadDot(isLead: isLead, done: done, active: active)
                                .frame(maxWidth: .infinity, minHeight: 32)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(steps[stepIndex].name), bead \(offset + 1)")
                        .accessibilityAddTraits(active ? .isSelected : [])
                    }
                }
                .background(alignment: .center) {
                    Rectangle().fill(Color.hairline).frame(height: 1)
                }
            }
            .animation(.snappy(duration: 0.25), value: index)
        }
    }
}

private struct BeadDot: View {
    let isLead: Bool
    let done: Bool
    let active: Bool

    var body: some View {
        let size: CGFloat = isLead ? 16 : 11
        ZStack {
            Circle().fill(done || active ? Color.ink : Color.paper)
            Circle().strokeBorder(Color.ink, lineWidth: 1.2)
            if active {
                Circle().strokeBorder(Color.ink, lineWidth: 1)
                    .padding(-5)
            }
        }
        .frame(width: size, height: size)
        .scaleEffect(active ? 1.15 : 1)
    }
}
