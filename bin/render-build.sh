#!/usr/bin/env bash
# Build script for Render (see render.yaml). Exits on the first error.
set -o errexit

bundle install
bin/rails assets:precompile
bin/rails assets:clean

# Render's free tier has no pre-deploy step, so migrations run during the build.
bin/rails db:migrate
# Every deploy resets the data to the demo data (db/seeds.rb), with upcoming shifts starting about
# six weeks later, so the README walkthrough works on the live site. Anything created there is erased.
bin/rails demo:reset
