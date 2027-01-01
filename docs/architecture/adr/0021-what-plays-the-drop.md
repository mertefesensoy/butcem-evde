---
id: ADR-0021
title: The drop plays only where water rises in front of the person
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SCREEN-HEDEF, SRS]
---

# ADR-0021: The drop plays only where water rises in front of the person

## Context

[FR-LAK-004](../../srs/SRS.md#fr-lak-004) and [DESIGN.md](../../../DESIGN.md) say that one drop falls "when money goes into savings or a goal" and that nothing else plays it. They don't say which actions those are. Adding to a goal is clear. A new record of the kind Yatırım, a purchase, or a cash asset could also be read as savings.

## Decision

**"Para ekle" plays it, on the main goal and on a further goal.** Nothing else does. After a record, a purchase or an edit the level moves in 400 ms without a bounce, drop or sound.

## Consequences

- The drop always lands in water that the person is looking at, and the number that changes is beside it.
- Someone who only keeps records and has no goal never sees it.
- If the owner reads "savings" more widely, a Yatırım record is the next candidate. It would need water of its own to land in: the form closes over the list of months, where there is none.

## Alternatives considered

- **Also for records of the kind Yatırım.** Such a record raises no level: it takes money out of money in hand, so net worth falls until the asset is added ([ADR-0019](0019-money-in-hand.md)), and the savings rate comes from income and spending. The drop would land and nothing would rise, which breaks "water always means a real number".
- **Also for a cash asset in the goal account.** It does raise the lake, but from a form over another screen; the person would have to be taken to Hedef to see it.

## Backlinks
<!-- backlinks:start -->
- [Design system: Bütçem Evde](../../../DESIGN.md)
- [Günaydın Mert](../../../MORNING.md)
- [Income reaches net worth through "Eldeki para"](0019-money-in-hand.md)
- [What "Eldeki para" does where the rule is silent](0028-money-in-hand-the-open-questions.md)
- [Architecture decision records](README.md)
- [Design, the rules every screen shares](../../design/README.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Hedef, the lake and the signature moment](../../implementations/2026-12-30-goal-lake.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
