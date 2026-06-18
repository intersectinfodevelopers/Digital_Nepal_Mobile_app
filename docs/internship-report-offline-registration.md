# Progress Report — Offline Citizen Registration Wizard

**Date:** 2026-06-18
**Module:** Field citizen-registration flow (offline-first)
**App:** `platform_mobile` (Flutter)

---

## 1. Summary (what I did)

I implemented the **offline citizen-registration wizard** from the approved UI/UX
designs. It is a 4-step form that a field officer fills in while the device has
no internet; the data is held locally and is meant to sync when the device comes
back online.

The four steps, taken directly from the design screenshots, are:

1. **Disability Information** — disability type dropdown, 0–4 severity scale,
   multi-select "Affected Area", and a Yes/No government-certificate question.
2. **Citizen Photograph** — photo capture panel with its three states
   (empty → preview → captured) plus the photo-guidelines checklist.
3. **Education Details** — "Level & Status" and "Provider Details" panels
   (two dropdowns + two text fields).
4. **GPS & Map Preview** — map preview, accuracy readout, locked latitude /
   longitude fields, "Capture Location", and an "Enter manually" fallback.

The wizard is reached from the **offline dashboard → "Register Citizen"** button,
which I wired up. Every step shares the same chrome: the red offline banner, a
step indicator, and the Back/Next bar.

> **Key requirement met:** everything is built as **reusable components**. The
> same widgets and the same screen are connectivity-aware, so when we build the
> online experience later we reuse them as-is rather than rewriting.

---

## 2. How I approached it

1. **Read the existing codebase first.** The project already uses *clean
   architecture* (`domain` / `data` / `presentation` layers per feature), a
   shared theme (`AppColors` — Nepal navy/crimson), `ChangeNotifier`
   controllers, and a `shared/widgets/` folder. I matched those conventions
   exactly instead of inventing new ones, so the new code looks like the old.
2. **Built the reusable widgets bottom-up**, then composed the screens out of
   them, then wired routing. This keeps each piece independently testable.
3. **Kept state in one place.** A single `RegistrationDraft` object is the
   source of truth for the whole form, driven by one controller.
4. **Verified** with `flutter analyze` — **0 errors, 0 warnings** in the new
   code.

---

## 3. What I used (tech & decisions)

| Area | Choice | Why |
|------|--------|-----|
| Framework | Flutter 3.41 (stable) | Project standard |
| State | `ChangeNotifier` + `ListenableBuilder` | Already the project's pattern; no extra dependency |
| Architecture | Clean architecture (entity → controller → widgets) | Matches existing features |
| Dependencies added | **None** | Kept the build lightweight; camera/GPS plugins are isolated behind callbacks so they can be added later without touching UI |
| Styling | Existing `AppColors` / shared widget look | Visual consistency with the rest of the app |

### Online/offline reuse strategy
- `ConnectivityBanner(isOnline: …)` is **one** widget that shows the crimson
  "offline" strip or a green "synced" strip. The offline dashboard and the
  wizard both use it. The online build just passes `isOnline: true`.
- `CitizenRegistrationScreen(isOnline: …)` threads the same flag through, so the
  identical screen serves both modes.
- The controller takes **`onSaveDraft` and `captureLocation` as injected
  callbacks**. Today they run a local/simulated implementation; later we inject
  the real local database write and the real `LocationService`/GPS plugin
  without changing any UI code.

---

## 4. Files created / changed

**New reusable widgets** (`lib/shared/widgets/`)
- `connectivity_banner.dart` — online/offline status strip
- `step_indicator.dart` — numbered multi-step progress bar
- `form_section_card.dart` — titled card with navy accent + `FieldLabel`
- `labeled_dropdown.dart` — generic labelled dropdown
- `severity_scale.dart` — 0–4 tappable severity track
- `selectable_option_tile.dart` — checkbox / radio option row
- `wizard_nav_bar.dart` — Back / Next (with busy state)
- `dashed_border_box.dart` — dashed photo drop-zone outline (custom painter)
- `photo_capture_card.dart` — 3-state photo capture + `PhotoGuidelines`
- `gps_map_preview.dart` — map preview, coords, capture action

**Feature: citizen registration** (`lib/features/citizen/`)
- `domain/entities/registration_draft.dart` — the form model + all enums
- `presentation/controllers/citizen_registration_controller.dart` — wizard state
- `presentation/screens/citizen_registration_screen.dart` — wizard host
- `presentation/screens/steps/` — `disability_step`, `photograph_step`,
  `education_step`, `gps_step`, `manual_coordinates_sheet`

**Wiring / small edits**
- `lib/app/router/app_router.dart` — added `/citizen/register` route
- `lib/features/dashboard/presentation/views/offline_dashboard_view.dart` —
  "Register Citizen" now opens the wizard; switched to the shared banner
- `lib/shared/widgets/labeled_text_field.dart` — added `onChanged`,
  `initialValue`, `inputFormatters` (so it works inside forms, not just auth)

---

## 5. What is simulated / not yet real (honest status)

These are intentionally stubbed so the app compiles and is demoable now, with a
clear seam for the real implementation:

- **Camera/upload** — "Take Photo" advances the capture state but does not open a
  real camera yet. Needs an `image_picker` (or `camera`) plugin wired into the
  controller's `takePhoto()`.
- **GPS** — "Capture Location" fills in the design's sample coordinates after a
  short delay. Needs the real `LocationService`/`geolocator` injected via the
  existing `captureLocation` callback. (Manual entry already fully works.)
- **Persistence** — `submit()` marks the draft as *pending sync*; the actual
  local-database write + background sync engine are the next task (the
  `onSaveDraft` callback is ready for it).

---

## 6. Next steps (proposed)

1. Add `image_picker` and store the captured photo path on the draft.
2. Inject the real GPS service into the controller.
3. Persist the draft to the local DB and feed it into the sync queue.
4. Add form validation before allowing "Next"/"Submit".
5. Reuse the same widgets to build the **online** registration variant.

---

## 7. How to run / verify

```bash
flutter pub get
flutter analyze        # 0 errors, 0 warnings in the new code
flutter run            # Dashboard (offline) → "Register Citizen"
```
