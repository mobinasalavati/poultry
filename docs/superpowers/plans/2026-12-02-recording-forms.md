# Recording Forms Visual Alignment

Extend the already approved compact green/mint/white design to daily logs and expense/income entry. The user explicitly requested matching the existing screens; keep the established 16 body / 14 label / 18 title sizes and 52-pixel primary action.

- [x] Reuse a compact green entry header with icon and date; finance retains its date picker.
- [x] Daily entry retains primary/optional groups and mortality controls. Finance uses direction selection followed by separate transaction and payment cards, with recent entries below.
- [x] Share a white pinned save surface, including current error/busy/edit-cancel states and keyboard clearance.
- [x] Preserve field order, unit conversion, validation, initial direction, import, editing and persistence. No schema or controller changes.
- [x] Run only the two form test files and affected keyboard/navigation checks, render the forms using the existing optional preview helper, run analysis/format checks, then build and update the phone using the previously authorized data-preserving method.

Execute inline without subagents, new dependencies or a browser companion. Preserve the existing untracked AGENTS.md.

## Verification

45 focused tests passed across the daily form, finance form and shell, including large-text keyboard/save behavior, initial direction, date picking, retry, busy guards, import, editing and currency conversion. Flutter analysis found no issues; format and diff checks passed. Optional widget renders daily-entry.png, finance-expense.png and finance-income.png were inspected under ignored build/ui-preview/. No full suite was run.

Fresh debug APK built successfully. Push installation with adb install --no-streaming -r succeeded on the connected A55, preserving existing app data; app launch was requested. Authentication was not bypassed and no PIN was requested. Authenticated device review of the forms remains for the user.
