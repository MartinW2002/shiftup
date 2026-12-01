namespace :demo do
  desc "Replace all data with the demo data from db/seeds.rb (runs on every Render deploy)"
  task reset: :environment do
    # One transaction: visitors never see the site half-empty, and a failure keeps the old data.
    ActiveRecord::Base.transaction do
      [ Signup, Shift, Activity, Membership, Organization, User ].each(&:delete_all)
      load Rails.root.join("db/seeds.rb")
    end
  end
end
