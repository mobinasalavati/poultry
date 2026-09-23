# Reports Chart Variety Roadmap

> phased-delivery: stage=roadmap source_spec=docs/superpowers/specs/2026-09-23-reports-chart-variety-design.md

### Phase 1 — Design-system foundation for charts
Add the shared `ChartBlock` caption component and the new categorical color tokens to the app's design system, so every chart added later has a consistent title/chart/description shell and an approved, contrast-checked color palette to draw from.

### Phase 2 — Chart data layer
Extend the report data model and pure bucketing/aggregation functions — mortality-trend bucketing, category-slice capping, and exposing period-scoped daily logs on `ReportState` — so both the on-screen charts and the PDF export can share one source of computed chart data.

### Phase 3 — Reports screen chart integration
Wire the new mortality trend line chart and expense-by-category pie chart into the Reports screen alongside the existing finance trend chart, each presented through `ChartBlock` with its caption and empty-state handling.

### Phase 4 — PDF export chart rendering
Extend the headless PDF export service to render all three charts as native vector graphics using the same shared chart data, replacing the prior text/tables-only export.

### Phase 5 — Verification and polish
Round out test coverage across the new data functions, components, screen behavior, and PDF output, and confirm the full test suite and static analysis pass end to end.
