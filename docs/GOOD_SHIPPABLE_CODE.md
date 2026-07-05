# Good Shippable Code

Canonical checklist: `skills/good-shippable-code/SKILL.md`; reporting/shipping gates:
`prompts/shared/VERIFICATION_AND_SHIPPING_CONTRACT.md`.

The definition in one line: the smallest coherent diff that solves the actual
acceptance criteria, fits the project's architecture and style, handles its trust
boundaries, passes the project's own gates (tests/lint/typecheck/build), leaks no
secrets, breaks no public API silently, updates docs when behavior changes — and is
proven with exact commands and captured output, not confidence.

Ponytail interplay: "minimal" governs diff size, never safety. A shortcut with a known
ceiling gets a `ponytail:` comment naming the ceiling and upgrade path; a shortcut that
removes validation/error-handling/tests is a defect, not laziness.
