---
id: IMPL-2026-12-30-store
title: Store pack
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ADR-0110]
---

# 2026-12-30: Store pack

**Status:** Complete as drafts. Nothing was sent to Apple or published.
**Branch:** `agent/store`

---

## 1. Problem / Motivation

The App Store page needs texts in both languages, a privacy policy, a support page, pictures and notes for a review that may question who publishes a money app.

## 2. What Changed

| File | Change |
|------|--------|
| `store/metadata/` | Name, subtitle, keywords, promotional text and description in Turkish and English |
| `store/legal/` | Privacy policy and support page, as drafts |
| `store/review-notes.md` | Notes for App Review |
| `store/README.md` | The rest of the page's fields, and what the owner still has to do |
| `scripts/store/check.mjs` | Lengths, languages, forbidden claims |

## 3. Implementation Approach

The texts claim only what the app does and what a check or a test stands behind. The privacy policy follows the files the app writes: the ledger, the widgets' file and a backup the person makes.

## 4. Mathematical / Statistical Details

None. Keywords are measured in bytes, the rest in characters.

## 5. Design Decisions

See [ADR-0110](../architecture/adr/0110-a-notebook-not-a-financial-service.md).

## 6. Verification

- `node scripts/store/check.mjs`: it first has to find seven planted mistakes. Its first run found a real one, "goal" in both the English subtitle and the keywords.
- Open: pictures, and a comparison of the description with the finished app.

## 7. Related Docs

- [Store pack](../../store/README.md)
- [Product](../../PRODUCT.md)

## Backlinks
<!-- backlinks:start -->
- [Roadmap](../roadmap/ROADMAP.md)
<!-- backlinks:end -->
