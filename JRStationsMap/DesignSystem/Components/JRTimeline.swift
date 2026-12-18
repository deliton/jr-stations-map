import SwiftUI

struct JRTimelineEvent: Identifiable, Hashable {
    let year: String
    let text: String

    var id: String { year + text }
}

struct JRTimelineDot: View {
    let step: JRTimelineStep

    var body: some View {
        Circle()
            .fill(step.dot)
            .frame(width: 18, height: 18)
            .overlay {
                Circle().strokeBorder(JRPalette.surface, lineWidth: JRStroke.dot)
            }
            .background {
                Circle()
                    .fill(step.dot.withOpacity(0.25))
                    .padding(-5)
            }
            .accessibilityHidden(true)
    }
}

struct JRTimeline: View {
    let events: [JRTimelineEvent]

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space24) {
            ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                row(event, step: JRGradients.timelineStep(at: index, of: events.count))
            }
        }
        .background(alignment: .leading) {
            ZStack {
                Capsule().fill(JRPalette.track)
                Capsule()
                    .fill(JRGradients.timeline)
                    .shadow(color: JRGradients.timelineGlow.color, radius: 4)
            }
            .frame(width: JRSpacing.space4)
            .padding(.leading, 7)
            .padding(.vertical, JRSpacing.space6)
        }
    }

    private func row(_ event: JRTimelineEvent, step: JRTimelineStep) -> some View {
        HStack(alignment: .top, spacing: JRSpacing.space16) {
            JRTimelineDot(step: step)
                .padding(.top, JRSpacing.space4)
            VStack(alignment: .leading, spacing: JRSpacing.space4) {
                Text(event.year)
                    .jrTextStyle(.title)
                    .foregroundStyle(step.year)
                Text(event.text)
                    .jrTextStyle(.bodySmall)
                    .foregroundStyle(JRPalette.textBody)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct JRPulseRing: View {
    var peakOpacity = 0.35
    var startScale = 1.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.jrPausesMotion) private var pausesMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || pausesMotion)) { context in
            let progress = JRMotion.progress(at: context.date, period: JRMotion.pulse)
            Circle()
                .fill(JRPalette.accentBlue.withOpacity(peakOpacity * (1 - progress)))
                .scaleEffect(startScale + progress * 0.6)
        }
        .accessibilityHidden(true)
    }
}

struct JRNowNode: View {
    var body: some View {
        ZStack {
            JRPulseRing()
            Circle()
                .fill(JRGradients.now)
                .overlay {
                    Circle().strokeBorder(JRPalette.surface, lineWidth: JRStroke.ring)
                }
                .jrShadow(.glow)
        }
        .frame(width: 36, height: 36)
        .accessibilityHidden(true)
    }
}

struct JRTodayCard: View {
    let text: String
    var actionTitle = "See what's nearby"
    let action: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: JRSpacing.space14) {
            JRNowNode()
            VStack(alignment: .leading, spacing: JRSpacing.space10) {
                HStack(spacing: JRSpacing.space10) {
                    Text("Today")
                        .jrTextStyle(.titleLarge)
                        .foregroundStyle(JRPalette.surface)
                    JRPill(text: "Now")
                }
                Text(text)
                    .jrTextStyle(.bodySmall)
                    .foregroundStyle(JRPalette.onDarkBody)
                    .fixedSize(horizontal: false, vertical: true)
                JRButton(title: actionTitle, variant: .inverse, size: .compact, action: action)
            }
        }
        .padding(JRSpacing.space16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(JRPalette.ink, in: .rect(cornerRadius: JRRadius.radius16))
    }
}

#Preview {
    VStack(spacing: 16) {
        JRTimeline(events: JRCatalogTimeline.events)
        JRTodayCard(text: "Trains every few minutes.", action: {})
    }
    .padding()
}
