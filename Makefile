.POSIX:
.PHONY: all rom test check lint analyze clean run

# read.rom — Volvelle paginated reader (reader.md, 100K; this repo 90K).
# Make + POSIX tools + a stock Varvara VM, nothing else (utility.md 6.3):
# no Node, no npm, no package manager on the build path. Assembles
# src/main.tal into rom/read.rom with the vendored stock Drifblim ROM —
# the same ROM runs identically on every host and needs no C compiler.
# Include paths are project-root-relative; every assembly runs from the
# repository root; the include chain links every module in one linear
# order (each file carries exactly one include, at its end), so the
# stock upstream Drifblim works as-is.

# The build VM: uxncli (the Volvelle console VM), falling back to a dev
# checkout on PATH.
UXNCLI ?= $(shell command -v uxncli 2>/dev/null || echo $(HOME)/.local/bin/uxncli)
UXN2   ?= $(shell command -v uxn2 2>/dev/null || echo $(HOME)/Projects/uxn2/bin/uxn2)

DRIF := toolchain/drifblim.rom
ROM  := rom/read.rom
SYM  := rom/read.rom.sym
TALS := $(wildcard src/*.tal) $(wildcard src/lib/*.tal) scripts/drifblim/core.tal
TESTS := $(wildcard test/*-test.tal)

all: rom

# The 8x16 mono glyph atlas is generated from the vendored binary cut —
# committed source of truth is vendor/volvelle-lib; the generated .tal
# carries the byte stream at its fixed address.
src/lib/font.tal: vendor/volvelle-lib/atkinson-mono-8x16.tal scripts/atlas-bytes.awk
	@{ echo '( generated from vendor/volvelle-lib - do not edit )'; \
	   echo '|e000'; \
	   echo '@font-atlas'; \
	   echo '@FONT-BODY'; \
	   awk -f scripts/atlas-bytes.awk vendor/volvelle-lib/atkinson-mono-8x16.tal; \
	   echo; \
	   } > $@

$(ROM): $(TALS) src/lib/font.tal $(DRIF)
	@mkdir -p rom
	@$(UXNCLI) $(DRIF) src/main.tal $(ROM)

rom: $(ROM)

# The forked assembler is bootstrapped by the vendored stock drifblim ROM,
# then re-assembles itself until the fixpoint is stable (drifblim building
# drifblim — nothing but a VM needed). Include paths resolve against the
# working directory, so the rule runs from the project root.
$(DRIF): scripts/drifblim/drifblim.tal scripts/drifblim/core.tal vendor/drifblim.rom
	@mkdir -p toolchain
	@$(UXNCLI) vendor/drifblim.rom scripts/drifblim/drifblim.tal toolchain/drifblim.rom.boot
	@$(UXNCLI) toolchain/drifblim.rom.boot scripts/drifblim/drifblim.tal toolchain/drifblim.rom.self
	@$(UXNCLI) toolchain/drifblim.rom.self scripts/drifblim/drifblim.tal toolchain/drifblim.rom
	@cmp -s toolchain/drifblim.rom.self toolchain/drifblim.rom || { echo "drifblim fixpoint unstable"; exit 1; }

# Re-assemble and compare against the committed ROM (utility.md 6.3:
# both .tal source and assembled .rom are committed, verified here).
check: $(ROM)
	@mkdir -p build
	@$(UXNCLI) $(DRIF) src/main.tal build/read.check.rom
	@cmp -s build/read.check.rom $(ROM) && echo "Drifblim build up to date" || { echo "$(ROM) out of date — run make rom and commit"; exit 1; }

# TAP suites assemble with the same toolchain ROM and run under uxncli:
# the vendored tap.tal prints TAP lines on Console 0x18 and halts through
# System/state (0x80 ok / 0x81 fail), so the exit code is the verdict.
# timeout bounds a runaway suite.
test:
	@mkdir -p build; rc=0; \
	for t in $(TESTS); do \
		n=$$(basename $$t .tal); \
		if ! $(UXNCLI) $(DRIF) $$t build/$$n.rom 2> build/$$n.asm.log; then \
			echo "FAIL $$n (assembly)"; cat build/$$n.asm.log; rc=1; continue; \
		fi; \
		out=$$(timeout 120 $(UXNCLI) build/$$n.rom 2>&1); st=$$?; \
		if [ $$st -ne 0 ]; then \
			echo "FAIL $$n (exit $$st)"; printf '%s\n' "$$out" | grep -v '^ok ' | tail -5; rc=1; \
		else \
			printf 'PASS %s (%s ok)\n' "$$n" "$$(printf '%s\n' "$$out" | grep -c '^ok ')"; \
		fi; \
	done; exit $$rc

# Module discipline (app.md 8): every .tal module stays under 200
# non-blank lines (comments count). The entry point and the test suites
# are warned only.
# Dev-time static analysis (advisory, not on the build path): the
# pi-uxn linters over the whole include tree — source rules plus
# whole-program stack inference over the assembled bytes. Needs Node and
# a pi-uxn install; skips silently when either is absent, so the
# zero-install build path never sees it. Accepted findings live in
# analyze-baseline.txt (see its header for the triage notes).
PIUXN ?= $(HOME)/.pi/agent/npm/node_modules/@meri-imperiumi/pi-uxn

analyze:
	@if ! command -v node >/dev/null 2>&1 || [ ! -f "$(PIUXN)/scripts/lint.mjs" ]; then \
		echo "analyze: skipped (node or pi-uxn not found; set PIUXN)"; \
	else \
		node $(PIUXN)/scripts/lint.mjs src/main.tal app --baseline analyze-baseline.txt; \
	fi

lint:
	@rc=0; \
	for f in $(TALS) $(TESTS); do \
		n=$$(awk 'NF { n++ } END { print n + 0 }' $$f); \
		if [ $$n -gt 200 ]; then \
			case $$f in \
				src/main.tal|test/*) echo "lint: $$f exceeds 200 non-blank lines ($$n) — warning";; \
				*) echo "lint: $$f exceeds 200 non-blank lines ($$n)"; rc=1;; \
			esac; \
		fi; \
	done; exit $$rc

run: $(ROM)
	@$(UXN2) $(ROM)

clean:
	rm -rf build

