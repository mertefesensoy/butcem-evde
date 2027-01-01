---
id: ADR-0028
title: What "Eldeki para" does where the rule is silent
status: proposed
date: 2027-01-01
owner: Mert Efe Şensoy
related: [ADR-0019, SRS]
---

# ADR-0028: What "Eldeki para" does where the rule is silent

## Context

[ADR-0019](0019-money-in-hand.md) is the owner's rule. Building it raised questions that the rule doesn't answer. They were answered during the build, in the form that is easiest to change, and wait for a yes or a no. The owner has decided one of them so far, the second in the table. The others are still open, so this record stays `proposed`.

## Decision

| Question | Answer | Because |
|----------|--------|---------|
| What is "taking it back" from the goal? | "Geri al" right after "Para ekle" ([FR-GOL-005](../../srs/SRS.md#fr-gol-005)). Later, whoever lowers or deletes "Birikim" is offered to add the amount to Eldeki para; that is the choice made already, and the other one only changes the asset ([FR-CSH-006](../../srs/SRS.md#fr-csh-006)) | The money may really be gone, or go back to the account. Only the person knows |
| Does an instalment that comes due lower Eldeki para? | No, only the recorded payment does. **Decided by the owner on 1 January 2027:** "keep instalments as they are" | Card payments and loan instalments are already recorded as spending. Taking both would count them twice |
| What does "calculate it from your records" start from? | From 0, less what "Para ekle" has put into "Birikim" | The rule's opening amount with nothing entered. What was put aside came out of the same income, so it would count twice. The screen shows the result before it is chosen |
| What does "Para ekle" do while nobody has chosen yet? | What it did: net worth rises | Nothing changes silently |
| Which opening amount wins when a backup is restored? | The backup's, together with its other settings. If it has none, the phone's stays as long as the two share a record; otherwise, and on an empty phone, the person is asked | An opening amount belongs to the records it was worked out for. A phone that has never seen them can't know theirs |
| What happens to goal money in a restore? | The opening amount moves by as much as "Birikim" does | "Para ekle" is booked in both, and a restore merges them separately. Without this, a backup from before "Para ekle" made 20.000 TL out of nothing |
| What counts as nothing owned? | No records, no assets, no debts, and an opening amount of 0 | Otherwise somebody who only entered their money would see the start page |
| Does the drop fall when Eldeki para is entered? | No | It isn't money put aside ([ADR-0021](0021-what-plays-the-drop.md)) |

## Consequences

- A transfer into an account that is also entered as an asset counts twice, because transfers don't change Eldeki para. The form says that a salary account isn't entered as an asset.
- After a sale the sold asset counts beside its money until it is lowered or deleted in Yatırım. The app can't know which one was sold, so the form of the record says it.
- An asset that is added without a Yatırım record raises net worth by its whole value. That is right for what was owned before, and wrong for something bought today and not recorded.

## Alternatives considered

- **Always give lowered goal money back.** Simpler, but wrong for everybody who has spent it or only corrects a mistyped amount.
- **Lower Eldeki para on the due day of an instalment.** Net worth would never be too high, but everybody who records the payment as well, as the app tells them to, would pay twice.
- **Start "calculate from your records" so that net worth stays the same.** The figure would then be an invented number that nobody recognises.

## Backlinks
<!-- backlinks:start -->
- [Günaydın Mert](../../../MORNING.md)
- [Architecture decision records](README.md)
- [Income reaches net worth through "Eldeki para"](../../implementations/2027-01-01-eldeki-para.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
