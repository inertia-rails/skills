# CLAUDE.md Template Blocks

Assemble these blocks based on the **final** stack (detected + installed).

## Header (always)

```markdown
## Inertia Rails Stack

- **Frontend**: [React/Vue 3/Svelte] with @inertiajs/[react|vue3|svelte] [version]
```

## Serialization (pick ONE)

**alba-inertia:**
```markdown
- **Serialization**: alba-inertia convention-based rendering. Set instance variables — `Alba::Inertia::Controller` auto-detects resources. Do NOT use `render inertia: { ... }` directly. This overrides render patterns from other Inertia skills.
- **Shared props**: `SharedPropsResource` via `inertia_share { SharedPropsResource.new(self).to_inertia }`, NOT raw `inertia_share` with `as_json`.
- **Types**: Typelizer auto-generates TypeScript from Alba resources. Do NOT manually edit generated files.
```

**alba + typelizer (no alba-inertia):**
```markdown
- **Serialization**: Alba resources with Typelizer. Use `render inertia: { key: ResourceClass.new(data) }`.
- **Types**: Typelizer auto-generates TypeScript from Alba resources. Do NOT manually edit generated files.
```

**Neither:**
```markdown
- **Serialization**: `render inertia: { key: value }` with `as_json`. The `alba-inertia` skill does NOT apply — ignore it.
```

## UI (pick ONE per framework)

**React + shadcn/ui:**
```markdown
- **UI**: shadcn/ui adapted for Inertia. NEVER react-hook-form, zod, FormField, FormItem, or FormMessage — use Inertia `<Form>` with plain shadcn inputs.
```

**Vue + shadcn-vue:**
```markdown
- **UI**: shadcn-vue adapted for Inertia. Use Inertia `<Form>` with plain shadcn-vue inputs via `#default` scoped slot.
```

**Svelte + shadcn-svelte:**
```markdown
- **UI**: shadcn-svelte (bits-ui) adapted for Inertia. Use Inertia `<Form>` with plain shadcn-svelte inputs via `{#snippet}` syntax.
```

**Not present:**
```markdown
- **UI**: Custom components. The shadcn skills do NOT apply — ignore them.
```

## Pagination (if applicable)

**Pagy:** `- **Pagination**: Pagy. Use pagy helper in controllers, pass pagy_metadata as prop.`

**Kaminari:** `- **Pagination**: Kaminari. Use .page(params[:page]).per(25) in controllers.`

## Testing (pick ONE)

**RSpec:** `- **Testing**: RSpec with inertia_rails/rspec matchers. Use render_component, have_props, have_flash — NOT direct property access.`

**Minitest:** `- **Testing**: Minitest. Load references/minitest.md from inertia-rails-testing for assertions.`

## Routing (if applicable)

**js-routes:** `- **Routing**: js-routes for typed path helpers. Run rails js_routes:generate after changing routes.rb.`

## Authorization (if applicable)

`- **Authorization**: [GEM NAME]. Pass can hashes as props — see references/authorization.md in inertia-rails-controllers.`

## Footer (always)

```markdown
- **Architecture**: Server owns routing, data, and auth. [React/Vue/Svelte] renders only. See `inertia-rails-architecture` for the decision matrix.
```

## Always-on guardrails (ALWAYS include, verbatim)

Append this block after the stack lines. These one-line anti-pattern rules are
intentionally duplicated from the skills — they must be in context even when the model
doesn't invoke a skill (benchmark-confirmed: on tasks that don't look framework-specific,
the matching skill is frequently never pulled). Adapt the framework word (React/Vue/Svelte)
and drop a line only if that feature is genuinely absent from the stack.

```markdown
## Inertia Rails guardrails (always apply)

- **Expensive query reused across requests?** → `InertiaRails.cache(key, expires_in:) { ... }` (3.21+), NOT a hand-rolled `Rails.cache.fetch` in the controller. Per-request slow data that needn't block first paint → `InertiaRails.defer { ... }`.
- **External redirect (Stripe/OAuth)?** → `inertia_location(url)`, NEVER `redirect_to` (302 can't be followed cross-origin by the client).
- **Form submission?** → Inertia `<Form>` / `useForm`, NEVER react-hook-form/zod/fetch/axios. Non-navigating request (availability check, autocomplete)? → `useHttp` (v3), not fetch.
- **Optimistic UI (likes/toggles)?** → `optimistic:` callback on `router`/`useForm`/`<Form>` (v3, auto-rollback), NEVER a `useState` shadow copy.
- **Infinite scroll?** → `InertiaRails.scroll` + `<InfiniteScroll>`, NEVER a client-side JSON endpoint.
- **Validation errors?** → `errors.to_hash(true)` (keyed by field), NEVER `errors.full_messages`.
- **Page data?** → controller props, NEVER `useEffect` + `fetch`. Instance variables are NOT auto-passed — use `render inertia: { key: value }`.
- **Tests?** → `inertia_rails/rspec` matchers (`render_component`, `have_props`, `have_flash`); after a redirecting mutation, `follow_redirect!` before asserting flash/props.
```
