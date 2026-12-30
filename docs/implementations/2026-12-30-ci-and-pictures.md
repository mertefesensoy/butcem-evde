---
id: IMPL-CI-PICTURES
title: Launch options, pictures, audits and the no-network check
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [CI, ARCHITECTURE, TEST-STRATEGY]
---

# 2026-12-30 — Launch options, pictures, audits and the no-network check

**Status:** In progress
**Branch:** `agent/ci`

---

## 1. Problem / Motivation

Nobody here can run the app. Screens are judged from pictures that CI takes, so the pictures have to show the right screen, finished, or fail. [NFR-CI-001](../srs/SRS.md#nfr-ci-001), [NFR-A11Y-002](../srs/SRS.md#nfr-a11y-002), [NFR-A11Y-003](../srs/SRS.md#nfr-a11y-003), [FR-SEC-003](../srs/SRS.md#fr-sec-003).

## 2. Plan

1. `App/Debug`: read the launch arguments, and a `ready` signal that names the screen.
2. Pictures: one job builds, others open the app and take pictures; a contact sheet per screen.
3. Accessibility audits on every screen, exceptions in one list.
4. A check that fails on anything that could use the network, with a mutation check.
