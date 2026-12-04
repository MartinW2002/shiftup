require 'rails_helper'

RSpec.describe "Demo video", type: :request do
  let(:video) { Rails.public_path.join("videos/shiftup-demo.mp4") }

  it "is shown to visitors who are not logged in, with a player and a cover image" do
    get video_path

    expect(response).to have_http_status(:ok)
    page = Nokogiri::HTML(response.body)
    expect(page.at_css("video source")["src"]).to eq("/videos/shiftup-demo.mp4?v=#{File.size(video)}")
    expect(page.at_css("video")["poster"]).to start_with("/videos/shiftup-demo-poster.jpg?v=")
    expect(page.at_css("a[download]")["href"]).to start_with("/videos/shiftup-demo.mp4")
  end

  it "is shown to logged-in users too" do
    sign_in create(:user)

    get video_path

    expect(response).to have_http_status(:ok)
  end

  it "serves the MP4 itself, and in parts so the player can jump around" do
    get "/videos/shiftup-demo.mp4"
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("video/mp4")
    expect(response.body.bytesize).to eq(File.size(video))

    get "/videos/shiftup-demo.mp4", headers: { "Range" => "bytes=0-1023" }
    expect(response).to have_http_status(:partial_content)
    expect(response.body.bytesize).to eq(1024)
  end

  it "serves the cover image" do
    get "/videos/shiftup-demo-poster.jpg"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("image/jpeg")
  end

  it "is linked from the home page" do
    get root_path

    expect(response.body).to include(%(href="#{video_path}"))
  end
end
