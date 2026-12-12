PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
DESTDIR ?=

.PHONY: install uninstall test check

install:
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 755 nonton-cli "$(DESTDIR)$(BINDIR)/nonton-cli"

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/nonton-cli"

test:
	sh tests/run.sh

check:
	sh -n nonton-cli
	sh tests/run.sh
