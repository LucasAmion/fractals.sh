SCRIPT  = fractals.sh

PREFIX  = /usr/local
DESTDIR =
INSTDIR = $(DESTDIR)$(PREFIX)
INSTBIN = $(INSTDIR)/bin


all:
	@echo did nothing. try targets: install, or uninstall.
.PHONY: all


install:
	mkdir -p $(INSTBIN)
	install -m 0755 $(SCRIPT) $(INSTBIN)
.PHONY: install


uninstall:
	$(RM) $(INSTBIN)/$(SCRIPT)
.PHONY: uninstall
