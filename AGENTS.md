# AGENTS.md

This is the source of truth for AI coding agents (Claude Code, Codex, Copilot, or any other) working in this repository. Tool-specific files such as CLAUDE.md should only hold what is unique to that tool and point back here.

## Project Overview

Personal portfolio/blog site for Taylor Jones, live at https://hiimtaylorjones.com. Built with Ruby 4.0.10 and Rails 8.1, deployed on Heroku with PostgreSQL and AWS S3 for file storage.

The internal Rails module name is `Everythingisruby::Application`.

## Coding Style

### Comments

Should be short and somewhat verbose. Emphasis on human readable content that briefly describes important or complex code sections. More info can be added on later iterations - if approved.

## Common Commands

```bash
# Install dependencies
bundle install

# Start development server (Puma via Heroku CLI)
heroku local -f Procfile.dev

# Run all tests
bundle exec rspec spec

# Run a single test file
bundle exec rspec spec/models/post_spec.rb

# Database setup
bundle exec rake db:create db:migrate
bundle exec rake db:seed

# Rails console
bundle exec rails console
```

## Architecture

**Models:**
- `Post` — Blog posts with title, tagline, body, banner image attachment (Active Storage), friendly URL slugs, and a `published` boolean flag. `belongs_to :collection, optional: true`.
- `Collection` — A named grouping of posts, e.g. a multi-part series. Title, description, friendly slug, and an `active` flag (not `published` — see below). `has_many :posts, dependent: :nullify`.
- `Admin` — admin users, `has_secure_password` (bcrypt in `password_digest`). Only one admin exists in practice. `AdminSession` is one row per signed-in browser. The Devise-era columns (`reset_password_token`, trackable fields) are still on `admins`, unused.

There is no tagging and no commenting. Tags were dropped in `db/migrate/20250130184410_remove_tags_and_taggings.rb`; the `Comment`/`Response` models and their tables were removed in `db/migrate/20261010132014_drop_comments_and_responses.rb`.

**Key Libraries:**
- Slug URLs on Posts and Collections come from the `Sluggable` concern (`app/models/concerns/sluggable.rb`), which replaced FriendlyId. The slug is built from the title once and kept on rename, so links survive. Duplicate titles get a UUID suffix, route-clashing words (`new`, `edit`, `admin`, …) are rejected, and `to_param` returns the slug. Look records up with `Post.find_by_slug_or_id!(params[:id])`, which falls back to the numeric id for old links. The `friendly_id_slugs` table is unused and left in place.
- Commonmarker for Markdown rendering — two places: `ApplicationHelper#markdown` for post bodies in ERB, and `Handlers::MarkdownHandler` registered as a template handler for `.html.md` view files
- Admin auth is the Rails 8 authentication generator's pattern, hand-adapted in `app/controllers/concerns/authentication.rb`: a signed `admin_session_id` cookie, `Current.admin_session`, and Devise-compatible helper names (`authenticate_admin!`, `admin_signed_in?`, `current_admin`). Login is `GET/POST /login`, logout `DELETE /logout`, rate-limited to 10 attempts per 3 minutes. There is no password reset or remember-me; reset a password from the console.
- Will Paginate for pagination
- Propshaft asset pipeline serving plain CSS (native nesting, custom properties, `color-mix`). No Sass and no CSS build step.
- Stimulus for JavaScript: `sidebar_controller.js` (hamburger menu toggle) and `markdown_preview_controller.js` (Write / Preview tabs on the post form)
- No background jobs, cache store or Action Cable channels. The Solid Queue/Cache/Cable gems were removed as unused; `config/cable.yml` uses the `async` adapter so Turbo still boots. The `solid_cable_messages` table remains in the schema, unused.

**Routes:** Root points to `basic_page#index`, which shows the most recent published post. Working routes: `resources :posts` (plus `POST /posts/preview`), `resources :collections`, `/admin`, `/resume`, `/blog` (alias for `posts#index`), the `/up` health check, and `POST /webhooks/heroku` (see Deploys). Undefined paths redirect to root with a flash notice via the `get '*path'` catch-all — **any new route must be declared above it**.

Legacy `pages`, `inquiries` and `friendly_id_slugs` tables remain in `db/schema.rb` with no model behind them. They are left in place on purpose; dropping them is a separate, irreversible decision.

**Content pages:** The resume (`app/views/basic_page/resume.html.md`) is a plain Markdown file rendered via the custom `MarkdownHandler`. Editing it directly updates the page content — no controller logic involved.

**Post partials:** Two, and the distinction matters. `app/views/posts/_full_post.html.erb` renders a post's complete Markdown body and is for single-post pages and the post index. `app/views/posts/_post_summary.html.erb` renders only title, tagline and date, and is what listing pages use — rendering `_full_post` in a loop dumps every member post's full body onto one screen.

**Views:** The v2 layout (`app/views/layouts/v2/_layout.html.erb`) wraps all pages. It includes a header with a hamburger menu that opens a Stimulus-controlled sidebar. The `@content_class` instance variable can be set in controllers to add a CSS class to the content column (used by `resume` action).

**Assets:** Plain CSS in `app/assets/stylesheets/`, one file per area: `variables` (design tokens as `:root` custom properties, including the precomputed `--color-*-dark` hover shades), `v2` (base), `navigation`, `tables`, `buttons`, `forms`, `utilities`, `resume`. The layout links them explicitly in that order with one `stylesheet_link_tag`. Order matters, so a new stylesheet must be added to that list. Use `/* */` comments (`//` is not CSS), and do not put declarations after nested rules. JavaScript via ImportMap.

Collections views reuse the existing `table`, `primary-button`, `warning-button`, `danger-button` and `content-divider` classes; their own wrapper classes (`collections-index`, `collection-summary`, `post-summary`, `admin-collections-index`) are currently unstyled and inherit the content column.

**Admin flow:** Posting requires admin login (`/login`). CRUD on both posts and collections is protected by `before_action :authenticate_admin!`, as is `posts#preview`. That action backs the post form's Preview tab: it renders an unsaved body through `ApplicationHelper#markdown` and returns a bare HTML fragment, so the preview matches the published page. The admin dashboard is at `/admin` (rendered by `basic_page#admin`) and lists posts and collections in separate tables — it shows *all* of both, regardless of `published`/`active`.

## Collections: active vs. published

A post belongs to **at most one** collection — a nullable `posts.collection_id` FK, not a join table — and there is no explicit ordering, so posts within a collection sort by date.

The two models carry **deliberately different** flags, because they answer different questions:

- **`Post#published`** is a *visibility* question — is this writing public? It is the sole authority on whether a post is readable, and a collection never overrides it.
- **`Collection#active`** is a *semantic* question — does this grouping apply at all? An inactive collection's grouping does not apply, so its member posts read as **unclassified** anywhere a visitor can see: no "Part of" line, no link, no public page.

| `post.published` | `collection.active` | `/posts/:slug` | "Part of" line | `/collections/:slug` | On `/collections` |
|---|---|---|---|---|---|
| yes | yes | visible | shown | visible | yes |
| yes | no | visible | **hidden** | admin only | no |
| no | yes | redirects | — | visible, post omitted | yes |
| no | no | redirects | — | admin only | no |

The naming is the point, so resist "consistency" here. Both flags were once called `published`, which meant every surface needed its own judgment about which one governed — and one got it wrong, rendering an unpublished collection's title and URL on the public post page with a link that bounced the visitor. `active` gives one rule to apply everywhere instead. Renaming `Post#published` to match would recreate the ambiguity.

Deactivating is a **reversible un-grouping**: membership rows survive, so flipping `active` back reassembles the series. Destroying is the irreversible version, and nullifies rather than cascading.

Four choices here are load-bearing; changing them breaks things quietly:

- **`has_many :posts, dependent: :nullify`** on `Collection`. The reflex is `:destroy`, but deleting a *grouping* must never delete the writing inside it. Member posts fall back to standalone.
- **`belongs_to :collection, optional: true`** on `Post`. Required, not stylistic — `belongs_to` is mandatory by default in Rails 5+, so dropping `optional` makes every collection-less post fail validation.
- **Flat routes.** `resources :collections` sits alongside `resources :posts`, never nested. Nesting would give every post a second URL (`/collections/x/posts/y` as well as `/posts/y`), splitting SEO between duplicates. The collection page links out via `post_path`.
- **The "Part of" guard** in `_full_post.html.erb` checks `post.collection.active? || admin_signed_in?`, not just `collection.present?`. Loosening it is the exact leak described above. Admins see inactive collections marked `(inactive)` so the post page stays navigable.

Scopes: `Collection.active`, and `Collection.listable` for the index — active collections with at least one published post, which keeps dead-end pages off the listing while leaving them reachable by direct URL. `Post.published` for posts.

**`posts.published` has no DB default**, so legacy rows are `NULL` rather than `false`. Always filter with `Post.published` and test with `published?` — `published == false` silently misses NULL rows, which is how an unpublished post once rendered publicly. (`collections.active` does default to `false, null: false`, so a new collection starts inactive.)

## CI

`.github/workflows/ci.yml` runs on every push and pull request: Postgres 16 service container, Ruby (version read from `.ruby-version`) via `ruby/setup-ruby` with gem caching, then `rails db:schema:load` and `rspec spec`.

## Deploys

Heroku (app `hiimtaylorjones`) auto-deploys every push to `main`. The `release:` line in `Procfile` runs `rake db:migrate` on **every** deploy; with nothing pending it simply exits 0.

Each deploy is checked automatically, driven by Heroku app webhooks:

```
Heroku webhook (api:build, api:release; sync level, retried on non-2xx)
  → POST /webhooks/heroku        HerokuWebhooksController: verifies Heroku-Webhook-Hmac-SHA256
  → HerokuWebhookEvent           decides whether the event matters
  → GithubDispatch               repository_dispatch heroku-build / heroku-release
  → .github/workflows/deploy-check.yml
  → bin/deploy-check, then bin/deploy-revert-pr if unhealthy
```

- **Builds are the trigger for code deploys**, on purpose: a build finishes before Heroku restarts the dynos, so the old, healthy code receives the webhook even when the new code is about to crash. Keying on release events instead would put the receiver on the code being checked.
- **Releases are used only when no build is behind them** (rollbacks, config var and add-on changes). `HerokuWebhookEvent` skips `Deploy <sha>` releases, since their build already dispatched.
- `bin/deploy-check` (`--build ID`, `--release VERSION`, or `--sha`) walks the deploy through build → release phase → web dynos → `/up`, `/`, `/blog`, `/resume` → error logs since the release. Exit `0` healthy, `1` unhealthy, `2` inconclusive (including any checker crash or bad option, so a broken checker never triggers a revert). It uses the Heroku Platform API and never an endpoint that returns config vars. If the release was already replaced, it checks the live one and drops the revert target.
- `bin/deploy-revert-pr` opens a **draft** PR reverting the release's commits (previous good deploy → bad one), with the report, the `heroku rollback` command, and a warning naming any migrations a revert cannot undo. Only code deploys get one. Nothing is rolled back or merged automatically.
- `repository_dispatch` runs the workflow file on `main`, so workflow changes only take effect once merged. Revert PRs opened by the workflow's `GITHUB_TOKEN` do not trigger CI; push to the branch or re-run CI by hand.

Secrets: `HEROKU_WEBHOOK_SECRET` and `GITHUB_DISPATCH_TOKEN` (fine-grained, this repo, Contents read & write — the minimum for dispatches) are Heroku config vars; `HEROKU_API_KEY` (read scope) is a GitHub repo secret. Without the webhook secret the endpoint answers 503 to everything.

For in-session use, the `heroku-deploy-watch` skill in `.claude/skills/` covers the same steps. Never run `heroku config` or `heroku releases:info` in logs or transcripts: both print every config var.

## Testing

RSpec with FactoryBot factories in `spec/factories/`. `sign_in(admin)` for controller specs comes from `spec/support/authentication_helpers.rb`; request specs log in by posting to `admin_session_path`. The test env uses `:null_store`, so login rate limiting never trips in specs. Test coverage: models, controllers, requests, helpers.

**Controller specs do not render views by default.** Any spec that asserts on markup, or that exists to catch an ERB error, needs `render_views` in the describe block — `collections_controller_spec.rb` and `basic_page_controller_spec.rb` use it, and so do the post specs covering the collection select and the banner image.

Factory traits worth knowing:
- `:post` — `:unpublished` (`published: false`), `:never_published` (`published: nil`, the legacy NULL case), `:with_banner_image` (attaches `spec/fixtures/files/banner.png`)
- `:collection` — `:inactive`, `:with_posts` (accepts a `post_count`, default 3)

## Linting

A `.reek` config exists at the project root (it disables `IrresponsibleModule` for controllers/helpers, `UnusedPrivateMethod` for controllers, and `InstanceVariableAssumption` for controllers/helpers/mailers), but **reek is not in the Gemfile**, so `bundle exec reek app` does not run. Install it before relying on the config.

## Environment Variables (Production)

`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` (S3 storage), `DB_USERNAME`, `DB_PASSWORD`, `SECRET_TEST_PASSWORD`, `HEROKU_WEBHOOK_SECRET`, `GITHUB_DISPATCH_TOKEN`.

## Pull Request Creation

PR bodies follow `.github/pull_request_template.md`. GitHub only pre-fills it in the web UI, so when creating a PR with `gh pr create --body-file`, build the body from the template by hand:

- **Commentary** is written by a person. Leave it empty, keeping the HTML comment, so the author can fill it in. Never write in it.
- **AI Description** gets three to five short bullet points on what the PR changes. The goal is to keep output brief while giving good starting notes for the PR.
- **Checklist**: tick only the items you actually verified.

Do not sign PR descriptions: no "Generated with …", "Created by …", or similar attribution line at the end of the body. The AI Description heading already marks which part is machine-written.
