PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
DESTDIR ?=

.PHONY: install uninstall test check

install:
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 755 nonton-cli "$(DESTDIR)$(BINDIR)/nonton-cli"
	ln -sf nonton-cli "$(DESTDIR)$(BINDIR)/nonton-cli-en"

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/nonton-cli" "$(DESTDIR)$(BINDIR)/nonton-cli-en"

test:
	sh tests/run.sh

check:
	sh -n nonton-cli
	sh -n install.sh
	sh -n install.id.sh
	@test -x nonton-cli || { echo 'nonton-cli is not executable' >&2; exit 1; }
	@if command -v dash >/dev/null 2>&1; then dash -n nonton-cli; fi
	sh tests/run.sh
