# Context: due-dates

## Verified Commands
| Purpose | Command | Proof (trimmed output) | Checked at commit |
|---|---|---|---|
| test | `npm test` | `Tests: 14 passed, 14 total` | abc1234 |
| typecheck | `npx tsc --noEmit` | `(no output, exit 0)` | abc1234 |

## Code Map
- Graph built from commit: abc1234
- Areas this spec touches: "Todo API" community; god node `src/todo/service.ts::TodoService`

## Glossary and ADRs
- Terms: Todo, overdue (due date before today).
- ADR 0002: dates are stored as ISO strings.

## No-touch Zones
- `src/generated/`, the API contract types in `src/contracts/`.

## Comprehension Memo
- Todos are listed by `src/todo/service.ts::TodoService::list`, sorted by creation time.
