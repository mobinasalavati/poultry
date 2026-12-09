# Licensing decision — v1

Date: 2026-09-09 (updated 2026-12-09)
Status: Option B approved by product owner — device-bound Ed25519 licensing (`formatVersion: 2`, `installationId` in `SecureKeyStore`, `tool/license_cli.dart` issuer, backup export reachable behind gate).
Scope: decision record and architectural constraints for `docs/superpowers/plans/2026-12-09-device-bound-licensing.md`.

## The question

Does v1 enforce licensing, and if so how?

The spec (`docs/superpowers/specs/2026-08-11-broiler-farm-app-design.md:395`) states the
product intent plainly: "The app is paid from launch, with no free tier, advertising, or
v1 subscription. The complete v1 feature set is unlocked by a paid license." The codebase
does not do this. It contains a complete-looking set of licensing primitives that nothing
in the running app ever reaches. Before wiring any of it up, we have to decide whether
offline licensing can actually be enforced for this product at all — and if it cannot be
enforced honestly, whether shipping a gate is worth its cost.

## What exists today

Confirmed by direct inspection on 2026-09-09, branch `advisor/017-licensing-decision-spike`.

### The license payload has no installation identifier

`LicensePayload` (`lib/core/licensing/license_models.dart:3-20`) carries `licenseId`,
`productId`, `customerReference`, `entitlement`, `issuedAt`, `activationAllowance` and an
optional `expiresAt`. There is no installation or device identifier of any kind.
`grep -n "installation" lib/core/licensing/license_models.dart` returns no matches for
the license payload — the only `installation` string in the file belongs to
`TransferPayload.destinationInstallationId` (`license_models.dart:104,110,117`), which is
a different type on a different path.

`toJson` (`license_models.dart:42-51`) emits exactly those fields plus a
`'formatVersion': 1` discriminator. `fromJson` (`license_models.dart:55-67`) reads the
same set and ignores `formatVersion` entirely — worth noting, because the version tag is
signed but never checked, so it cannot currently be used to reject an old format.

### Verification is inert — no key ships in `lib/`

`grep -rn "SimplePublicKey\|verificationKey" lib/` matches four lines, all of them
`LicenseVerifier`'s own declaration and internal uses:

- `lib/core/licensing/license_verifier.dart:25` — `LicenseVerifier(this.verificationKey);`
- `lib/core/licensing/license_verifier.dart:27` — `final SimplePublicKey verificationKey;`
- `lib/core/licensing/license_verifier.dart:55,82` — `publicKey: verificationKey`

The key is a constructor parameter. Every `SimplePublicKey` that actually exists is
constructed in tests, from an ephemeral keypair generated at runtime
(`Ed25519().newKeyPair()` in `test/core/licensing/license_verifier_test.dart:14`,
`test/core/licensing/license_repository_test.dart:12,42`,
`test/features/licensing/license_activation_screen_test.dart:14`,
`test/integration_full_v1_flow_test.dart:60`). No verification key ships in the APK, so
**license verification cannot run at all today** — there is no key to verify against.

The spec's requirement "The app embeds only a public verification key"
(`spec:401`) is unmet, and so, trivially, is "The private signing key never ships in the
APK" (`spec:402`) — no key of either kind exists in the repository.

### `verifyLicense` takes an `installationId` it never binds to

`verifyLicense` (`lib/core/licensing/license_verifier.dart:30-63`) accepts
`required String installationId` and uses it exactly once, at `license_verifier.dart:35`:

```dart
if (installationId.trim().isEmpty || signed.payload.activationAllowance <= 0) {
```

It checks the id is non-empty. It never compares it to anything in the payload — it
cannot, because the payload has no such field. The parameter is a shape without a
purpose: it makes the signature look device-bound while binding nothing.

The transfer path, by contrast, *does* bind to a device. `verifyTransferToken`
(`license_verifier.dart:65-90`) rejects a token whose destination is not this install at
`license_verifier.dart:71`:

```dart
signed.payload.destinationInstallationId != installationId ||
```

So the design intent was real and was implemented for transfers, then omitted for the
license itself. This asymmetry is the central finding: the codebase can prove a
*transfer* was meant for this phone, but cannot prove a *license* was.

### The signing code sits in the app package

`grep -rn "issueLicense\|issueTransferToken" lib/ test/` finds the definitions in
`lib/core/licensing/license_issuer.dart:7-16` and `license_issuer.dart:18-27`, and callers
only in four test files: `test/integration_full_v1_flow_test.dart:68`,
`test/core/licensing/license_verifier_test.dart:33,44,59,70`,
`test/core/licensing/license_repository_test.dart:21,51`, and
`test/features/licensing/license_activation_screen_test.dart:15`.

No production code calls either function, and nothing reachable from `lib/main.dart` imports
the licensing package, so `license_issuer.dart` is tree-shaken out of current builds rather
than shipped. No private key ships either — the signing key is a `SimpleKeyPair` parameter
(`license_issuer.dart:9,20`) — so this was never a key leak. The problem is structural, not
present-tense: signing code living under `lib/` can be pulled into the app binary by any
future import from reachable code, and the release-checklist question ("no license private
key, test key, or debug logging bundled in the release artifact") can then only be answered
by unpacking a built artifact instead of reading the source tree. Moving the issuer to
`tool/` — a directory the build never compiles from — makes that answer structural, and is
tracked as a separate task.

### Nothing constructs the licensing stack

`LocalLicenseRepository` (`lib/core/licensing/license_repository.dart:11-24`) requires a
`keyStore`, a `verifier` and an `installationId`. Nothing in `lib/` supplies any of the
three — `grep -rn "LocalLicenseRepository\|LicenseVerifier(" lib/` matches only the
declarations themselves and the screen's field type
(`lib/features/licensing/presentation/license_activation_screen.dart:13`). There is no
installation-id generator anywhere in the codebase: every `installationId` occurrence in
`lib/` is a parameter or field being passed through
(`license_repository.dart:15,23,30`, `license_verifier.dart:32,35,67,71`), never a value
being produced.

`LicenseActivationScreen`
(`lib/features/licensing/presentation/license_activation_screen.dart:64-73,79-101`) handles
activation and error display correctly — it parses a pasted license, calls
`repository.activate`, and surfaces the failure status in Persian — but no route reaches
it. Its only construction is in its own widget test
(`test/features/licensing/license_activation_screen_test.dart:35`). `_AppSession.open()`
in `lib/app/app.dart` never builds a licensing object, and no feature checks license
state: no file outside `lib/core/licensing/` and `lib/features/licensing/` imports the
licensing package at all.

**Net effect: the app ships fully unlocked, and would continue to do so even if a license
file were handed to a user, because there is no route to the activation screen and no key
to verify with.**

## The device-binding problem

State it plainly, because it determines the decision:

**A license issued under the current payload format verifies on any device.** The payload
contains nothing device-specific and the verifier compares nothing device-specific. A
signature proves only that *we* issued the license — not who it was issued to, and not
where it may run.

**`activationAllowance` is a number nothing enforces.** It is checked only for being
greater than zero — once in `verifyLicense`
(`license_verifier.dart:36`) and again on the transfer path (`license_verifier.dart:70`).
Enforcing "this license may be activated
on three devices" requires counting activations across devices, and counting requires a
server. There is no server, no network client, and no analytics anywhere in this
codebase. Nothing counts. The field is documentation, not a control.

The consequence: **offline license enforcement without device binding is honour-system
enforcement.** One purchased license file, forwarded over WhatsApp or Telegram, activates
on unlimited phones — and among a customer base of farmers who know each other and
already share things that way, that is the expected outcome, not the adversarial edge
case. Any option that leaves the payload as it stands is choosing a speed bump and should
be described as one.

## Options

### A — Ship v1 unlocked

Sell the APK directly and rely on the sales channel: the customer pays, then receives the
file. Zero engineering cost — this is the current state of the code, verified above.
Revenue rests on the sales relationship rather than on the software. Defensible for a
first release to a small, known customer base, where the seller hands over the APK
personally and would notice a farm using it without paying. The licensing code stays in
the repo for v1.1.

Cost: nothing technical. The risk is redistribution, which no v1 option actually
prevents (see the honest framing under C).

### B — Bind to the device, then enforce

Add an installation identifier to `LicensePayload`, generate a stable per-install id,
compare it in `verifyLicense`, embed a public verification key, route the activation
screen, and build the issuer into an admin tool outside the app.

Cost, in full:

- **A license format change.** Adding a signed field invalidates every license already
  issued under the current format. (Today that set is empty, which makes now the cheapest
  possible moment — but it also means the deadline is "before the first sale", not
  "before v1.1".) `formatVersion` is emitted but never validated
  (`license_models.dart:43,55-67`), so version-gated acceptance has to be built too.
- **A real key ceremony.** Generating the Ed25519 signing key, storing it somewhere that
  is neither a developer laptop nor this repository, backing it up, and defining what
  happens if it is lost — losing it means no new licenses can ever be issued for the
  installed base.
- **A support process.** Transfers and re-installs stop being code and become a human
  workflow: someone must receive a farmer's request, verify the purchase, and issue a
  transfer token. The transfer verification code exists
  (`license_verifier.dart:65-90`); the people and process behind it do not.
- **The factory-reset farmer.** A farmer who resets their phone, or whose phone dies,
  loses the installation id and is locked out of software they paid for. That is a
  support ticket answered by a human, on a product with no visible support
  infrastructure.
- **The Android installation id is itself an unsolved problem.** It must survive app
  updates but not require extra permissions, and must not be a hardware identifier
  (`ANDROID_ID` changes on factory reset and is per-signing-key; hardware ids need
  permissions Google Play restricts and that a direct-APK product should not ask a farmer
  to grant). Whatever is chosen will be either resettable — so bypassable by a
  reinstall — or invasive.

This is the only option that actually enforces anything, and it is several weeks of work
plus an ongoing human process, for a product that currently has neither a server nor a
support desk.

### C — Enforce without binding

Wire activation exactly as the code stands: embed a public key, route the activation
screen, require a valid signed license to reach the app. Any valid signed license unlocks
any device.

Cost: near-zero engineering — the verifier, repository and screen already exist and are
tested; what is missing is a key and a route. It stops a user who has no license file at
all. It does not stop a shared file, and cannot, for the reasons above.

Honest framing: **a speed bump, not a lock.** Choosing C means accepting that the gate's
value is friction and signalling ("this is paid software"), not enforcement — while
paying the full support cost of a gate, because a farmer with a corrupted license file or
a new phone is now locked out of a working app. C buys the *liabilities* of enforcement
without its benefit.

### D — Defer licensing to v1.1 explicitly

Functionally identical to A — ship unlocked — but written down as a decision rather than
left as an accident of incomplete wiring. The licensing code is kept (not deleted), the
gap is documented, and the decision is revisited on a named trigger agreed with the
product owner, for example "when unit sales exceed N" or "before the second distribution
channel opens".

Cost: this document, plus a note in the release checklist recording that v1 ships
unlocked deliberately so it is not mistaken for an oversight during release review.

## Recommendation: D

**Ship v1 unlocked, deliberately and in writing, and revisit on a named trigger.**

The reasoning, grounded in what the repository shows:

1. **There is no infrastructure to enforce against.** No server, no network client, no
   analytics, no support tooling appears anywhere in this codebase. Offline enforcement
   without device binding is honour-system enforcement, and device binding (B) requires a
   human transfer/recovery process that does not exist and is not budgeted in v1.

2. **C is the worst trade available.** It costs almost nothing to build and stops almost
   nothing, while introducing the one genuinely bad outcome: a paying farmer locked out
   of a working app by a lost file or a new phone, with no support desk to call. Taking
   on a gate's support burden without its enforcement is strictly worse than no gate.

3. **The customer base makes A/D reasonable.** A direct-APK product for Iranian
   smallholder broiler farmers is sold hand-to-hand into a small, known group. The sales
   relationship is the real enforcement mechanism at this scale, and it is the mechanism
   that already exists.

4. **D over A purely for honesty and reviewability.** The states are identical in the
   binary; the difference is that D leaves a record, so the next person to read
   `lib/core/licensing/` does not mistake dead code for a bug, and release review does
   not mistake an unlocked build for a regression.

5. **Deferring costs less than it appears — but the window is real.** Today no license
   has been issued, so the format is free to change. If licenses ever ship under the
   current payload, moving to B invalidates them. So the trigger must fire *before the
   first license is issued*, not before the first enforcement is desired. If the product
   owner intends licensing at all, self-issued device binding (B) is one destination but not
   the only one (see open question 6), and this decision is about sequencing and which path,
   not about abandoning enforcement.

What D commits us to, concretely: keep `lib/core/licensing/` (do not delete it), move the
issuer out of `lib/` so signing code cannot reach a build even by accident, record in the
release checklist that v1 ships unlocked by decision (pending the product-owner
sign-off noted in the Status line above; this branch adds only the issuer-move note), and
agree the revisit trigger with the product owner before release.

This is a recommendation, not a decision made on the product owner's behalf. The revenue
question is theirs.

## Open questions for the product owner

1. **What happens when a paying farmer replaces their phone?** Spec §8
   (`spec:406-413`) describes a transfer and recovery flow — old phone generates a
   transfer request, support issues a recovery code subject to purchase verification.
   That is a human process with an owner, a response time and a way to verify a purchase.
   Who does it, and how do they check that a purchase happened? Under D this stays
   hypothetical; under B it must exist on day one.

2. **Is a locked-out farmer's data still exportable?** `CLAUDE.md` requires that "a
   license failure must never block or delete farm data". Any gate design must keep
   backup export reachable from behind the gate, or a farmer who loses a license loses
   access to months of their own records. This constrains B and C specifically: the
   activation screen must offer a data-export path, which it does not today
   (`license_activation_screen.dart:34-77`).

3. **Who holds the signing key, and where?** Not a v1 question under D, but the answer
   determines whether B is even viable. A single key on one laptop is a single point of
   total failure: lose it and no license can ever be issued again for the installed base;
   leak it and anyone can mint licenses. Storage, backup, and successor need naming before
   a key is generated.

4. **What is the revisit trigger?** D requires a named, checkable condition — a unit-sales
   number, a second distribution channel, or a date. Without one, "defer to v1.1" decays
   into "never".

5. **Is redistribution actually the risk the owner believes it is?** If the expected
   customer base is small and known, the answer may make B permanently unnecessary. Worth
   settling before spending weeks on it.

6. **If licensing is wanted in v1.1, self-issued or delegated to the store?** Option B builds
   and runs the whole issuing/verification/transfer stack in-house. The alternative is to
   delegate enforcement to the distribution channel — an Iranian storefront such as Cafe
   Bazaar or Myket, whose in-app purchase and licensing APIs keep the purchase record
   server-side. That removes the key ceremony, the self-built transfer/recovery process, the
   factory-reset lockout, and the installation-id problem entirely; its cost is giving up
   direct-APK distribution, which is itself a product decision this document exists to
   surface. Worth settling before any engineering on B begins.

## Note: `canonicalJson` is fragile

`LicensePayload.canonicalJson` (`lib/core/licensing/license_models.dart:53`) is:

```dart
String get canonicalJson => jsonEncode(toJson());
```

`TransferPayload.canonicalJson` (`license_models.dart:122`) is the same. This is what gets
signed (`license_issuer.dart:12,23`) and what gets verified
(`license_verifier.dart:52,79`).

`jsonEncode` preserves the map's iteration order, which for a Dart literal map is
insertion order. That is stable and deterministic *within this codebase, in this
language* — signatures verify today and will keep verifying, which is why the tests pass.
But "canonical" here means "whatever order this Dart literal happens to be written in",
not a specified canonicalisation.

Two ways that breaks:

- **A non-Dart issuer.** Spec §8 (`spec:399,414`) anticipates a "separate sales/admin
  workflow" and "a small license administration service". If that is ever written in
  Python, Go, or JavaScript, its JSON serialiser will order keys differently (many sort
  them; Dart does not), producing different bytes for the same logical payload — and
  every signature it issues will fail verification, with no clue as to why.
- **Reordering the literal.** Any refactor that reorders the fields in `toJson`
  (`license_models.dart:42-51`) silently invalidates every previously issued signature.
  Nothing in the code or tests warns about this — the map literal reads like formatting,
  not like a wire format.

If licensing is ever activated, canonicalisation must be specified explicitly before the
first license is signed: sorted keys, no insignificant whitespace, a fixed number and
date encoding, documented as a format and tested against a fixed byte-level vector rather
than a round-trip through the same code that produced it. `formatVersion`
(`license_models.dart:43`) should be validated on read at the same time — it is currently
signed and then ignored (`license_models.dart:55-67`).

## Verification of this document's claims

All `file:line` references above were confirmed by inspection on 2026-09-09 against branch
`advisor/017-licensing-decision-spike`. A repository-wide scan for key material — `.pem`,
`.key`, `.jks`, `.keystore`, `.p12`, `.pfx`, `.asc`, SSH private keys, and
`BEGIN ... PRIVATE KEY` / `BEGIN PUBLIC KEY` markers across all tracked files — returned
nothing. No private key, test key, or embedded public key exists anywhere in the
repository; test keypairs are generated at runtime and never persisted.

## Decision update (2026-12-09): Option B adopted

The product owner chose **Option B** over the original v1 deferral recommendation (**Option D**), using an internal Ed25519 signing workflow and `FlutterSecureKeyStore`-persisted UUID v4 `installationId` for direct-APK distribution:

1. **Wire format (`formatVersion: 2`):** `LicensePayload` adds `installationId`; `canonicalJsonEncode` sorts map keys recursively with no whitespace and UTC `.000Z`/`.sssZ` ISO-8601 dates (`DateTime.toUtc().toIso8601String()`).
2. **Phone replacement / recovery (Open Question 1):** In v1, the old phone is not required to generate a deactivation token; the farmer sends their customer reference and the new phone's displayed `installationId` to support, who issues a `SignedTransferToken` via `tool/license_cli.dart transfer`. Reinstalls or `SecureKeyStore` wipes are handled by the same transfer workflow.
3. **Data export behind the gate (Open Question 2):** On existing installs (`hasProfile == true`), `LockScreen`/`SetNewPinScreen` runs before `LicenseActivationScreen`, and `LicenseActivationScreen` exposes `BackupScreen` so farm data remains exportable regardless of license status.
4. **Signing key custody (Open Question 3):** The Ed25519 signing seed is generated and held solely by the product owner outside the repository; only the 32-byte public verification key is embedded in builds (`POULTRY_LICENSE_PUBLIC_KEY`).
