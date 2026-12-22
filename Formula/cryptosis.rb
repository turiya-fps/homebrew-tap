class Cryptosis < Formula
  desc "Menu-driven terminal front-end for GnuPG"
  homepage "https://github.com/turiya-fps/cryptosis"
  url "https://github.com/turiya-fps/cryptosis/releases/download/v0.7.0/cryptosis-0.7.0.tar.gz"
  sha256 "9072e6f5d5fe61a26fd5769f26c093c8e7ae485c7e88d3dd378f666194ffb06e"
  license "Apache-2.0"

  depends_on "go" => :build

  def install
    ENV["CGO_ENABLED"] = "0"
    system "go", "build", *std_go_args(ldflags: "-s -w -X main.version=#{version}"), "./cmd/cryptosis"
  end

  def caveats
    pinentry = OS.mac? ? " pinentry-mac" : ""
    <<~EOS
      cryptosis runs your existing gpg (GnuPG >= 2.2.17) and pinentry; it does not install them.
      If you have none: brew install gnupg#{pinentry}
    EOS
  end

  test do
    assert_equal "cryptosis #{version}", shell_output("#{bin}/cryptosis --version").strip
  end
end
