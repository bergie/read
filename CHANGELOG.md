# Changelog

All notable changes to `read.rom` are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/); the project has not cut a
release yet, so everything lives under Unreleased.

## [Unreleased]

### Added

- Setext underline headings (`text` followed by a line of `=` renders as a
  level-1 heading in the accent color; a line of `-` renders as level 2).
  The underline line itself is consumed and produces no visual row. This
  deliberately extends the supported Markdown subset: `file_formats.md` §2
  states Setext underline headings are NOT supported (`90K` carries the
  `100K` platform docs verbatim). Multi-line paragraphs only accent their
  last line before the underline; indentation on the underline is not
  recognized. ATX headings remain the primary form and the ToC scanner
  still keys on `#`–`####` only.
- Fenced code block recognition now requires three ticks in a row, the
  fence close is recognized at the start of a line, and block markers
  (`#`, `-`, `>`, `|`, `*`, `+`, digits) inside a fence render verbatim.

### Fixed

- Inline code spans: the opening backtick was consumed by the fence scan,
  which also emitted the lookahead byte as a phantom cell and left the
  code style engaged from the *closing* backtick onward — code spans
  rendered in body ink with everything after them muted, and an extra
  duplicated character led each span.
- Stack underflow in the Setext lookahead scan (flag handling), which
  surfaced as wrapped-stack garbage later in the layout pass.
