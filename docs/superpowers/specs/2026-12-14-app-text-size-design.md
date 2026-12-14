# App text size

The user selected an in-app text size preference rather than font-family selection.
Add a Persian section in Settings with small (0.9), normal (1.0, default), and
large (1.2) options and a short preview. Apply the chosen scale above the Navigator
so screens, dialogs, and input fields update immediately while system font scaling
remains ignored. Keep RTL and other MediaQuery metrics intact.

Persist this device-level preference through the existing SecureKeyStore platform
adapter with a dedicated key. It contains no farm data and requires no database
schema or backup changes. Missing, invalid, or unreadable values use normal size.
Report save failures in Persian and retain the previous selection.

Keep the size enum and storage adapter separate from the Flutter settings scope.
The app owns the scope and Settings consumes its current value and save callback.
Verify storage round trips, defaults and failures, immediate propagation, screen
selection and preview, and independence from changing system font scales. Run only
the affected app/settings tests and focused analysis.
