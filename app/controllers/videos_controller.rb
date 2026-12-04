# The demo video (public/videos), open to everyone so it can be linked from the README.
class VideosController < ApplicationController
  skip_before_action :authenticate_user!
  skip_after_action :verify_authorized, :verify_policy_scoped

  VIDEO = "videos/shiftup-demo.mp4"
  POSTER = "videos/shiftup-demo-poster.jpg"

  def show
    # Public files are cached by browsers for a year, so the URL changes whenever the video does.
    version = File.size(Rails.public_path.join(VIDEO))
    @video_url = "/#{VIDEO}?v=#{version}"
    @poster_url = "/#{POSTER}?v=#{version}"
  end
end
