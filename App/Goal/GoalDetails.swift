import MoneyCore
import SwiftUI

/// "Ayrıntılar": what the lake is made of, how long it takes with another saving, the goal account and
/// further goals. It also stands in for the lake while no price has been entered but there is something here.
struct GoalDetails: View {
    let player: DropPlayer
    /// Opens "Para ekle" for the goal with this id.
    let addMoney: @MainActor (Goal.ID) -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm
    /// The monthly saving being tried out. Nil until the slider moves; never saved.
    @State private var trial: Decimal?

    private var progress: GoalProgress { model.ledger.goalProgress }
    private var format: NumberFormat { NumberFormat(language: model.language) }

    var body: some View {
        List {
            if progress.isSet {
                figures
                if progress.isReached { full } else { howLong }
            } else {
                SampleNotice()
                Section { Button("Hedef belirle") { openForm(.goal(id: Goal.mainID)) } }
            }
            account
            furtherGoals
        }
        .listSectionSpacing(.compact)
        .onChange(of: progress.goal) { trial = nil }
        .tapFinishes(player)
    }

    private func header(_ text: Text) -> some View { text.quiet().textCase(nil) }

    // MARK: The goal

    private var figures: some View {
        Section {
            AmountRow(Text("Fiyatı"), format.lira(progress.goal.price))
            AmountRow(Text("Elindeki katkı"), format.lira(progress.goal.saved))
            AmountRow(Text("Hedef hesabı"), format.lira(progress.account))
            AmountRow(Text("Kalan"), format.lira(progress.remaining))
            Button("Hedefi düzenle") { openForm(.goal(id: Goal.mainID)) }
        } header: {
            header(progress.goal.name.isEmpty ? Text("Hedef") : Text(progress.goal.name))
        }
    }

    /// In the place of the question how long it takes. It says what the lake says, and no more.
    private var full: some View {
        Section {
            VStack(spacing: Space.small) {
                SceneImage(.fullLake)
                Text(GoalForecast.reached.headline(in: model.language)).font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Space.small)
        }
    }

    // MARK: How long it takes

    private var howLong: some View {
        let saving = progress.trial
        let monthly = trial ?? saving.start
        let forecast = GoalForecast(progress, saving: monthly, today: model.today)
        let headline = forecast.headline(in: model.language)
        let duration = forecast.duration(in: model.language)
        return Section {
            VStack(alignment: .leading, spacing: Space.medium) {
                AmountRow(Text("Aylık birikim"), format.lira(monthly))
                    .accessibilityHidden(true)
                Slider(value: Binding { monthly.drawable } set: { trial = SavingTrial.amount(at: $0) }, in: saving.range) {
                    Text("Aylık birikim")
                }
                .accessibilityValue([format.lira(monthly).spoken, duration ?? headline].joined(separator: ", "))
                VStack(alignment: .leading, spacing: 2) {
                    if let duration { Text(duration).font(.figureSmall) }
                    Text(headline).font(duration == nil ? .headline : .subheadline)
                }
                .accessibilityElement(children: .combine)
            }
            .padding(.vertical, Space.tight)
        } header: {
            header(Text("Ne kadar sürer?"))
        } footer: {
            Text("Kaydırarak dene. Getiri hesaba katılmaz; hedefin fiyatıyla birikimin aynı oranda arttığı varsayılır.").quiet()
        }
    }

    // MARK: The goal account

    private var account: some View {
        let group = model.ledger.goalAccount
        return Section {
            if group.hasNoReturn {
                AmountRow(Text("Kâr / zarar"), String(localized: "kur bilgisi yok"))
            } else if group.cost > 0 {
                AmountRow(Text("Kâr / zarar"), format.signedLira(group.gain),
                          note: Self.gainNote(group, format).map { Text(verbatim: $0) }, tone: Palette.tone(group.gain))
            }
            ForEach(group.holdings) { holding in
                assetRow(holding)
            }
            Button("Varlık ekle") { openForm(.newAsset(.stock, inGoalAccount: true)) }
        } header: {
            header(Text("Hedef hesabı"))
        } footer: {
            if group.isEmpty {
                Text("Bir varlık eklerken “Hedef hesabına ait”i açarsan burada birikir.").quiet()
            }
        }
    }

    /// "+%7,9", and what the gain leaves out. Under the amount: on one line both were shrunk to half at the
    /// largest text.
    static func gainNote(_ group: HoldingGroup, _ format: NumberFormat) -> String? {
        let parts = [
            group.gainRatio.map { format.percent($0, signed: true) },
            group.isPartial ? String(localized: "\(group.leftOut) varlık sayılmadı: kur bilgisi yok.") : nil,
        ].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func assetRow(_ holding: Holding) -> some View {
        let asset = holding.asset
        // Cash is counted in units of 1, which says nothing.
        let units = asset.kind == .cash ? nil : "\(format.quantity(asset.quantity)) × \(format.price(asset.price, in: asset.currency))"
        let edit: @MainActor () -> Void = { openForm(.editAsset(id: asset.id)) }
        return Button(action: edit) {
            // A tap opens the form, so the name has the colour of a button, as cash has on Yatırım.
            SymbolRow(asset.kind.drawing, bead: asset.kind.bead) {
                AmountRow(Text(asset.name).foregroundStyle(Palette.gol),
                          holding.missingRate == .today ? String(localized: "kur bilgisi yok") : format.lira(holding.value),
                          note: units.map { Text($0) }, spokenNote: units.map { Text($0.spoken) })
            }
            .contentShape(Rectangle())
        }
        .foregroundStyle(Color.primary)
        .modifier(DeleteAndEdit(edit: edit, question: DeleteQuestion(asset, countsCash: model.ledger.cashInHand(today: model.today) != nil, language: model.language),
                                copy: RowText.holding(holding, language: model.language),
                                deleteReturningMoney: { model.deleteAssetReturningMoney(asset.id) }) {
            model.deleteAsset(asset.id)
        })
    }

    // MARK: Further goals

    private var furtherGoals: some View {
        Section {
            ForEach(model.ledger.extraGoalProgress) { goal in
                FurtherGoalRow(now: goal, player: player) { addMoney(goal.id) }
                    .modifier(DeleteAndEdit(edit: { openForm(.goal(id: goal.id)) }, question: DeleteQuestion(goal.goal), delete: { model.deleteGoal(goal.id) }))
            }
            Button("Hedef ekle") { openForm(.goal(id: nil)) }
        } header: {
            header(Text("Diğer hedefler"))
        }
    }
}

extension DropPlayer {
    /// The second tap, and whatever covers the water: at once, because without this the water would still take
    /// its usual 400 ms to the new level.
    func finishAtOnce() {
        var atOnce = Transaction()
        atOnce.disablesAnimations = true
        withTransaction(atOnce) { finish() }
    }
}

extension View {
    /// While a drop falls, a tap anywhere here finishes it and does nothing else (FR-LAK-004). Drags still scroll.
    func tapFinishes(_ player: DropPlayer) -> some View {
        highPriorityGesture(TapGesture().onEnded { player.finishAtOnce() }, including: player.isPlaying ? .all : .subviews)
    }
}
