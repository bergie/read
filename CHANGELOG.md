# Changelog

All notable changes to `read.rom` are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/); the project has not cut a
release yet, so everything lives under Unreleased.

## [Unreleased]

### Fixed

- Link words rendered as bare underlines: `paint-cell` drew the
  underline tile with an opaque blend, so the tile's blank rows
  painted background color over the glyph drawn a moment earlier in
  the same cell. The underline now uses the transparent blends
  (5/10/15, riding the cell's ink/muted/accent color) that skip
  color-0 pixels; the inverted-cell underline uses blend 4 so the
  paper underline stays visible on the ink fill instead of wiping it
  and drawing ink-on-ink.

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

- Long-document paging corrupted the ROM itself: every module's
  zero-page scratch (`@lay/*`, `@inl/*`, `@rg/*`, `@fnv`, `@doc/a..e`,
  `@pc/*`, `@front-end`) was declared without a pad, so the assembler
  allocated it wherever the write pointer happened to be — inside ROM
  code. The layout pass then overwrote `doc.tal`/`util.tal` code and
  the ring counters lived inside `acts.tal`'s code. All module scratch
  now lives in vars.tal's register file with explicit addresses in the
  free band 0x2700-0x2eff.
- `ring-push` stored the ring entry address as the value and the page
  start as the address (`DUP2 ;rg/p LDA2 STA2` pops the value short as
  the destination), scattering ring pointers through ROM; the stores
  now `SWP2` before each `STA2`.
- `doc-open`'s measure pass read `.File1/success` for the hash-cap
  guard and never consumed the value, leaking a short per slide; the
  cap branch now reads the port itself.
- `doc-ensure`'s in-window fast path trusted a wrapped `SUB2`: an
  offset below the window start computed a large positive difference
  that looked in-window, so the reposition after a multi-chunk open
  "succeeded" with a window that did not cover the document start.
  The compare is now guarded by a real `off-lo < ws-lo` check, and the
  hi-word delta compares the actual low bytes of the hi words
  (`;doc/b LDA` reads a `$2` var's high byte — Uxn stores shorts
  big-endian — so every byte access to a 32-bit component var now
  addresses the low byte explicitly).
- `doc-ensure`'s reopen path assigned `ws` from `doc/c`, which the
  skip loop had just consumed down to zero, sending later slides to
  the wrong file region and doc-peek into phantom EOFs (the white
  pages); the chunk base is recomputed from the parked offset.
- `page-count`'s estimate dropped the size high word (`;doc/size-hi
  LDA` reads zero for values under 0x100) and its span scratch was
  clobbered by the walk's own `o32-lt`; it now estimates from two
  first pages' spans with walk-safe temps, giving ~200 for a 216-page
  spec.
- Page-up rendered the first page: `ring-push` advanced the entry
  pointer by one byte (`INC2`) instead of two, so the hi short
  overlapped and zeroed the lo short's low byte, and `ring-pop`'s
  `#00 SWP` after an `LDA2` leaked the hi byte out of the entry
  address computation (losing the ring base), double-decremented the
  count and read the hi word's high byte. One entry is popped per
  turn now, and the page indicator follows the popped page.
- `o32-zero` OR-ed the wrong bytes of its two shorts (`SWP2 ORA #00
  EQU`), leaking three of its four argument bytes into every caller.
- The register-file bands overlapped: the link block (19 bytes at
  0x2e90) ran into the pg/rg block at 0x2ea0, so link/f and link/g
  shared bytes with pg/a and pg/lo; the blocks are re-spaced.
- `inline-flush`'s link registration pushed a stray `#00` byte before
  the arena length, so `link-add` parked the target pointer
  byte-swapped and the hitbox kind landed one byte off — every
  registered link target was garbage.
- `dec-store`'s split loop stored the remainder with a byte `STA`
  while the value was a short, leaking one 0x00 byte per digit into
  the indicator painting.
- A whole-program audit now verifies every routine's measured net
  stack effect against its declared signature: all 52 reached during
  a load-plus-paging session match (the one flagged fall-through,
  inline-put into inline-put-st, is by design).
- Link hitboxes were unusable: `inline-put-st` parked its style
  address in `inl/tmp`, clobbering the capture buffer's first bytes;
  `link-add` read the hitbox count's high byte (always zero), so the
  capacity check never rejected and entries past 64 overwrote the
  link arena; the entry's y field store advanced by one byte; the
  entry's offset field stored the capture-source pointer instead of
  the arena cursor; and `link-hit-find`'s scan compared against the
  count's high byte too, so it never terminated (the stack filled
  with id bytes and the mouse press overflowed). The activation's
  entry math used an `OVR` that could only reach the table literal's
  own bytes, deriving a garbage hitbox address.
- Links now register, hit and activate correctly: the URL toast
  shows the full https target.
- `front-end` overlapped `pc/ga`'s second byte, so the first paint
  clobbered it to 0x80 and the load never painted page 1; it moved to
  0x2ed2.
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
