# Broiler Farm App — Product and Technical Design

**Date:** 2026-08-11  
**Status:** Design approved in conversation; awaiting written-spec review before implementation planning

## 1. Product scope and decisions

The first release is a paid, Persian-only, Android-first mobile application for small and medium-scale broiler farmers in Iran. It is designed for use in poultry houses with poor connectivity, outdoor brightness, and gloves or dirty hands.

### Confirmed constraints

- Broiler workflow only; layer/egg production is deferred.
- One active flock at a time; completed flock history is retained.
- One primary user per device; multi-user access is deferred.
- Android phone first; an iPhone client is planned later.
- Persian-only interface with right-to-left layout.
- Iran-first localization with Jalali date display and farmer-selectable تومان/ریال display.
- Fully local farm data; no cloud storage, cloud account, or synchronization in v1.
- Local account protected by a PIN, with optional biometric unlock and PIN fallback.
- Encrypted, password-protected local backup and restore.
- Local notifications for important health, medication, and financial reminders while the app is closed.
- Paid direct APK distribution through the product website or sales channel.
- Transferable device license; daily app use remains offline after activation.
- Voice input, cloud backup, multiple active flocks, layers, and iPhone support are future work.

## 2. MVP definition — MoSCoW

### Must-have — v1.0

#### Account and security

- Create a local farmer profile on the device.
- Set and change a local PIN.
- Offer optional fingerprint/face unlock with PIN fallback.
- Encrypt the local database at rest.
- Protect encryption keys with Android Keystore-backed secure storage.
- Use a separate password for exported backup files.
- Keep license state separate from farm records; license failure must never delete farm data.

#### Flock management

- Create one active broiler flock with name/identifier, arrival date, initial bird count, and optional house/breed notes.
- Prevent creation of a second active flock.
- Complete, cancel, or archive a flock while retaining its history.
- View completed flock summaries.
- Record optional closeout information needed for final profitability and FCR, including sold birds, sold kilograms, and total live-weight gain where available.

#### Daily flock logging

- Record daily mortality, feed consumed, water consumed, temperature, and optional notes.
- Keep one log per flock per date; allow editing a prior day while retaining edit timestamps.
- Validate impossible values, including mortality exceeding remaining birds.
- Calculate live birds, cumulative mortality, flock age, feed per live bird, and FCR only when sufficient weight data exists.

#### Financial bookkeeping

- Record expenses for chicks, feed, vaccines/medication, labor, utilities, transport, and other costs.
- Record broiler income.
- Track cash, check, and credit payment status, due dates, paid dates, and notes.
- Calculate total cost, total income, profit/loss, cost per kilogram, and cost per bird when the required sales data exists.
- Store monetary values as integers in canonical ریال and render in the farmer-selected تومان or ریال unit.

#### Scheduling and reminders

- Generate vaccination and medication schedule items from flock arrival date and a selected default template.
- Allow schedule items to be edited, completed, skipped, or marked overdue.
- Support payment and custom reminder items.
- Schedule local notifications for important health, medication, check/credit, and overdue actions.
- Continue showing reminders in-app if Android notification or exact-alarm permissions are unavailable.

#### Backup and restore

- Export a versioned, platform-neutral encrypted backup package through Android’s file/share picker.
- Protect exports with a separate backup password; never store that password in the database.
- Validate, decrypt, and stage imports before changing current data.
- Show an import summary and require explicit confirmation.
- Replace current local data after confirmation in v1; leave current data untouched if validation fails.
- Preserve farm profile, settings, flock history, daily logs, finances, schedules, and relevant metadata.

### Should-have — v1.x

- PDF/CSV reports.
- Feed inventory and stock warnings.
- Detailed sale batches and buyer records.
- Configurable vaccination templates.
- Charts for mortality, feed use, cost, and profit.
- Backup reminders.
- Additional historical comparisons across completed flocks.

### Could-have — later

- Multiple active flocks or houses.
- Layer and egg-production workflows.
- Multi-user farm access.
- Persian voice input.
- Receipt or medicine-label photos.
- Bluetooth scales or farm sensors.
- Optional cloud backup or synchronization.
- iPhone application using the same domain model and backup format.

### Won’t-have for v1

- Cloud storage, server farm records, or cloud sync queues.
- Multi-user permissions.
- Layer-specific features.
- Web dashboard.
- Marketplace or feed purchasing.
- Automated disease diagnosis.
- Complex regulatory accounting.

The scope prioritizes the daily flock record and bookkeeping loop. Cloud sync, multiple users, and multiple active flocks are intentionally deferred because they introduce identity, permission, and conflict complexity before the core workflow is validated. Voice and sensor features require field testing with Persian language, farm noise, and hardware variability.

## 3. Technical architecture

### Recommended stack

Use Flutter for the application, Riverpod for feature state, Drift for typed SQLite access, and platform services behind explicit abstractions.

- **Frontend:** Flutter, Android-first, with Persian RTL and accessible large-touch components.
- **State/application services:** Feature-scoped controllers/providers and domain use cases.
- **Local database:** Drift over encrypted SQLite. The implementation plan must verify a maintained SQLCipher-compatible adapter and its Android/iOS portability before selecting the exact package.
- **Secure storage:** Android Keystore-backed storage in v1; the same abstraction maps to iOS Keychain later.
- **Authentication:** PIN hashing and biometric authentication through platform APIs.
- **Notifications:** A maintained Flutter local-notification integration with timezone handling, reboot rescheduling, and Android permission support.
- **Dates and localization:** Stable machine dates internally; Jalali rendering, Persian numerals, RTL layout, and Persian fonts in the UI.
- **Backup:** A domain-level, versioned encrypted package rather than copying raw SQLite files as the public format.

### Layer boundaries

```text
Persian RTL widgets
    ↓
Feature controllers and application services
    ↓
Domain models, validators, and calculation use cases
    ↓
Repository interfaces
    ↓
Drift repositories and encrypted SQLite
    ↓
Android platform adapters
```

Feature modules are onboarding/authentication, flock, daily records, finance, schedules, backup, licensing, and settings. Each module should expose use cases rather than allowing widgets to issue raw database queries.

The app has no farm-data backend in v1. A small external license administration workflow may issue signed licenses and transfer/recovery codes, but it must not store or synchronize farm records.

## 4. Local database architecture

The device contains one encrypted SQLite database. Important records are retained rather than destructively deleted.

### Primary tables

#### `app_profile`

Singleton local profile and settings:

- `id` UUID
- `display_name`
- `currency_unit` (`toman` or `rial`)
- `locale` (initially `fa`)
- `biometric_enabled`
- `created_at`, `updated_at`
- `schema_version`

PIN hashes, salts, database keys, backup passwords, and raw license secrets do not belong in this table; they are held by secure platform storage or the license subsystem.

#### `flocks`

- `id` UUID
- `name`
- `arrival_date`
- `initial_bird_count`
- `status` (`active`, `completed`, `cancelled`)
- `house_note`, `breed_note`
- `created_at`, `updated_at`, `completed_at`

An application invariant and database transaction enforce at most one active flock.

#### `flock_closeouts`

Optional final measurements used for final metrics:

- `id` UUID
- `flock_id` unique foreign key
- `sold_birds`
- `sold_kg`
- `live_weight_gain_kg`
- `sale_date`
- `notes`
- `created_at`, `updated_at`

#### `daily_flock_logs`

- `id` UUID
- `flock_id` foreign key
- `log_date`
- `mortality_count`
- `feed_quantity`, `feed_unit`
- `water_quantity`, `water_unit`
- `temperature`, `temperature_unit`
- `notes`
- `created_at`, `updated_at`, `last_edited_at`

Unique key: `(flock_id, log_date)`.

#### `financial_entries`

- `id` UUID
- `flock_id` nullable foreign key for general farm expenses
- `entry_type` (`expense` or `income`)
- `category`
- `amount_rial` integer
- `entry_date`
- `description`, `counterparty`
- `created_at`, `updated_at`

The stored amount is always canonical ریال. The display unit is a presentation setting; `currency_unit_at_entry` may be retained as display/audit metadata but never changes the canonical amount.

#### `payments`

- `id` UUID
- `financial_entry_id` unique foreign key
- `method` (`cash`, `check`, `credit`)
- `status` (`pending`, `partially_paid`, `paid`, `overdue`)
- `due_date`, `paid_date`
- `reference_note`
- `created_at`, `updated_at`

#### `schedule_items`

- `id` UUID
- `flock_id` nullable foreign key for payment/custom items
- `type` (`vaccination`, `medication`, `payment`, `custom`)
- `title`
- `scheduled_date`, `scheduled_time`
- `status` (`upcoming`, `completed`, `skipped`, `overdue`)
- `source_template`, `notes`
- `created_at`, `updated_at`

#### `notification_records`

- `id` UUID
- `schedule_item_id` foreign key
- `platform_notification_id`
- `scheduled_for`
- `delivered_at`, `cancelled_at`
- `created_at`, `updated_at`

This allows safe rescheduling and cancellation without treating an OS notification identifier as the business record.

#### `backup_records`

- `id` UUID
- `backup_format_version`
- `file_identifier`
- `result` (`success` or `failed`)
- `created_at`, `exported_at`, `imported_at`

Do not store backup passwords or encryption keys.

### Relationships and portability

- One flock has many daily logs, financial entries, and schedule items.
- One financial entry has at most one payment record.
- One flock has at most one closeout record.
- One schedule item can have many notification records across rescheduling cycles.
- Completed flock records remain available for comparison and audit.

Each mutable business record has an on-device UUID, `created_at`, and `updated_at`. These support backup portability, auditability, and a future iPhone or cloud migration; they are not a v1 server conflict-resolution system. There is no sync queue because there is no concurrent server or multi-device editing.

## 5. Backup and restore

The public backup format must be independent of SQLite’s internal file layout and portable to a future iPhone client.

### Export

1. Briefly pause writes and create a consistent snapshot.
2. Serialize a versioned package containing profile, settings, flock history, logs, finances, schedules, and metadata.
3. Derive an encryption key from the separate backup password using a password-based key derivation function.
4. Encrypt with authenticated encryption and include a format version and integrity metadata.
5. Write via the Android system file/share picker.
6. Warn that shared copies are outside the app’s control.

### Import

1. Select a candidate file.
2. Decrypt and authenticate in a temporary area.
3. Validate format version, required fields, UUIDs, relationships, dates, monetary values, and the one-active-flock invariant.
4. Show a Persian summary of the backup and target replacement behavior.
5. Require backup password and current app PIN confirmation.
6. Replace current data in a transaction only after validation succeeds.
7. Rebuild derived state and reschedule notifications.
8. Leave current data untouched on any failure.

## 6. Calculations and business rules

### Live birds

```text
live_birds = initial_bird_count - sum(mortality_count through selected date)
```

A mortality entry that makes live birds negative is rejected.

### Feed and FCR

The app displays feed per live bird during the cycle. True FCR is calculated only when the farmer provides valid live-weight gain:

```text
FCR = total_feed_consumed / total_live_weight_gain
```

Without valid weight data, the app displays a clear Persian insufficient-data state rather than inventing FCR. At flock closeout, optional sold kilograms and live-weight gain can support final FCR and cost-per-kilogram calculations.

### Profitability

```text
profit = total_income - total_expenses
cost_per_kg = total_expenses / sold_kg
cost_per_bird = total_expenses / sold_birds
```

If the denominator is missing or zero, show `اطلاعات کافی نیست` rather than zero.

### Currency

Store all monetary amounts as integer ریال. Render either:

```text
display_rial = amount_rial
display_toman = amount_rial / 10
```

The selected unit must be visible beside every money input and output to avoid tenfold entry errors.

## 7. UI/UX and daily workflow

### Navigation

Use a simple Persian RTL shell with four primary areas:

1. **داشبورد** — flock status and urgent actions.
2. **ثبت روزانه** — today’s mortality, feed, water, and temperature.
3. **مالی** — expenses, income, payments, and profitability.
4. **گله و برنامه‌ها** — flock history, schedules, reminders, and settings.

The dashboard prioritizes active flock age, live birds, today’s logging status, quick actions, upcoming reminders, overdue payments, and backup status.

### First run

1. Create local profile.
2. Set PIN.
3. Optionally enable biometrics.
4. Choose تومان or ریال.
5. Create first flock with arrival date and initial bird count.
6. Review generated health schedule.
7. Land on dashboard.
8. Complete paid-license activation through the signed license flow when required.

Core farm use never requires internet after activation.

### Daily logging

1. Unlock with biometric or PIN.
2. Tap prominent `ثبت امروز`.
3. Review Persian date and flock age.
4. Enter mortality with a numeric keypad or large stepper.
5. Enter feed, water, and temperature.
6. Add an optional short note.
7. Review remaining birds, feed per bird, cumulative mortality, and FCR availability.
8. Tap large `ذخیره`.
9. Show immediate local-save confirmation.

Draft input is autosaved locally so interruptions do not lose work. Saving never depends on a network.

### Glove-friendly rules

- Primary targets are approximately 56–64 dp or larger.
- Use high contrast and strong hierarchy for outdoor visibility.
- Use one metric per card and avoid dense tables.
- Prefer steppers, presets, recent values, and numeric keypads.
- Do not require swipe-only, drag, long-press, or tiny-icon interactions.
- Use icon plus Persian text for critical actions.
- Preserve usability under device font scaling.
- Confirm destructive actions.
- Show clear Persian success and error feedback.

### Scheduling and notifications

When a flock is created, the app generates default health schedule items. The farmer reviews, edits, completes, skips, or adds items. Notifications are scheduled locally and rescheduled/cancelled when items change. Notification permission and exact-alarm limitations are explained in context; in-app reminders remain available regardless.

## 8. Paid distribution and licensing

The app is paid from launch, with no free tier, advertising, or v1 subscription. The complete v1 feature set is unlocked by a paid license.

### Signed offline-verifiable license

- A separate sales/admin workflow generates signed licenses.
- The license includes a license ID, entitlement, customer reference, activation allowance/device binding, and issue metadata.
- The app embeds only a public verification key.
- The private signing key never ships in the APK.
- The app verifies activation locally and can operate offline after activation.
- License state is stored securely and separately from farm data.

### Transferable license

- The old phone can generate a transfer request or deactivation token.
- The farmer receives a transfer/recovery code through the sales/support process.
- The new phone verifies the license and transfer code locally.
- The farmer restores the encrypted backup and activates the replacement phone.
- Support can issue a recovery flow if the old phone is lost or damaged, subject to purchase verification.

This requires a small license administration service or operator workflow for license issuance and transfers, but it does not turn farm data into cloud data. The iPhone release can reuse the license concepts with platform-specific secure storage and activation handling.

## 9. Error handling and security

- Store PINs as salted, slow password hashes, never plaintext.
- Generate database keys randomly and wrap them with Android Keystore-backed storage.
- Use biometrics only as a secure platform unlock path; do not derive database keys from biometrics.
- Use separate password-derived authenticated encryption for backups.
- Never log PINs, backup passwords, raw keys, or sensitive financial values.
- Preserve drafts after recoverable database errors.
- Do not block data saves when notification scheduling fails; show the reminder in-app.
- Reject wrong PINs and backup passwords without revealing partial decryption state.
- Use transactions for daily saves, flock state changes, and restore.
- Keep current data untouched if backup validation or restore fails.
- Warn that exported backup files may be copied outside app control.

## 10. Testing and rollout

### Tests

#### Domain unit tests

- Live-bird and mortality calculations.
- Validation boundaries.
- FCR with valid, missing, zero, and invalid weight.
- Profit and cost-per-unit edge cases.
- Rial/Toman conversion.
- One-active-flock invariant.
- Schedule generation from arrival date.

#### Database and backup tests

- Schema migrations.
- Unique flock/date daily logs.
- Transaction rollback.
- Serialization round trip.
- Wrong-password, corrupt-file, unsupported-version, and invalid-relationship rejection.
- Restore leaves current data unchanged on failure.

#### Widget tests

- Persian RTL layout.
- Touch target sizes.
- Daily logging flow.
- Persian validation messages.
- Currency selection and display.
- Insufficient-data states.

#### Android integration and field tests

- PIN and biometric fallback.
- Notification permission denial and rescheduling.
- Reboot behavior where testable.
- File-picker export/import.
- Signed license activation, offline relaunch, transfer, and recovery.
- Low-end Android performance.
- Glove use, outdoor brightness, one-handed operation, app interruption, Persian numerals, and Jalali dates.
- Backup restore on at least two Android phones.

### Rollout phases

1. **Foundation:** Flutter shell, Persian RTL design system, secure profile, encrypted database, backup format, licensing verification, and calculation tests.
2. **Core flock:** Create/complete flock, daily log, dashboard, flock summaries, and optional-weight FCR.
3. **Finance and schedules:** Expenses, income, checks/credit, profitability, health templates, and notifications.
4. **Hardening:** Restore, permissions, notification edge cases, low-end devices, field usability, Persian copy, and recovery documentation.
5. **v1.x:** Reports, inventory, charts, templates, and feedback-driven improvements.

### v1 success criteria

A farmer can set up without internet, create a flock in under five minutes, record a daily log in under one minute, record financial obligations quickly, understand cost/profit and insufficient-data states, receive local reminders, export and restore a backup on a second Android device, and use the main workflow comfortably with gloves and outdoor lighting.
