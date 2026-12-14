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
- Long-document loading (documents larger than 64 bytes): the hash pass
  capped its byte count against `doc/size` in a 16-bit subtract that
  wrapped for sizes ≥ 64, hashing the whole 32 KB window per pass and
  stalling the open for minutes; the prefix-hash cap now only applies
  while the document is under 64 bytes.
- `doc-ensure`'s reopen path never re-opened the file, so the read
  cursor sat at the end and the sliding window read zero bytes; the
  path is now re-installed on the File device before the skip reads.
- `str-len` dropped the string pointer (taking `s* -- n^` while every
  toast call site passed the pointer through), underflowing the work
  stack on the open-failure toast path; the signature is now
  `s* -- s* n^`.
- Table rows lost their leading pipe cell (the row dispatch popped the
  byte the content stream still needed), shifting every table row left
  by one cell.
- `page-count` no longer walks the whole document per page — the
  upfront O(pages) full-document scan stalled the load on long-form
  text (22.5M cycles for a 92 KB spec); it now estimates the total
  from one first-page walk's span, and no longer leaks the walk-end
  high half onto the caller's stack.
