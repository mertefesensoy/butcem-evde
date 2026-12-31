---
id: ADR-0026
title: A copied amount stays on this iPhone and is gone after ten minutes
status: proposed
date: 2026-12-31
owner: Mert Efe Şensoy
related: [ADR-0025, ADR-0090, SRS]
---

# ADR-0026: A copied amount stays on this iPhone and is gone after ten minutes

## Context

On 31 December 2026 Mert asked for "copy to clipborad buttons". What is worth copying here is about somebody's money. The clipboard belongs to the whole phone: it outlives the app, isn't locked when the app is, and with Universal Clipboard it reaches the person's other devices.

## Decision

- **Copying is offered where a figure is worth sending on:** beside net worth, the month's result, the portfolio and the debt that is left, and in the long-press menu of a record, an asset and a debt, which copies the row as one line.
- **The text is what the screen shows,** "214.400 TL", so nobody has to guess what a bare number was.
- **`localOnly`:** it isn't handed to other devices.
- **It expires after ten minutes.** Long enough to open another app and paste, short enough that it isn't still there in the evening.
- **Nothing can be copied from the lock, the cover or a widget,** and no code but `Clipboard` touches the pasteboard.

## Consequences

- An app that is opened within those ten minutes can ask iOS to paste it, also while this app is locked. That is what copying is for. Emptying the clipboard when the app locks would make copying useless, because the app locks when the person leaves it to paste.
- Pasting on a Mac doesn't work. A backup or a shared file does that.
- Whether iOS really throws the text away in time is iOS's promise. A test checks what the app asks for, and nothing here was tried on an iPhone.
- There is no support address yet (`Support.address`), so there is no button to copy one.

## Alternatives considered

| Alternative | Why not |
|---|---|
| One or two minutes, as password managers do | An amount is less dangerous than a password, and people look for the right chat first. |
| The bare number, 214400 | Handy in a calculator, wrong in a message, and it hides the unit. |
| Making every amount selectable | iOS's selection fights with the tap that opens a row, and couldn't expire. |
