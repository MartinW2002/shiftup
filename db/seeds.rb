# Demo data for local development and the deployed course demonstration.
# All organizations, people and events are fictional. Running this file twice is safe.
#
# Every deploy resets the live data to exactly this (bin/rails demo:reset, see lib/tasks/demo.rake).
# Upcoming shifts start on the first Saturday at least WEEKS_AHEAD weeks after the seeds run and
# repeat weekly after that, so the demo walkthrough in the README keeps working for weeks after a
# deploy. Past shifts (for the attendance demo) are on the Saturday before the seeds run.

def demo_user(email, name)
  User.find_or_create_by!(email: email) do |user|
    user.name = name
    user.password = ENV.fetch("DEMO_PASSWORD", "password123")
  end
end

def demo_activity(organization, title, location:, description:, shifts:)
  activity = organization.activities.find_or_create_by!(title: title) do |a|
    a.location = location
    a.description = description
  end
  # Shifts are only added when the activity has no upcoming ones, so running the seeds again never
  # duplicates them, and demo data that has gone stale is refreshed.
  if activity.shifts.upcoming.none?
    shifts.each do |starts_at, hours, capacity|
      activity.shifts.create!(starts_at: starts_at, ends_at: starts_at + hours.hours, capacity: capacity)
    end
  end
  activity
end

# A shift that has already happened, with confirmed volunteers. Created directly, because new shifts
# and sign-ups must be in the future. +attendance+ is recorded per volunteer when given.
def demo_past_shift(activity, starts_at:, hours:, capacity:, volunteers:, attendance: {})
  return if activity.shifts.where(starts_at: ...Time.current).exists?

  shift = activity.shifts.new(starts_at: starts_at, ends_at: starts_at + hours.hours, capacity: capacity)
  shift.save!(validate: false)
  volunteers.each do |volunteer|
    shift.signups.create!(user: volunteer, status: :confirmed, attendance: attendance.fetch(volunteer, :unmarked))
  end
end

# Demo sign-ups go through ShiftSignup, so they follow the same rules as real ones, and running the
# seeds again is refused as a duplicate sign-up instead of adding rows.
def demo_signup(activity, volunteer)
  shift = activity.shifts.upcoming.first
  ShiftSignup.new(shift: shift, user: volunteer).call if shift
end

weeks_ahead = Integer(ENV.fetch("DEMO_WEEKS_AHEAD", 6))
base = (Time.zone.now + weeks_ahead.weeks).next_occurring(:saturday).change(hour: 9)
last_saturday = Time.zone.now.prev_occurring(:saturday).change(hour: 9)
weekly = ->(first, weeks, hours, capacity) { Array.new(weeks) { |week| [ first + week.weeks, hours, capacity ] } }

green = Organization.find_or_create_by!(name: "Green Campus Society") do |org|
  org.description = "Campus clean-ups, recycling drives and tree planting."
end
harbour = Organization.find_or_create_by!(name: "Harbour Tutoring Club") do |org|
  org.description = "Free weekend tutoring for secondary school students."
end

green_organizer   = demo_user("organizer.green@example.com", "Grace Organizer")
harbour_organizer = demo_user("organizer.harbour@example.com", "Henry Organizer")
vera, victor, wendy = [
  demo_user("volunteer1@example.com", "Vera Volunteer"),
  demo_user("volunteer2@example.com", "Victor Volunteer"),
  demo_user("volunteer3@example.com", "Wendy Volunteer")
]

Membership.find_or_create_by!(user: green_organizer, organization: green) { |m| m.role = :organizer }
Membership.find_or_create_by!(user: harbour_organizer, organization: harbour) { |m| m.role = :organizer }
[ vera, victor, wendy ].each do |volunteer|
  Membership.find_or_create_by!(user: volunteer, organization: green) { |m| m.role = :volunteer }
end
Membership.find_or_create_by!(user: vera, organization: harbour) { |m| m.role = :volunteer }

# --- Green Campus Society ---------------------------------------------------------------------
lake = demo_activity(green, "Lake Clean-up",
                     location: "Weiyuan Lake",
                     description: "Collect litter around the lake. Gloves and bags provided.",
                     shifts: [ [ base, 2, 3 ], [ base + 2.hours, 2, 3 ] ] + weekly.call(base + 1.week, 3, 2, 3))
recycling = demo_activity(green, "Recycling Drive",
                          location: "University Station",
                          description: "Sort donated items and help visitors at the collection point.",
                          shifts: [ [ base + 1.day, 3, 2 ] ] + weekly.call(base + 1.day + 1.week, 2, 3, 4))
garden = demo_activity(green, "Campus Garden Afternoon",
                       location: "Science Park Garden",
                       description: "Weed, water and harvest the vegetable beds.",
                       shifts: weekly.call(base + 3.days + 7.hours, 4, 2, 6))
tree_planting = demo_activity(green, "Tree Planting",
                              location: "Central Campus",
                              description: "Plant saplings along the hillside path.",
                              shifts: [])

# --- Harbour Tutoring Club --------------------------------------------------------------------
tutoring = demo_activity(harbour, "Weekend Maths Tutoring",
                         location: "Library Learning Commons",
                         description: "Help secondary students with homework.",
                         shifts: [ [ base + 1.hour, 2, 2 ] ] + weekly.call(base + 1.week, 3, 2, 2))
demo_activity(harbour, "Exam Revision Evening",
              location: "Learning Garden",
              description: "Quiz students before their exams. Runs past midnight on the last evening.",
              shifts: weekly.call(base + 2.days + 10.hours, 3, 3, 4) + [ [ base + 4.weeks + 2.days + 13.hours, 3.5, 4 ] ])

# --- Past shifts, for the attendance demo (US3) ---------------------------------------------------
# Tree Planting: three confirmed volunteers, attendance not recorded yet.
demo_past_shift(tree_planting, starts_at: last_saturday, hours: 3, capacity: 3, volunteers: [ vera, victor, wendy ])
# A tutoring session Vera attended, so her "Past shifts" already show a recorded attendance.
demo_past_shift(tutoring, starts_at: last_saturday + 5.hours, hours: 2, capacity: 2, volunteers: [ vera ],
                          attendance: { vera => :present })

# --- Upcoming sign-ups for the walkthrough ----------------------------------------------------
#  - Vera is confirmed for the first Lake Clean-up shift, which overlaps the first Weekend Maths
#    Tutoring shift: signing up for that one shows the overlap rule.
#  - The first Recycling Drive shift is full (Victor and Wendy), so anyone else joins its waiting list.
demo_signup(lake, vera)
demo_signup(recycling, victor)
demo_signup(recycling, wendy)
demo_signup(garden, victor)
demo_signup(garden, wendy)

puts "Seeded #{Organization.count} organizations, #{User.count} users, #{Shift.count} shifts, #{Signup.count} sign-ups."
