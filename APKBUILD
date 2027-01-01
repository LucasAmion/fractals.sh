# Maintainer: Lucas Amion <lamion@dcc.uchile.cl>
pkgname=fractals.sh
pkgver=0.2.0
pkgrel=0
pkgdesc="Terminal screensaver that draws animated fractals"
url="https://github.com/LucasAmion/fractals.sh"
arch="noarch"
license="MIT"
# ncurses provides tput. awk and stty come with busybox, which is always installed
depends="bash ncurses"
subpackages="$pkgname-doc"
source="$pkgname-$pkgver.tar.gz::https://github.com/LucasAmion/fractals.sh/archive/v$pkgver.tar.gz"

check() {
	# Standard input is redirected so it isn't read as a custom definition.
	./fractals.sh --help </dev/null
	./fractals.sh --print --order 1 hilbert </dev/null
	./fractals.sh --print <examples/peano.lsys
}

package() {
	make install DESTDIR="$pkgdir" PREFIX=/usr

	install -Dm644 LICENSE -t "$pkgdir"/usr/share/licenses/$pkgname
	install -Dm644 README.md -t "$pkgdir"/usr/share/doc/$pkgname
	install -Dm644 examples/peano.lsys -t "$pkgdir"/usr/share/doc/$pkgname/examples
}

# The checksum is of the tag's archive, which includes this file, so it can't be
# written in advance. The release workflow updates it with "abuild checksum".
sha512sums="
f755791daa52907ce054a0bf20555bb3ecd6ab807fdb69f18a918b10a037c63ffff3a9063e535b01d43ec6eac1ed2b45f17d8c9ea8bc16968c5bb34705e8ea00  fractals.sh-0.2.0.tar.gz
"
