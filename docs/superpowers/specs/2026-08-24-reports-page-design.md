# Combined Reports Page Design

## Goal
Provide a clearly accessible Reports page alongside the dashboard, combining flock-performance and financial summaries from the existing local database.

## Navigation
The app will use persistent bottom navigation with two destinations:

- `داشبورد`: the existing dashboard.
- `گزارش‌ها`: the new Reports page.

The dashboard remains the initial destination. Existing quick actions and account/settings access remain unchanged.

## Report content
For the active flock, the Reports page displays:

- Flock name.
- Initial bird count.
- Current live birds.
- Cumulative mortality.
- Number of daily records.
- Total feed recorded.
- Total water recorded.
- Financial income total.
- Financial expense total.
- Financial profit/loss.

The page uses the existing dashboard and repository data sources. No new third-party packages, remote services, exports, or charts are added in this iteration.

## Empty and loading states
- If no active flock exists, show a clear message explaining that a flock must be created before reports are available.
- If an active flock exists but has no daily or financial records, show the available flock totals and explicit empty messages for those sections.
- Show a loading indicator while report data is being loaded and a user-readable error state if loading fails.

## Architecture
Add a report-specific controller/model boundary rather than making the presentation layer query Drift directly. Reuse the existing flock, daily-log, and finance repositories. The app shell owns the selected bottom-navigation index and supplies the existing dashboard and report screens with their controllers.

## Testing
Add widget tests for:

- Bottom navigation exposes both dashboard and reports.
- Selecting reports renders the report page.
- A populated report displays flock, daily-log, and financial values.
- The no-active-flock state is clear and non-blank.

Existing full tests and analyzer must continue to pass.
