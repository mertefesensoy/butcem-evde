import MoneyCore
import SwiftUI

/// The goal as a lake (FR-LAK-001): the bottom is 0, the dotted line is the price, and the water stands at
/// the real percentage. It is at least `height` tall and grows with its text.
struct GoalLake: View {
    let picture: GoalPicture
    let height: CGFloat
    let addMoney: @MainActor () -> Void

    var body: some View {
        scene(picture.shown, drop: picture.drop)
            .overlay {
                if let fading = picture.fading {
                    scene(fading.old, drop: nil)
                        .opacity(fading.opacity)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }

    /// One type for every state, so that VoiceOver's place on the lake survives the moment.
    private func scene(_ progress: GoalProgress, drop: Moment.Frame?) -> Lake<EquatableView<GoalFigures>> {
        let figures = GoalFigures(progress: progress, addMoney: addMoney).equatable()
        guard let drop else { return Lake(level: progress.level.fraction, minHeight: height, hasShore: true) { figures } }
        return Lake(drop, minHeight: height, hasShore: true) { figures }
    }
}

/// What is written on the lake. It has no colours of its own, because it is drawn twice (`Lake`).
struct GoalFigures: View {
    let progress: GoalProgress
    let addMoney: @MainActor () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var figureSize: CGFloat = 72

    /// Texts start here; the dotted line runs from edge to edge.
    private static let side: CGFloat = 20
    /// A saving that is tiny beside the price needs up to six places, "%0,000001".
    static let smallestFigureScale: CGFloat = 0.3

    private var format: NumberFormat { NumberFormat(language: model.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if model.isSample && !LaunchOptions.current.plain {
                sampleLine.accessibilitySortPriority(4)
            }
            price.accessibilitySortPriority(2)
            LakeLine()
            sky
                .padding(.top, Space.large)
                .accessibilitySortPriority(3)
            Spacer(minLength: Space.large)
            water
        }
        .padding(.top, Space.small)
        .padding(.bottom, Space.standard)
        .accessibilityElement(children: .contain)
    }

    // MARK: Above the line

    private var sampleLine: some View {
        let isLarge = typeSize.isAccessibilitySize
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.tight))
            : AnyLayout(HStackLayout(spacing: Space.medium))
        return layout {
            Text("Örnek veriler").frame(maxWidth: .infinity, alignment: .leading)
            Button { model.closeSample() } label: {
                Text("Kapat")
                    .fontWeight(.semibold)
                    .padding(.horizontal, isLarge ? Space.standard : 0)
                    .frame(minWidth: 44, minHeight: 44)
                    // Under each other, it stood over the price like a second figure. The lake has no colours for it.
                    .overlay { if isLarge { Capsule().strokeBorder(lineWidth: 2) } }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.bottom, isLarge ? Space.medium : 0)
            .accessibilityLabel(Text("Örneği kapat"))
        }
        .font(.subheadline)
        .padding(.horizontal, Self.side)
        .accessibilityElement(children: .contain)
    }

    private var price: some View {
        let amount = format.lira(progress.goal.price)
        return Text(amount)
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityLabel("\(String(localized: "Hedef")), \(amount.spoken)" as String)
            .padding(.horizontal, Self.side)
            .padding(.bottom, Space.small)
    }

    // MARK: The sky

    private var sky: some View {
        let percentage = format.progress(progress.level)
        let forecast = GoalForecast(progress, today: model.today)
        let headline = forecast.headline(in: model.language)
        let monthly = format.lira(progress.goal.monthlySaving)
        let pace = forecast.duration(in: model.language).map { String(localized: "\($0), ayda \(monthly)") }
        return VStack(alignment: .leading, spacing: Space.tight) {
            Text(percentage)
                .font(.system(size: figureSize, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(Self.smallestFigureScale)
            Text(headline).font(.title3.weight(.semibold))
            if let pace {
                Text(pace).font(.subheadline)
            }
        }
        .padding(.horizontal, Self.side)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([progress.goal.name, percentage, headline, pace?.spoken ?? ""]
            .filter { !$0.isEmpty }.joined(separator: ", "))
    }

    // MARK: The water

    private var water: some View {
        let uncounted = model.ledger.goalAccount.holdings.filter { $0.missingRate == .today }.count
        let columns = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.medium))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Space.medium))
        return VStack(alignment: .leading, spacing: Space.standard) {
            columns {
                figure(uncounted > 0 ? Text("Biriken, eksik") : Text("Biriken"), format.lira(progress.saved))
                figure(Text("Kalan"), format.lira(progress.remaining))
            }
            if uncounted > 0 {
                Text("Dolarla tuttuğun \(uncounted) varlık sayılmadı: dolar kuru yazılmamış.").font(.subheadline)
            }
            addButton
        }
        .padding(.horizontal, Self.side)
    }

    private func figure(_ name: Text, _ amount: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            name.font(.subheadline)
            Text(amount)
                .font(.figureSmall)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityLabel(amount.spoken)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// White with a dark ring: on the sky the ring shows it, in the water the fill does.
    private var addButton: some View {
        Button(action: addMoney) {
            Text("Para ekle")
                .fontWeight(.semibold)
                .foregroundStyle(Palette.derin)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(Color.white)
        // Half a point further out than the button, or its white edge shows around the ring in the water.
        .overlay { Capsule().inset(by: -0.5).strokeBorder(Palette.derin, lineWidth: 2.5).allowsHitTesting(false) }
        .drawnOnce()
    }
}

/// The water moves with every frame, the texts change once. Without this they would be formatted and laid out
/// again for each picture, twice, because SwiftUI can't compare the closure.
extension GoalFigures: Equatable {
    nonisolated static func == (one: Self, other: Self) -> Bool { one.progress == other.progress }
}
