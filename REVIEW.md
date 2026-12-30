# Review guide

How to review a change to this repository. Findings advise; Taylor decides what merges.

## Passes

1. **Bugs.** Logic errors, missing nil handling, broken links or redirects, N+1 queries on listing pages.
2. **Visibility and security.** Unpublished posts or inactive collections reaching visitors, admin actions without `authenticate_admin!`, unsanitized HTML, secrets in the diff.
3. **Fit.** The rules in AGENTS.md. If the PR has a `changes/<slug>/` folder, the diff should match its `spec.md` and `plan.md`.

## Important

Report these as Important:

- Post visibility checked with anything other than `Post.published` or `published?`. Legacy rows are `NULL`, so `published == false` misses them.
- The "Part of" line shown for an inactive collection to someone who isn't signed in.
- `dependent: :destroy` on a collection's posts, or `optional: true` removed from `Post#collection`.
- A route declared below the `get '*path'` catch-all.
- An edited migration that is already on `main`, or one that loses data without saying so.
- A bug fix with no spec that would have caught it, or one that weakens an existing spec to pass.
- A spec that asserts on markup without `render_views`.

Everything else is a Nit. Report at most three.

## Do not report

- `db/schema.rb` and `Gemfile.lock` formatting
- The unused legacy tables and columns listed in AGENTS.md
- The wording of posts, the resume, or a PR's Commentary section
- Style preferences that AGENTS.md doesn't mention
