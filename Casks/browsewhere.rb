cask "browsewhere" do
  version :latest
  sha256 :no_check

  url "https://github.com/AndrewBoryk/BrowseWhere/releases/latest/download/BrowseWhere.zip"
  name "BrowseWhere"
  desc "Pick which browser opens each link"
  homepage "https://github.com/AndrewBoryk/BrowseWhere"

  depends_on macos: :sonoma

  app "BrowseWhere.app"

  uninstall quit: "org.browsewhere.BrowseWhere"

  zap trash: "~/Library/Preferences/org.browsewhere.BrowseWhere.plist"
end
