# Plan 017: Decide what licensing actually does before release

> phased-delivery: stage=phase-plan planning_baseline=3510b5892ec885c6e5fd60e71e598324e8dc5902 roadmap=unknown status=complete

> **Executor instructions**: This is a **design and investigation plan**, not a
> build plan. Its output is a written decision document plus two small,
> clearly-bounded code changes. Do not implement a licensing gate — deciding
> whether there should be one is the point of the exercise.
>
> Follow the steps in order. If anything in the "STOP conditions" section
> occurs, stop and report. When done, update the status row for this plan in
> `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/core/licensing lib/features/licensing`
> If any file changed since the baseline, compare the "Current state" excerpts
> against the live code before proceeding; on a mismatch, treat it as a STOP
> condition.

## Status

- **Priority**: P3
- **Effort**: M (mostly investigation and writing)
- **Risk**: LOW — no behaviour change
- **Depends on**: none
- **Category**: direction
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

The product design says this is a paid app: "The app is paid from launch, with
no free tier, advertising, or v1 subscription. The complete v1 feature set is
unlocked by a paid license" (spec §8).

The app currently ships fully unlocked. `LicenseActivationScreen` exists but no
route reaches it; `LocalLicenseRepository` is never constructed in `lib/`; no
feature checks license state.

More importantly, three things about the licensing implementation need a
decision before anyone wires it up, and each of them changes what "wiring it
up" means:

1. **The license cannot be bound to a device.** `LicensePayload`
   (`license_models.dart:3-20`) carries `licenseId`, `productId`,
   `customerReference`, `entitlement`, `issuedAt`, `activationAllowance` and
   `expiresAt` — and **no installation identifier**. `verifyLicense` takes an
   `installationId` parameter but uses it only to check it is non-empty
   (`license_verifier.dart:35-40`); it never compares it to anything in the
   payload. So one purchased license file, shared over WhatsApp, activates on
   an unlimited number of phones. The transfer token *does* bind to a device
   (`TransferPayload.destinationInstallationId`, checked at
   `license_verifier.dart:71`) — the license itself does not.

2. **No verification key ships with the app.** `LicenseVerifier` requires a
   `SimplePublicKey`, and the only places one is constructed are tests. There
   is no embedded key in `lib/`, so verification cannot run at all today.

3. **The signing code is in the app bundle.**
   `lib/core/licensing/license_issuer.dart` defines `issueLicense` and
   `issueTransferToken`. No private key ships — the key is a parameter, so no
   secret is exposed — but the signing functions themselves compile into the
   APK, where they serve no purpose. `docs/release-checklist.md:8` has an
   unticked box for exactly this: "Confirm no license private key, test key, or
   debug logging is bundled in the release artifact."

Wiring a licensing gate without settling (1) would ship enforcement that any
buyer can trivially share. That is worse than shipping unlocked: it annoys
honest customers and stops nobody.

## Current state

**The payload has no device field** — `lib/core/licensing/license_models.dart:42-51`:

```dart
  Map<String, Object?> toJson() => <String, Object?>{
        'formatVersion': 1,
        'licenseId': licenseId,
        'productId': productId,
        'customerReference': customerReference,
        'entitlement': entitlement,
        'issuedAt': issuedAt.toUtc().toIso8601String(),
        'activationAllowance': activationAllowance,
        'expiresAt': expiresAt?.toUtc().toIso8601String(),
      };
```

**`installationId` is accepted and ignored** —
`lib/core/licensing/license_verifier.dart:30-45`:

```dart
  Future<LicenseVerificationResult> verifyLicense(
    SignedLicense signed, {
    required String installationId,
    required DateTime now,
  }) async {
    if (installationId.trim().isEmpty ||
        signed.payload.activationAllowance <= 0) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.invalidPayload,
      );
    }
    if (signed.payload.entitlement != 'full') {
      ...
```

Compare with the transfer path, which *does* bind —
`license_verifier.dart:70-76`:

```dart
    if (signed.payload.activationAllowance <= 0 ||
        signed.payload.destinationInstallationId != installationId ||
        now.toUtc().isBefore(signed.payload.issuedAt.toUtc())) {
```

**The signing functions in the app bundle** —
`lib/core/licensing/license_issuer.dart:7-16`:

```dart
Future<SignedLicense> issueLicense(
  LicensePayload payload,
  SimpleKeyPair signingKey,
) async {
  final signature = await Ed25519().sign(
    utf8.encode(payload.canonicalJson),
    keyPair: signingKey,
  );
  return SignedLicense(payload: payload, signature: signature.bytes);
}
```

**Where a key would have to come from** —
`lib/core/licensing/license_repository.dart:11-24`: `LocalLicenseRepository`
takes a `verifier`, a `keyStore` and an `installationId`. Nothing in `lib/`
supplies any of them. `installationId` has no generator anywhere in the
codebase.

**The unreachable screen** —
`lib/features/licensing/presentation/license_activation_screen.dart:64-83`
handles activation and error display correctly; it is simply not routed to.

**Note on `canonicalJson`**: it is `jsonEncode(toJson())`, which depends on
Dart's map iteration order. That is stable for a literal map in one codebase,
but "canonical" JSON that is really "whatever order this Dart version emits" is
fragile if an issuer is ever written in another language. Worth recording in
the decision doc.

**The spec's intent** — `docs/superpowers/specs/2026-08-11-broiler-farm-app-design.md`
§8, quoted here so you do not need to open it:

> - A separate sales/admin workflow generates signed licenses.
> - The license includes a license ID, entitlement, customer reference,
>   activation allowance/device binding, and issue metadata.
> - The app embeds only a public verification key.
> - The private signing key never ships in the APK.
> - The app verifies activation locally and can operate offline after activation.
> - License state is stored securely and separately from farm data.

And: "License state (`lib/core/licensing/`) is stored separately from farm
data; a license failure must never block or delete farm data." (`CLAUDE.md`)

## Commands you will need

| Purpose      | Command                                       | Expected on success |
|--------------|-----------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                             | `No issues found!`  |
| Tests        | `flutter test`                                | `All tests passed!` |
| Focused      | `flutter test test/core/licensing`            | all pass            |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter analyze"`.

## Scope

**In scope**:
- `docs/decisions/2026-XX-licensing.md` (create — the deliverable)
- `tool/license_issuer.dart` or `test/support/license_issuer.dart` (move the
  signing code out of `lib/`)
- `lib/core/licensing/license_issuer.dart` (delete after the move)
- `docs/release-checklist.md` (one box's note)
- Tests updated for the moved import

**Out of scope** (do NOT do these):
- **Implementing a licensing gate.** No feature blocking, no activation
  requirement, no trial logic. The decision comes first.
- Adding an installation-id field to `LicensePayload`. That is a format change
  that invalidates any license already issued; it is one of the options the
  decision document evaluates, not something to do pre-emptively.
- Embedding a public key.
- Building the sales/admin workflow.
- `lib/core/licensing/license_verifier.dart` and `license_repository.dart` —
  investigate, do not change.

## Git workflow

- Branch: `advisor/017-licensing-decision-spike`
- Two commits: `docs: record the licensing decision` and
  `refactor(licensing): move license signing out of the app bundle`
- Do NOT push or open a PR.

## Steps

### Step 1: Confirm the three findings yourself

Do not take this plan's word for them. For each, run the check and record the
result:

```bash
# 1. No installation field in the license payload
grep -n "installation" lib/core/licensing/license_models.dart

# 2. No verification key anywhere in lib/
grep -rn "SimplePublicKey\|verificationKey" lib/

# 3. Signing code in lib/, and whether any lib/ code calls it
grep -rn "issueLicense\|issueTransferToken" lib/ test/
```

Expected: (1) no matches, (2) matches only in `license_verifier.dart`'s own
declaration, (3) definitions in `lib/core/licensing/license_issuer.dart` with
callers only in `test/`.

**Verify**: you can state each result. If any differs from the expectation,
that is a STOP condition — the code has changed and the decision doc must be
written against reality.

### Step 2: Write the decision document

Create `docs/decisions/2026-XX-licensing.md` (use today's date). It must cover:

**The question**: does v1 enforce licensing, and if so how?

**What exists today**, from step 1's evidence, with `file:line` references.

**The device-binding problem.** State plainly that a license issued under the
current payload format verifies on any device, and that `activationAllowance`
is a number nothing enforces — there is no server, so nothing counts
activations. Offline license enforcement without device binding is honour-system
enforcement.

**The options**, each with its real cost:

- **A — Ship v1 unlocked.** Sell the APK directly, rely on the sales channel.
  Zero engineering cost. Leaves revenue to trust. Defensible for a first
  release to a small, known customer base; the code stays in the repo for v1.1.
- **B — Bind to the device, then enforce.** Add an installation identifier to
  `LicensePayload`, generate a stable per-install id, check it in
  `verifyLicense`, embed a public key, wire the activation screen, and build
  the issuer as an admin tool. Cost: a license format change, a real key
  ceremony, a support process for transfers and re-installs, and a way to
  handle a farmer who factory-resets their phone. Note that a stable Android
  installation id is itself a problem — it must survive app updates but not be
  a hardware identifier requiring extra permissions.
- **C — Enforce without binding.** Wire activation as it stands: any valid
  signed license unlocks the app. Cost: near-zero engineering, and it stops a
  casual user but not a shared file. Honest framing: a speed bump, not a lock.
- **D — Defer licensing to v1.1 explicitly.** Same as A, but written down, with
  the licensing code kept and the decision revisited on a named trigger (e.g.
  "when unit sales exceed N" or "before the second distribution channel").

**A recommendation with reasoning.** You are expected to make one. Ground it in
what the repo shows: this is a direct-APK product for Iranian smallholders with
no server, no analytics, and no support infrastructure visible in the codebase.

**Open questions for the product owner**, explicitly listed, including:
- What happens when a paying farmer replaces their phone? (Spec §8 describes a
  transfer flow that needs a human support process.)
- Is a locked-out farmer's *data* still exportable? `CLAUDE.md` says a license
  failure must never block farm data — any gate design must preserve that.
- Who holds the signing key, and where?

**The `canonicalJson` fragility note** from the Current state section.

**Verify**: the document exists, names a recommendation, and lists the open
questions.

### Step 3: Move the signing code out of the app bundle

Regardless of which option is chosen, `issueLicense` and `issueTransferToken`
do not belong in `lib/` — they are an admin-side concern, their only callers
are tests, and the release checklist asks about exactly this.

Move `lib/core/licensing/license_issuer.dart` to `tool/license_issuer.dart`
(Dart's conventional location for developer tooling, excluded from the app
bundle). Update the imports in:

```bash
grep -rln "license_issuer" test/
```

Delete the original.

**Verify**:
```bash
ls lib/core/licensing/license_issuer.dart    # → no such file
flutter analyze                               # → No issues found!
flutter test test/core/licensing              # → all pass
flutter test                                  # → All tests passed!
```

If `analysis_options.yaml` needs `tool/` added to its analysis, add it — do not
exclude it. The signing code should still be type-checked.

### Step 4: Note it on the release checklist

`docs/release-checklist.md:8` reads:

```markdown
- [ ] Confirm no license private key, test key, or debug logging is bundled in the release artifact.
```

Leave the box unticked — verifying the built artifact is a device/build step
you are not performing. Add a note beneath it:

```markdown
> License signing code was moved out of `lib/` to `tool/license_issuer.dart`
> (`plans/017-licensing-decision-spike.md`); no private key was ever present in
> the repository. The box still requires inspecting a built release artifact.
```

**Verify**: `grep -n "tool/license_issuer" docs/release-checklist.md` matches
and the box above it is still `[ ]`.

### Step 5: Report

Your report must state:
- the three findings as you confirmed them in step 1,
- your recommendation and the one-line reason,
- and that no licensing gate was implemented.

## Test plan

- No new tests. This plan changes no behaviour.
- The existing licensing tests (`test/core/licensing/`,
  `test/features/licensing/`, and `test/integration_full_v1_flow_test.dart`)
  must all pass after the import move, **unedited except for the import path**.
- Verification: `flutter test` → `All tests passed!`, 84 tests (or whatever the
  count is at the time — no change either way).

## Done criteria

ALL must hold:

- [ ] `docs/decisions/2026-XX-licensing.md` exists, states the three findings
      with `file:line` evidence, evaluates four options, and names a
      recommendation
- [ ] `ls lib/core/licensing/license_issuer.dart` → no such file
- [ ] `grep -rn "issueLicense" lib/` returns no matches
- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `git diff -- test/` shows only import-path changes
- [ ] No licensing gate, activation requirement, or feature block was
      implemented
- [ ] `docs/release-checklist.md` box remains unticked, with the note added
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any step-1 check contradicts this plan's Current state.
- You find a private key, a test key, or key material anywhere in the
  repository. Report the `file:line` and the kind of key — **never the value**
  — and recommend rotation.
- Moving `license_issuer.dart` breaks a `lib/` import, meaning production code
  calls the signing functions. That would be a real finding; report it.
- You are tempted to implement a gate "since it's only a few lines". The
  device-binding problem makes that a decision with revenue and support
  consequences, not a coding task.
- Adding `tool/` to analysis surfaces new analyzer errors in the moved file.
  Fix them only if they are import-path fallout; report anything else.

## Maintenance notes

- `activationAllowance` is a field nothing enforces and nothing counts. If
  option B is chosen it becomes meaningful; under any other option it should be
  documented as decorative or removed at the next format version.
- `LicensePayload.canonicalJson` relies on Dart's map ordering. If an issuer is
  ever written outside Dart, canonicalisation must be specified explicitly
  (sorted keys, no whitespace) or signatures will not verify across
  implementations.
- `LocalLicenseRepository` needs an `installationId` that nothing generates.
  Whoever implements option B must decide what that identifier is and whether
  it survives reinstalls — that decision is at least as consequential as the
  crypto.
- Whatever is decided, `CLAUDE.md`'s rule holds: a license failure must never
  block or delete farm data, and backup export in particular must keep working
  for an unlicensed install.
