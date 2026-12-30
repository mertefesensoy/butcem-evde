import MoneyCore
import SwiftUI

/// A further goal (FR-GOL-004): its bowl, what is saved, and a button that adds money. The drop falls in the bowl.
struct FurtherGoalRow: View {
    let now: GoalProgress
    let player: DropPlayer
    let addMoney: @MainActor () -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let old = player.old(for: now.id)
        // Where the row beside it stacks, too: with the button next to it, amounts broke inside a number.
        let layout = typeSize.stacksRows
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.small))
            : AnyLayout(HStackLayout(spacing: Space.medium))
        TimelineView(.animation(paused: !player.isMoving(for: now.id))) { clock in
            let picture = GoalPicture(now: now, old: old, time: player.time(at: clock.date), fades: reduceMotion)
            layout {
                Button { openForm(.goal(id: now.id)) } label: {
                    row(picture.shown, drop: picture.drop)
                        .overlay {
                            if let fading = picture.fading {
                                row(fading.old, drop: nil)
                                    .background(Color(.secondarySystemGroupedBackground))
                                    .opacity(fading.opacity)
                                    .accessibilityHidden(true)
                            }
                        }
                        .contentShape(Rectangle())
                        .foregroundStyle(Color.primary)
                }
                Button(action: addMoney) {
                    Label("\(name): para ekle", systemImage: "plus.circle")
                        .labelStyle(.iconOnly)
                        .font(.title2)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .foregroundStyle(Palette.gol)
            }
            // Two buttons in one row: each takes only its own taps.
            .buttonStyle(.borderless)
        }
    }

    /// Backups from the web version can hold a goal without one.
    private var name: String { now.goal.name.isEmpty ? String(localized: "Hedef") : now.goal.name }

    private func row(_ progress: GoalProgress, drop: Moment.Frame?) -> some View {
        let format = NumberFormat(language: model.language)
        let amounts = "\(format.whole(progress.saved)) / \(format.lira(progress.goal.price))"
        let lines = [amounts, when(progress)].compactMap { $0 }
        return GaugeRow(Text(name).foregroundStyle(Palette.gol), format.progress(progress.level),
                        note: Text(lines.joined(separator: "\n")), spokenNote: Text(lines.joined(separator: ", ").spoken)) {
            DropBowl(level: progress.level.fraction, drop: drop)
        }
    }

    /// Only with a monthly saving, and not when the bowl is full: the percentage says that.
    private func when(_ progress: GoalProgress) -> String? {
        let forecast = GoalForecast(progress, today: model.today)
        return forecast == .noSaving || forecast == .reached ? nil : forecast.headline(in: model.language)
    }
}

/// A bowl that a drop can fall into. The mark's grid of 100 is the bowl's width, or less when the bowl is so
/// full that the bead would hit its edge.
struct DropBowl: View {
    let level: Double
    let drop: Moment.Frame?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Bowl(level: drop?.level ?? level)
            .overlay {
                if let drop {
                    BowlSplash(drop: drop)
                        // The same water as the bowl's own.
                        .fill(contrast == .increased && colorScheme == .light ? Brand.su : Brand.sig)
                        .clipShape(BowlInside())
                }
            }
            .animation(drop == nil && !reduceMotion ? .easeInOut(duration: 0.4) : nil, value: level)
    }
}

private struct BowlInside: Shape {
    func path(in rect: CGRect) -> Path {
        let ring = rect.width * Brand.bowlRing
        return Path(ellipseIn: rect.insetBy(dx: ring, dy: ring))
    }
}

/// The column and the bead over the water in a bowl.
private struct BowlSplash: Shape {
    let drop: Moment.Frame

    func path(in rect: CGRect) -> Path {
        let ring = rect.width * Brand.bowlRing, inside = rect.height - 2 * ring
        let depth = inside * CGFloat(1 - drop.level)
        let unit = Brand.unit(rect.width / 100, air: inside * CGFloat(1 - drop.rest))
        guard unit > 0 else { return Path() }
        let water = CGPoint(x: rect.midX, y: rect.minY + ring + depth)
        var path = drop.column > 0 ? Brand.column(height: CGFloat(drop.column), at: water, unit: unit) : Path()
        let bead: Path
        switch drop.bead {
        case .falling(let left): bead = Brand.bead(rise: (depth / unit + Brand.beadRadius) * CGFloat(left), at: water, unit: unit)
        case .thrown(let rise): bead = Brand.bead(rise: CGFloat(rise), at: water, unit: unit)
        case nil: return path
        }
        // Joined, not added: overlapping parts that run opposite ways would leave a hole.
        path = path.union(bead)
        return path
    }
}
