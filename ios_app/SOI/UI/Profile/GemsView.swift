import SwiftUI

/// SOI Gems: your total, a leaderboard and how gems are earned.
/// Your own total is real (from the quizzes on this phone); the other readers are sample rows until
/// a shared leaderboard exists, and the screen says so.
struct GemsView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @State private var board = "This week"

    private static let boards: [(String, [(String, String, String)])] = [
        ("This week", [("1", "Yusuf", "2,980"), ("2", "Maryam", "2,640"), ("3", "Imran", "2,410"), ("19", "Sana", "1,210")]),
        ("This issue", [("1", "Maryam", "410"), ("2", "Bilal", "385"), ("3", "Yusuf", "360"), ("10", "Hamza", "240")]),
        ("All time", [("1", "Imran", "48,200"), ("2", "Yusuf", "45,930"), ("3", "Fatima", "44,100"), ("241", "Zaid", "1,235")]),
    ]
    private static let earn = [
        ("Finish an article (read or listen)", "+10"),
        ("Each correct quiz answer", "+5"),
        ("Quiz score 7 or more", "+20"),
        ("Daily reading streak", "+5 a day"),
        ("Finish a whole issue", "+50"),
    ]

    var body: some View {
        let acc = store.account
        let rows = Self.boards.first { $0.0 == board }?.1 ?? []
        ScrollView {
            VStack(spacing: 0) {
                Text("SOI Gems")
                    .font(.cita(40, bold: true, relativeTo: .largeTitle))
                    .foregroundStyle(Color.soiGold)
                    .accessibilityAddTraits(.isHeader)
                if let acc, !acc.name.isEmpty {
                    Text(acc.name.uppercased())
                        .font(.jakarta(15, relativeTo: .subheadline)).tracking(5)
                        .foregroundStyle(Color.soiGold)
                        .padding(.top, 10)
                }
                if let since = acc?.since {
                    Text("Reading since \(since.formatted(.dateTime.month(.wide).year()))")
                        .font(.jakarta(14, relativeTo: .subheadline))
                        .foregroundStyle(Color.soiCream.opacity(0.9))
                        .padding(.top, 8)
                }

                HStack(spacing: 14) {
                    Image(systemName: "diamond.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(Color.soiGold)
                        .frame(width: 56, height: 56)
                        .background(Color.soiTeal, in: .rect(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.soiGold.opacity(0.5)))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Total gems").font(.jakarta(18, .bold, relativeTo: .headline)).foregroundStyle(.white)
                        Text(store.gems == 0 ? "Take an issue’s quiz to earn your first gems" : "Earned in quizzes on this phone")
                            .font(.jakarta(13, relativeTo: .footnote)).foregroundStyle(Color.soiCream.opacity(0.85))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(store.gems.formatted())
                        .font(.cita(30, bold: true, relativeTo: .title))
                        .foregroundStyle(Color.soiGold)
                        .contentTransition(.numericText())
                }
                .padding(18)
                .background(.white.opacity(0.08), in: .rect(cornerRadius: 20))
                .accessibilityElement(children: .combine)
                .padding(.top, 24)

                Picker("Leaderboard", selection: $board.animation(.soiSnappy)) {
                    ForEach(Indexed.list(Self.boards.map(\.0))) { Text($0.value).tag($0.value) }
                }
                .pickerStyle(.segmented)
                .padding(.top, 24)

                VStack(spacing: 2) {
                    ForEach(Indexed.list(Array(rows.prefix(3)))) { BoardRow(rank: $0.value.0, name: $0.value.1, gems: $0.value.2) }
                    Text("…").font(.cita(17, bold: true)).foregroundStyle(Color.soiGold).padding(.vertical, 4)
                        .accessibilityHidden(true)
                    BoardRow(rank: "·", name: you(acc), gems: store.gems.formatted(), you: true)
                    ForEach(Indexed.list(Array(rows.suffix(1)))) { BoardRow(rank: $0.value.0, name: $0.value.1, gems: $0.value.2) }
                }
                .padding(.top, 8)
                Text("SAMPLE · the other readers are examples until a shared leaderboard is ready")
                    .font(.jakarta(11, .semibold, relativeTo: .caption2)).tracking(0.6)
                    .foregroundStyle(Color.soiGold)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Color.soiGold.opacity(0.14), in: .capsule)
                    .padding(.top, 10)

                VStack(alignment: .leading, spacing: 0) {
                    Text("How to earn gems \(Text("PROPOSED").font(.jakarta(11, .semibold)).foregroundStyle(Color.soiGold).tracking(0.9))")
                        .font(.cita(20, bold: true, relativeTo: .title3))
                        .foregroundStyle(.white)
                        .padding(.bottom, 6)
                    ForEach(Indexed.list(Self.earn)) { item in
                        let e = item.value
                        HStack {
                            Text(e.0).font(.jakarta(14, relativeTo: .body)).foregroundStyle(Color.soiCream)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(e.1).font(.jakarta(14, .bold, relativeTo: .body)).foregroundStyle(Color.soiGold)
                        }
                        .padding(.vertical, 11)
                        .overlay(alignment: .bottom) { Rectangle().fill(Color.soiCream.opacity(0.12)).frame(height: 1) }
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 8)
                .background(.white.opacity(0.06), in: .rect(cornerRadius: 20))
                .padding(.top, 22)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                router.path(router.tab).wrappedValue = []
                router.home = []
                router.show(.home)
            } label: {
                Text("Keep reading")
                    .font(.jakarta(17, .heavy, relativeTo: .headline))
                    .foregroundStyle(Color.soiTealDeep)
                    .frame(maxWidth: 600, minHeight: 58)
                    .background(Color.soiGold, in: .rect(cornerRadius: 16))
            }
            .buttonStyle(.press)
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .background(Color.soiTealDark.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: "I read Spirit of Islam, the magazine of Maulana Wahiduddin Khan, on my phone. \(SOIConfig.site)") {
                    Label("Share the app", systemImage: "square.and.arrow.up")
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
    }

    private func you(_ acc: Account?) -> String {
        let first = acc?.name.split(separator: " ").first.map(String.init) ?? ""
        return first.isEmpty ? "You" : "\(first) (you)"
    }
}

private struct BoardRow: View {
    let rank: String
    let name: String
    let gems: String
    var you = false

    var body: some View {
        HStack(spacing: 12) {
            Text(rank).font(.cita(17, bold: true)).foregroundStyle(Color.soiGold).frame(width: 34)
            Circle().fill(Color(hex: 0x2A5566)).frame(width: 36, height: 36)
                .overlay(Text(name.prefix(1)).font(.jakarta(15, .bold)).foregroundStyle(.white))
                .accessibilityHidden(true)
            Text(name).font(.jakarta(16, .semibold, relativeTo: .body)).foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(gems).font(.jakarta(16, .bold, relativeTo: .body)).foregroundStyle(Color.soiGold)
        }
        .padding(12)
        .background(you ? Color.soiGold.opacity(0.14) : .clear, in: .rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(you ? Color.soiGold.opacity(0.4) : .clear))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(rank == "·" ? "\(name), \(gems) gems" : "Rank \(rank), \(name), \(gems) gems")
    }
}
