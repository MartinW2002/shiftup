require 'rails_helper'
require 'rake'

# demo:reset runs on every deploy and replaces all data with the demo data.
RSpec.describe "demo:reset" do
  # Only this task is loaded (Rails is already booted, so :environment has nothing to do).
  before(:all) do
    unless Rake::Task.task_defined?("demo:reset")
      Rake::Task.define_task(:environment)
      load Rails.root.join("lib/tasks/demo.rake")
    end
  end

  def reset
    allow($stdout).to receive(:puts)
    Rake::Task["demo:reset"].reenable
    Rake::Task["demo:reset"].invoke
  end

  def counts
    [ User, Organization, Membership, Activity, Shift, Signup ].map(&:count)
  end

  it "removes everything that is not demo data" do
    stranger = create(:user, email: "stranger@example.com")
    create(:membership, user: stranger)
    create(:signup, user: stranger)

    reset

    expect(User.exists?(email: "stranger@example.com")).to be false
    expect(Organization.pluck(:name)).to contain_exactly("Green Campus Society", "Harbour Tutoring Club")
  end

  it "puts back the walkthrough state after it was changed" do
    reset
    vera = User.find_by!(email: "volunteer1@example.com")
    lake = Activity.find_by!(title: "Lake Clean-up").shifts.upcoming.first
    ShiftCancellation.new(shift: lake, user: vera).call

    reset

    expect(Activity.find_by!(title: "Lake Clean-up").shifts.upcoming.first.signups.find_by(user: User.find_by!(email: "volunteer1@example.com")))
      .to be_confirmed
    expect(Activity.find_by!(title: "Recycling Drive").shifts.upcoming.first).to be_full
  end

  it "gives the same data every time" do
    reset
    first = counts

    reset

    expect(counts).to eq(first)
  end

  it "keeps the old data when loading the demo data fails" do
    reset
    before = counts
    allow(ShiftSignup).to receive(:new).and_raise("seed failure")

    expect { reset }.to raise_error("seed failure")
    expect(counts).to eq(before)
  end
end
