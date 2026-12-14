import SwiftUI

/// Listening speed: five steps, each with a plain name.
struct SpeedSheet: View {
    @Environment(Store.self) private var store
    @Environment(AudioEngine.self) private var engine
    @Environment(\.dismiss) private var dismiss

    private struct Step: Hashable { let rate: Double; let name: String }
    private let steps = [Step(rate: 0.75, name: "Slower"), Step(rate: 1, name: "Normal"), Step(rate: 1.25, name: "A little faster"),
                         Step(rate: 1.5, name: "Faster"), Step(rate: 2, name: "Twice as fast")]

    var body: some View {
        OptionSheet(title: "Listening speed") {
            ForEach(steps, id: \.self) { s in
                OptionRow(title: s.name, detail: rateLabel(s.rate), on: store.rate == s.rate) {
                    engine.setRate(s.rate)
                    dismiss()
                }
            }
        }
        .sensoryFeedback(.selection, trigger: store.rate)
    }
}

/// Sleep timer: stop after some minutes or at the end of the article.
struct SleepSheet: View {
    @Environment(AudioEngine.self) private var engine
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        OptionSheet(title: "Sleep timer") {
            OptionRow(title: "Off", detail: "Keep playing", on: engine.sleep == .off) { pick(.off, nil) }
            ForEach([Sleep.m10, .m20, .m30], id: \.self) { s in
                OptionRow(title: "\(s.minutes) minutes", detail: "Stop playing after \(s.minutes) minutes", on: engine.sleep == s) {
                    pick(s, "Stops in \(s.minutes) minutes")
                }
            }
            OptionRow(title: "End of this article", detail: "Stop when this article ends", on: engine.sleep == .endOfArticle) {
                pick(.endOfArticle, "Stops at the end of this article")
            }
        }
    }

    private func pick(_ s: Sleep, _ toast: String?) {
        engine.setSleep(s)
        if let toast { router.say(toast) }
        dismiss()
    }
}

struct OptionSheet<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 8) { content }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { CloseButton() }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

struct CloseButton: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Button(role: .close) { dismiss() } label: { Image(systemName: "xmark") }
            .accessibilityLabel("Close")
    }
}

struct OptionRow: View {
    let title: String
    let detail: String
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.jakarta(16, .bold, relativeTo: .body)).foregroundStyle(Color.soiInk)
                    Text(detail).font(.jakarta(13.5, relativeTo: .subheadline)).foregroundStyle(Color.soiMuted)
                }
                Spacer(minLength: 8)
                if on {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Color.soiAccent)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 64)
            .background(on ? Color.soiAccent.opacity(0.08) : Color.soiCard, in: .rect(cornerRadius: 16))
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
