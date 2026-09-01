# Precognition — Real-Time Server-Driven Validation

Requires **inertia_rails 3.18+** (server); client support since core 2.3 (includes all v3).

Precognition validates form data against your real server-side rules while the user
types — no duplicated client-side schema. The form helper sends the current data with a
`Precognition: true` header; the controller runs validations and responds immediately
**without executing side effects** (nothing saved, no mail, no jobs).

**Contents**
- [When to use (and not)](#when-to-use-and-not)
- [Server setup](#server-setup)
- [Client: `<Form>`](#client-form)
- [Client: `useForm().withPrecognition()`](#client-useformwithprecognition)
- [The `transform` gotcha](#the-transform-gotcha)
- [Wire protocol (debugging)](#wire-protocol-debugging)
- [Troubleshooting](#troubleshooting)

## When to use (and not)

| Need | Tool |
|---|---|
| Field-level validation of a form being filled (uniqueness, format, cross-field) | **Precognition** |
| Standalone lookup that returns data (autocomplete options, search results) | `useHttp` (v3) |
| Purely client-side schema (zod, react-hook-form, vee-validate) | NEVER — duplicates server rules and fights Inertia |

## Server setup

Call `precognition!` in the SAME action that handles the real submission, **before any
side effects**:

```ruby
class UsersController < ApplicationController
  def create
    @user = User.new(user_params)
    precognition!(@user) # ← on Precognition requests, halts here with the validation
                         #   response (422 + errors, or 204 if valid)

    if @user.save
      redirect_to @user
    else
      redirect_back_or_to new_user_path, inertia: { errors: @user.errors.to_hash(true) }
    end
  end
end
```

As written, on-type messages are bare (`"can't be blank"`) while on-submit messages are
full (`"Name can't be blank"`) — see the **Message format note** below to align them.

Two controller methods, both accepting a model-like object (`valid?` is called for you)
or a plain errors hash:

| Method | On a Precognition request | On a normal request |
|---|---|---|
| `precognition!(model_or_errors)` | halts the action (raises internally, rescued by the gem) and renders the validation response | returns `false`, action continues |
| `precognition(model_or_errors)` | renders the validation response and returns `true` — pair with `return if precognition(@user)` | returns a falsy value, action continues |

**Placement is a safety rule, not a style rule.** Code before the call always runs, even
during validation requests; code after it never runs during them — with `precognition!`,
which halts. The non-bang `precognition` does NOT halt: without the `return if` pairing,
code after it runs during validation requests too. Saves, mailers, jobs, and external
API calls must come after. As a safety net,
`config.precognition_prevent_writes = true` (default `false`) makes any ActiveRecord
write during a Precognition request raise `ActiveRecord::ReadOnlyError`.

**One call per action.** A second `precognition!`/`precognition` call raises
`InertiaRails::DoublePrecognitionError` — on every request, not just validation ones.
Validating multiple models → combine them in a form object:

```ruby
class RegistrationForm
  include ActiveModel::API
  include ActiveModel::Attributes

  attribute :name, :string
  attribute :email, :string

  validates :name, :email, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }

  def save
    InertiaRails.precognition!(self) # module-level — works outside controllers

    return false unless valid?
    # create user, company, …
  end
end
```

`InertiaRails.precognition!` is the module-level twin of the controller method — call it
from form objects or service objects anywhere in the request cycle; the controller then
needs no precognition code at all.

**Non-ActiveModel validation** (dry-validation, etc.): pass the errors hash directly —
`precognition!(result.errors.to_h)`.

**Message format note:** given a model, the gem serializes errors with `errors.to_hash`
(bare messages: `"can't be blank"`). If your submit path returns full messages via
`to_hash(true)` (`"Name can't be blank"`), match the two by passing the hash yourself:

```ruby
@user.valid?
precognition!(@user.errors.to_hash(true))
```

## Client: `<Form>`

`validate(field)` triggers a validation request, `invalid(field)` checks for an error,
`validating` is true while a request is in flight:

```tsx
<Form method="post" action="/users">
  {({ errors, invalid, validate, validating }) => (
    <>
      <input id="name" name="name" onChange={() => validate('name')} />
      {invalid('name') && <span className="error">{errors.name}</span>}

      <input id="email" name="email" onChange={() => validate('email')} />
      {invalid('email') && <span className="error">{errors.email}</span>}

      {validating && <p>Validating…</p>}
      <button type="submit">Create User</button>
    </>
  )}
</Form>
```

The same helpers are exposed on `formRef`. Vue: destructure from the `#default` scoped
slot; Svelte: from `{#snippet children(...)}` — identical API.

## Client: `useForm().withPrecognition()`

Chain `withPrecognition(method, url)` to enable the same API on `useForm`:

```tsx
const form = useForm({ name: '', email: '' }).withPrecognition('post', '/users')
```

Added members:

| Member | Purpose |
|---|---|
| `validate(field)` / `validate({ only: [...] })` | request validation for a field or a set of fields |
| `invalid(field)` | field has a validation error |
| `valid(field)` | field was validated and passed |
| `touch(...fields)` / `touched(field?)` | mark / query fields the user has interacted with |
| `validating` | validation request in flight |
| `setValidationTimeout(ms)` | debounce window between input and request |
| `validateFiles()` | include `File` values in validation payloads (excluded by default) |
| `withAllErrors()` | keep every error message per field instead of the first |
| `forgetError(field)` / `setErrors({...})` | manual error control |

## The `transform` gotcha

With `<Form>` and a `transform` that nests data — `transform={(data) => ({ user: data })}` —
`validate('name')` looks the value up in the **transformed** structure and finds nothing
at the top level, so the field never validates. Two fixes:

1. **Dotted input names instead of a transform**: `name="user.name"` (or
   `name="user[name]"`) — `<Form>` auto-nests these without a transform, and
   `validate('user.name')` finds the value. Server error keys must then match
   (`user.name`), so prefix the keys in the errors hash you pass to `precognition!`.
2. **`useForm().withPrecognition()`**: `useForm` tracks data internally, so
   `validate('name')` works regardless — the transform applies only to submitted data.

## Wire protocol (debugging)

| Direction | Header / status | Meaning |
|---|---|---|
| request | `Precognition: true` | validation-only request |
| request | `Precognition-Validate-Only: name,email` | server filters the errors hash to these fields |
| response | `204 No Content` + `Precognition-Success: true` | requested fields are valid |
| response | `422` + `{ "errors": { "field": [...] } }` JSON | validation failed |

Every precognition response also carries a `Precognition: true` response header — check
for it in the network tab to confirm the server-side hookup before debugging the client.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `validate()` sends requests but errors never appear | the action has no `precognition!` call — the server ignores the header and runs the full action | add `precognition!(@user)` before side effects |
| `InertiaRails::DoublePrecognitionError` | two precognition calls in one action | one call per action — combine models into a form object with a single `valid?` |
| Records created by validation requests | `precognition!` placed after `save`/side effects | move it above them; enable `precognition_prevent_writes` as a safety net |
| `validate('name')` finds no value | `<Form>` `transform` nests the data | dotted input names, or switch to `useForm().withPrecognition()` |
| On-type messages differ from on-submit messages | gem serializes models with `to_hash`, submit path uses `to_hash(true)` | pass the hash yourself: `precognition!(@user.errors.to_hash(true))` after `@user.valid?` |
