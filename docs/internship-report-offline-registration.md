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

- **Camera/upload** — ✅ **Now real.** Uses the `image_picker` plugin via
  `lib/core/media/image_picker_service.dart`. Tapping the photo area opens a
  Camera / Upload-from-Gallery sheet; the picked image is shown in the
  preview (Use Photo / Retake) and its file path is stored on the draft. iOS
  permission strings were added to `Info.plist`.
- **GPS** — "Capture Location" fills in the design's sample coordinates after a
  short delay. Needs the real `LocationService`/`geolocator` injected via the
  existing `captureLocation` callback. (Manual entry already fully works.)
- **Persistence** — `submit()` marks the draft as *pending sync*; the actual
  local-database write + background sync engine are the next task (the
  `onSaveDraft` callback is ready for it).

---

## 6. Next steps (proposed)

1. ~~Add `image_picker` and store the captured photo path on the draft.~~ ✅ Done.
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

---

# Addendum — OTP Verification (2026-06-18)

## A. What I did
Built the **Verify OTP screen** from the `otp/*` designs as part of the
forgot-password flow. The single screen reproduces all five design states:

- **default** — empty boxes, first cell focused, disabled grey "Verify",
  "Resend code in 00:45"
- **typing** — partially filled, "Verify" stays disabled until 6 digits
- **error** — red box outlines + "Invalid code. Please try again."
- **resend** — when the countdown hits zero, the timer text becomes a tappable
  red "Resend verification code"
- **success** — check badge, "Verification Successful", "Continue" → dashboard

## B. How it works
- New reusable widget **`lib/shared/widgets/otp_input_field.dart`**
  (`OtpInputField`): a row of single-digit boxes that auto-advance while typing,
  step back on backspace, support paste, and expose `onChanged` / `onCompleted`
  plus `hasError` / `enabled` flags. Reusable for any PIN/OTP entry.
- New screen **`lib/features/auth/presentation/screens/otp_verification_screen.dart`**:
  holds the stage (`input` → `verifying` → `success`), the error flag, and a
  1-second `Timer` countdown for resend.
- **Flow wiring:** Forgot Password → "Send Reset Link" now navigates to
  `/verify-otp` (route added in `app_router.dart`, accepts an `OtpArgs` with the
  masked destination). On success, "Continue" routes to the dashboard.

## C. Simulated / not yet real
- Verification is checked against a demo code **`123456`** (any other 6 digits
  shows the error state, so the error UI is demoable). Replace this with the real
  verify API call. Resend currently just restarts the timer + shows a snackbar;
  wire it to the real resend endpoint.

## D. Try it
`flutter run` → Login → "Forgot password?" → enter email → "Send Reset Link" →
enter `123456` to see success, or any other digits to see the error state; wait
45s to see the resend link enable.

---

# Addendum — Census MVP per Concept Document v1.0 (2026-07-02)

## A. What I did
Received the official **Digital Nepal Citizen Ecosystem — Complete Concept
Document v1.0** and implemented the Flutter mobile (platform-mobile) portion
of its MVP:

1. **Full 10-step census wizard** (doc §7.2 order): Consent → Core Identity →
   Family → Employment → Education → Disability → Household → Photograph →
   GPS → Review & Submit. Per-step validation blocks Next on missing required
   fields (consent, identity core, employment category, photo).
2. **Real offline-first storage** — sqflite database (`citizen_records`) with
   the doc §9.1 sync-state fields: `local_record_id` (client UUID),
   `version_number`, `sync_status` pending/synced/conflict/failed. Duplicate
   citizenship numbers are a hard stop (UNIQUE index on sanitized number —
   doc §9.2).
3. **Sync engine with the doc's idempotency pattern** — the batch UUID is
   generated once, persisted locally *before* the first transmission attempt,
   and reused on every retry so the server PK deduplicates (doc §4.2/§6.6).
   Auto-sync fires on reconnect (connectivity_plus listener); manual
   Force Sync works from the dashboard and the new Sync Queue screen.
4. **Online/offline branching** (doc §7.2 steps 8–9): online → direct
   POST /api/v1/citizens then stored as synced; offline (or connection drop
   mid-request) → queued pending.
5. **Live dashboard** — Registrations Today / Pending Sync / Offline Records
   and Recent Activity now come from the real database; last-synced timestamp
   from the engine. "View Queue" opens the new Sync Queue screen.
6. **Network layer** — dio client with typed error mapping, bearer-token
   interceptor reading JWT from flutter_secure_storage, endpoint catalogue
   matching the doc's /api/v1/ paths.
7. **Payload mapping 1:1 to the server DDL** — field names (name_en,
   citizenship_no_norm, employment_profile.sub_fields, severity_body, …)
   match Part 5 so the Spring Batch processor needs no translation.

## B. Architecture decisions
- **Swappable uploader**: `SyncUploader.forFlavor()` returns a simulated
  uploader in the development flavor and the real dio-backed one otherwise —
  the backend URL/JWT can be dropped in with zero UI changes.
- Modules modelled as small immutable value objects (CoreIdentity, FamilyInfo,
  EmploymentInfo, HouseholdInfo, ConsentInfo) held by `RegistrationDraft`.
- Employment sub-fields are data-driven per category (doc §3.2), stored as a
  map that serializes into the JSONB `sub_fields` column.

## C. Simulated / deferred (per doc Phase 2 or pending backend)
- Server calls are simulated in the dev flavor (no municipality server yet).
- JWT login flow: interceptor + storage ready; login screen still demo-mode.
- GPS uses sample coordinates until geolocator is added (seam ready).
- On-device AES-256 encryption of the SQLite payload, conflict-resolution UI,
  QR scanning (mobile_scanner), biometric consent (local_auth) — next phase.

## D. Verification
- `flutter analyze`: **No issues found** across the whole project.
- iOS pods installed for connectivity_plus, sqflite, flutter_secure_storage.
- Manual flow: register offline → record pending in queue + dashboard stats
  update → Force Sync / reconnect → record marked Synced, last-synced updates.
