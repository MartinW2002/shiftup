# ShiftUp

[![CI](https://github.com/MartinW2002/shiftup/actions/workflows/ci.yml/badge.svg)](https://github.com/MartinW2002/shiftup/actions/workflows/ci.yml)

Volunteer coordination for student organizations: organizations publish shifts, volunteers sign up
within capacity, and cancellations are refilled from an ordered waiting list.

> Course demonstration project for CSCI3100. Not an official CUHK service. All data is fictional.

- **Members:** Olha Mudryk, Martin Wiesner
- **Topic:** Option E, CUHK volunteer coordination
- **Deployed URL:** https://shiftup.onrender.com (free instance: the first request after a quiet period can take a minute)
- **Demo video (3 min):** https://shiftup.onrender.com/video
- **CI run for the submitted version:** https://github.com/MartinW2002/shiftup/actions/runs/47287331429
  (commit `9ffbd35`; the submitted commit only adds this link to the README)

## Features

- **Volunteers:** join or leave organizations; sign up for shifts or join a full shift's waiting list
  (US1); cancel, after which the next eligible volunteer is promoted and notified (US2); find shifts by
  text, organization, dates and free places; see their upcoming shifts, waiting list positions and past attendance.
- **Organizers** (own organization only): manage activities and shifts (a date with start and end time,
  past midnight allowed, repeatable on several dates); see who is confirmed and waiting; remove a volunteer
  (who is notified); record attendance (US3).
- **Accounts and roles:** Devise login; the volunteer and organizer roles are granted per organization,
  and each organization's records are visible only to its members, also through direct URLs (Pundit).

## Business rules

- **Capacity:** confirmed sign-ups never exceed a shift's capacity, even under concurrent requests (row locks).
- **No overlap:** a volunteer cannot hold two overlapping confirmed shifts, across all organizations.
- **Waiting list order:** first come, first served by join time (`signups.created_at`, ties by `id`);
  at most one active sign-up per volunteer and shift.
- **Promotion:** when a place opens (cancellation, removal, leaving, or a higher capacity), the earliest
  waiting volunteer without an overlapping confirmed shift is confirmed; skipped volunteers keep their place.
- **Attendance:** only for confirmed volunteers, only after the shift has started, only by the organization's organizers.
- **Authorization:** only the owning organization's organizers can change its activities, shifts and attendance.

## Runtime versions

Ruby 3.3.14 (the proposal planned 3.3.8; upgraded for a security fix), Rails 8.1.4.1, PostgreSQL 14 or later.

## Setup, seeding and running

Needs Ruby 3.3.14 and PostgreSQL (on Ubuntu/WSL: `sudo apt install postgresql libpq-dev`, then
`sudo -u postgres createuser --superuser "$USER"`). If PostgreSQL needs a password, set `DATABASE_URL`.

```bash
git clone https://github.com/martinw2002/shiftup.git && cd shiftup
bin/setup --skip-server   # installs gems, creates and seeds the database
bin/rails demo:reset      # replace all data with the demo data again
bin/dev                   # http://localhost:3000
```

## Demo accounts

All use the password `password123`.

| Email | Role |
| --- | --- |
| organizer.green@example.com | Organizer of Green Campus Society |
| organizer.harbour@example.com | Organizer of Harbour Tutoring Club |
| volunteer1@example.com | Volunteer in both organizations |
| volunteer2@example.com, volunteer3@example.com | Volunteers in Green Campus Society |

Every deploy resets the live data to the demo data, with upcoming shifts starting about six weeks later. Try:

- `volunteer1`: join the full Recycling Drive waiting list; sign up for the first Weekend Maths Tutoring
  shift (refused: it overlaps their Lake Clean-up shift).
- `volunteer2`: cancel the Recycling Drive shift on *My shifts*; `volunteer1` is promoted and told on their next visit.
- `organizer.green`: record attendance on the past Tree Planting shift; opening a Harbour Tutoring Club
  shift's edit URL is refused.

## Tests and coverage

```bash
bundle exec rspec      # unit, policy and request specs
bundle exec cucumber   # acceptance tests
bin/ci                 # everything CI runs
```

Coverage is measured with SimpleCov (lines and branches of `app/` and `lib/`, RSpec and Cucumber merged):
**100% of lines and branches** (348 RSpec examples, 46 Cucumber scenarios). To reproduce:

```bash
rm -rf coverage && bundle exec rspec && COVERAGE_CHECK=1 bundle exec cucumber   # report: coverage/index.html
```

## Continuous integration

GitHub Actions runs Brakeman, bundler-audit, the importmap audit, RuboCop, RSpec and Cucumber on every push.
Gem advisories published later are reported as a warning on the run's summary page rather than failing it.

## Deployment

Render web service (`render.yaml`) with a Neon PostgreSQL database. `bin/render-build.sh` installs gems,
precompiles assets, migrates, and resets the data to the demo data. Environment: `DATABASE_URL`, `SECRET_KEY_BASE`.

## TDD/BDD iteration

The US1 capacity rule ("never more confirmed than capacity, even under concurrent requests"):

1. The US1 acceptance criteria were written as Cucumber scenarios (`features/sign_up_for_shift.feature`) first.
2. A unit spec (`spec/services/shift_signup_spec.rb`) runs four sign-ups for a one-place shift in parallel.
   Without row locks it fails (*expected 1, got 4*); locking the shift and volunteer makes it pass (`37e3568`).
3. US2 promotion then locked several volunteers at once; a new spec reproduced a PostgreSQL deadlock, fixed by
   always locking volunteers in id order, with the US1 tests staying green (`a282a1b`).

## Known limitations

- No password reset (the demo sends no email); notices appear only inside the app.
- No page to create organizations or grant the organizer role (they come from the seeds).
- An organizer cannot give a reason for a removal, and a removed volunteer can sign up again.
- Deleting an account deletes its attendance history; an organizer deleting theirs can leave an organization without organizers.
- Hong Kong time only; *Find shifts* has no pagination.

## Acknowledgements

- **AI assistance:** Claude Code (model Opus 5.5) was used throughout the project to:
  - generate application code, RSpec specs and Cucumber features
  - debug, review the code, and check the project against the specification and proposal
  - write this README

  The team reviewed and tested the result and is responsible for it.
- **Demo video:** recorded by a Playwright script that drives the app. The narration is a synthetic voice
  (Microsoft neural text-to-speech, en-GB-SoniaNeural, via edge-tts).
- Built on Ruby on Rails and the libraries in the `Gemfile`, notably Devise, Pundit, RSpec, Cucumber,
  Capybara, FactoryBot, Shoulda Matchers and SimpleCov. Skeleton from `rails new`; Devise views from its generator.
