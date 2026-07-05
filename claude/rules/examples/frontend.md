---
description: Rules for frontend source files
paths:
  - "src/components/**"
  - "src/pages/**"
---

# Frontend rules

- Components: functional + hooks; follow the existing folder's naming pattern.
- Validate at trust boundaries (form inputs, URL params); native inputs over picker libs.
- After changes: `npm run lint && npm test -- --filter <component>` and exercise the
  page once in the running app.
- Never edit files under `src/generated/` — regenerate with `npm run codegen`.
