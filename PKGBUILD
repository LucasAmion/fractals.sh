# Maintainer: Lucas Amion <lamion@dcc.uchile.cl>

pkgname=fractals.sh
pkgver=0.2.0
pkgrel=1
pkgdesc='Terminal screensaver that draws animated fractals'
arch=('any')
url='https://github.com/LucasAmion/fractals.sh'
license=('MIT')
# A script has no debug symbols to package
options=('!debug')
# gawk provides awk, ncurses provides tput and coreutils provides stty
depends=('bash>=4.3' 'gawk' 'ncurses' 'coreutils')
source=("$pkgname-$pkgver.tar.gz::$url/archive/v$pkgver.tar.gz")
# The checksum is of the tag's archive, which includes this file, so it can't be
# written in advance. The release workflow fills it in with updpkgsums.
sha256sums=('SKIP')

check() {
  cd "$pkgname-$pkgver"

  # Standard input is redirected so it isn't read as a custom definition.
  ./fractals.sh --help </dev/null
  ./fractals.sh --print --order 1 hilbert </dev/null
  ./fractals.sh --print <examples/peano.lsys
}

package() {
  cd "$pkgname-$pkgver"

  make install DESTDIR="$pkgdir" PREFIX=/usr

  install -Dm644 LICENSE -t "$pkgdir/usr/share/licenses/$pkgname"
  install -Dm644 README.md -t "$pkgdir/usr/share/doc/$pkgname"
  install -Dm644 examples/peano.lsys -t "$pkgdir/usr/share/doc/$pkgname/examples"
}
