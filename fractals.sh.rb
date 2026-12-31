class FractalsSh < Formula
  desc "Terminal screensaver that draws animated fractals"
  homepage "https://github.com/LucasAmion/fractals.sh"
  # The release workflow fills in the checksum, then copies this to the tap
  url "https://github.com/LucasAmion/fractals.sh/archive/refs/tags/v0.2.0.tar.gz"
  sha256 "@SHA256@"
  license "MIT"

  depends_on "bash"

  def install
    # macOS's own bash is too old, so don't depend on the order of PATH
    inreplace "fractals.sh", "#!/usr/bin/env bash", "#!#{formula_opt_bin("bash")}/bash"
    system "make", "install", "PREFIX=#{prefix}"
    pkgshare.install "examples"
  end

  test do
    assert_match "└─┘ └─┘", shell_output("#{bin}/fractals.sh --print --order 1 hilbert")
  end
end
