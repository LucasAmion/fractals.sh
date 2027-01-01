Name:           fractals.sh
Version:        0.3.0
Release:        1%{?dist}
Summary:        Terminal screensaver that draws animated fractals

License:        MIT
URL:            https://github.com/LucasAmion/fractals.sh
Source0:        %{url}/archive/v%{version}/%{name}-%{version}.tar.gz

BuildArch:      noarch

BuildRequires:  make
# Needed by %%check
BuildRequires:  bash >= 4.3
BuildRequires:  gawk

Requires:       bash >= 4.3
# tput
Requires:       /usr/bin/tput
# stty
Requires:       coreutils
# awk
Requires:       gawk

%description
A terminal screensaver that draws animated fractals, written in bash and
inspired by pipes.sh. It comes with seven fractals, and you can add your own
by describing them as L-systems.


%prep
%autosetup


%install
%make_install PREFIX=%{_prefix}


%check
# Standard input is redirected so it isn't read as a custom definition.
./fractals.sh --help </dev/null
./fractals.sh --print --order 1 hilbert </dev/null
./fractals.sh --print <examples/peano.lsys


%files
%license LICENSE
%doc README.md examples/peano.lsys
%{_bindir}/fractals.sh
%{_mandir}/man6/fractals.sh.6*


%changelog
* Fri Jan 01 2027 Lucas Amion <lamion@dcc.uchile.cl> - 0.3.0-1
- New release, with no changes to the RPM package

* Thu Dec 31 2026 Lucas Amion <lamion@dcc.uchile.cl> - 0.2.0-1
- Require tput by its path, so the package installs on openSUSE

* Wed Dec 30 2026 Lucas Amion <lamion@dcc.uchile.cl> - 0.1.0-1
- Initial package
