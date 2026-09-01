# Inertia.js v3 Migration Notes (from v2)

Quick reference for upgrading `@inertiajs/*` 2.x → 3.x in an Inertia Rails app,
and for recognizing stale v2 patterns in existing code or your own suggestions.

## Breaking changes

| Change | What to do |
|---|---|
| **axios removed** — built-in XHR client | Delete axios interceptors/imports tied to Inertia; global request behavior moves to Inertia event listeners. axios as an app dependency for OTHER purposes still works, but Inertia no longer uses or ships it |
| **ESM-only packages** | Bundler must resolve ESM (Vite does); no `require()` |
| **React 19+ / Vue 3.5+ / Svelte 5+ required** | Upgrade framework first |
| **Event renames**: `invalid` → `httpException`, `exception` → `networkError` | Update `router.on(...)` listeners and `<Head>`-level handlers |
| **`router.cancel()` patterns** → `router.cancelAll()` cancels all in-flight visits | Per-visit cancel via the visit's own callback still exists |
| **Flash is stripped from history state** by design | Don't rely on flash surviving back/forward navigation; flash is per-response |

## New in v3 (use instead of v2 workarounds)

| v2 workaround | v3 replacement |
|---|---|
| `useState` shadow + manual rollback for optimistic UI | `optimistic: (props) => patch` option on `router.*` / `useForm` / `<Form>` |
| Raw `fetch` for non-navigating requests | `useHttp` (form-state + `response`, throws `HttpError` on 422) |
| `setInterval` + `router.reload` | `usePoll(ms, reloadOptions)` |
| Prop-drilling layout state | `setLayoutProps` / `resetLayoutProps` |
| Spinner-only deferred failures | `InertiaRails.defer(rescue: true)` + `<Deferred rescue={...}>` |
| Manual progress-delay UX | `{ instant: true }` visit option (render cached page while request is in flight) |

## Rails-side reminders

- `inertia_rails` gem versions: cached props (`InertiaRails.cache`) need 3.21+,
  `defer(rescue:)` needs 3.21.2+.
