# Changelog

All notable changes to `read.rom` are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/); the project has not cut a
release yet, so everything lives under Unreleased.

## [Unreleased]
- The assembler's reference pool gained headroom the same way as the approved rebalances before it: the macros pool `$200` → `$140` (the ROM carries few macros) funds the reference table `$6e40` → `$6f00` (+32 records, the skip rule and the scan cost ~16), dict and syms untouched, one literal per boundary, the RAM envelope constant, the fixpoint holds.
- The reader is compatible with the P35 vouch proposal (proposed, unimplemented upstream): the sidecar parser skips vouch records — the recfile grammar's second record set (`file_formats.md` §4.2), discriminated purely by the `id:` line's `v-` prefix, the P18 tolerance rule applied to record types — so a two-descriptor sidecar (annotations, then `%rec: Vouch` with a vouch chain, the isnad shape) parses with the annotations' slots intact: a vouch never displaces an annotation into a later slot, never counts against the eight-record table, and never paints as a flyleaf note. Interleaved sets (a vouch between two annotations) skip by id prefix too, the descriptor order never matters. And the composer's save keeps the grammar clean in the other direction: when the existing sidecar text carries a `%rec: Vouch` descriptor (the host's writer), the append scan (`ann-w-vouch-scan`, a needle walk over the staged text with the newline pinned so a longer token like `Vouched` cannot false-match) stages the `%rec: Annotation` descriptor before the appended record — the additive `%rec:` rule — so the fresh record opens its own set instead of landing inside the Vouch set where a strict record-set reader would misfile it as custody. The separator rides `s-header`'s head (its first 18 bytes are exactly `%rec: Annotation\n\n`, no second string). The new `vouch-test` suite covers both skip vectors, the interleaved vector, and the scan's four needle cases; reverting the skip rule fails three of its eleven assertions. En route: the vectors stage through a 16-bit length walk (`vec-len`) — `str-len`'s byte counter wraps past 255 and the two-descriptor vector exceeds it, which is why the first probe run truncated mid-record.
- The works.tsv skip-path defect was two one-instruction stack bugs, not the fork: the slug's slash branch entered with a stray `POP` on an empty stack (the `EQU` consumed the char and the `2f`, the `JCI` the flag), which underflowed the whole commit vector on the strict machine before the annotation loader ran — and the slug's finalize fed a `SUB2` result to a byte store, leaving the length's high byte to compound through every later push. On a stock VM the wrapped pointer self-heals, which is why the slashed slug vector in work-test passed, and the real-vault drive never saw either: the journal document's table match skips the slug entirely. With both gone the open completes on any document: the sidecars load, the fallback URI derives (`work:local/big-md`, the dot folded, no author), the index opens with the record. The skip path runs with a fixed stack offset — work 4, return 10, unchanged across a drive of twenty page turns, the drawer, the index cycle, ten margin cycles and two backs — a settled baseline the old sweep's `rst 10` already carried, not a compounding leak; the match path runs at zero. The baseline's frames (the doc-load's call chain plus one `menubar/draw-body` frame) are the next slice's ledger.
- The reader now persists its view state (app.md 7.4, reader.md 5.3, 11.8): the reading position rides `var/cache/pos/<doc_hash>.pos` — `<byte_offset>⇥<total_bytes>⇥<mtime>` written in one File write on page turn, debounced two seconds of frames, and flushed immediately at exit; the open restores it through the same seek machinery the deep links use, but only when the file's stored total matches the measure pass's size, the staleness signal this VM can honestly observe (the File device's stat detail chars carry the size only, so the mtime field writes 0 and is never trusted — a stale or missing file falls back to the first page silently, and a `+cursor`/`pPage` request still wins over the restore). The margin mode rides the `read.state` snapshot as one `key: value` line, saved on every `m` press and restored at boot before the first paint. The machinery: `src/persist.tal` holds the 32-bit decimal pair (the store's decade table and the parse's double-carry ladder, both riding the o32 helpers), the pos path builder (the hash's sixteen hex digits through the record id's verified layout), and the debounced tick; `persist2.tal` carries the load/validate and the state file. Eight assertions in the new persist-test cover the zero case, the 91,689-byte journal's size, the past-64K offset, the parse round trip and the file round trip through the real File device. En route: the separator tab (0x09) passed the parse's digit-range check and inflated the offset field ninefold; the decade table's bytes were written with the `#` rune, assembling LIT2 opcodes into the table; the store's second call double-advanced the cursor because the routine already leaves it at the digits' end; the parked offset lived in cells the second field's own scratch clobbers; and the state file's key compare used a full-string equality that rejected the prefix it must match.
- The index overlay's paint hook was broken exactly the way its author fears hooks: the `?&idx-paint` conditional's fall-through landed on the `;idx-paint JSR2` below it, so the overlay painter ran on every closed-index repaint and the reader rendered nothing (zero ink pixels on a real drive; the flyleaf's restored mode masked it until a page drive). The overlay's painter is the jump target now, with the closed-index fall-through riding through the drawer and the leaf checks to the page. The ink count on the real drive matches the committed build's page render, and the page turns, the toc jump, the ring push and the tick's debounced write all run with zero stack residue.- The assembler's RAM wall is down and the annotations index landed (reader.md 11.8, `a`; the §11.4 `section:` stamping rides with it). Headroom came from three app-side levers and one follow-up to the approved pool rebalance, with no change to the fork's cell model: twelve scope prefixes shortened to the code base's own 2–3 letter style (`layout-run/` → `lr/`, `link-activate/` → `la/`, `acts-key/` → `ak/`, `inline-byte/` → `ib/`, `annot-field/` → `fld/`, `norm-byte/` → `nb/`, `work-resolve/` → `wr/`, `open-parse/` → `op/`, `sel-plumb/` → `sp/`, `prompt-kind-prefix/` → `pkp/`, `annot-search/` → `as/`, `work-slug/` → `ws/`) — 2,602 dictionary bytes, ROM byte-identical (`make check` proves the committed ROM re-assembles exactly); the fork's pools rebalanced on the same terms as the user-approved capacity fix (the dictionary `$5800` → `$5400` funds the reference table `$6c00` → `$6f00` and the symbol table `$2800` → `$2900` — one literal per boundary, the ROM image unchanged, the fixpoint holds); and the discovery that the reference table only ever records *forward* references (get-type pushes a record only while the symbol is undeclared — backward references resolve as they emit), so the index include now rides last in the chain and its calls into the modules above resolve immediately: the landing costs 4,364 of 4,736 reference records where the parked estimate assumed 4,750. Margins after landing: dictionary 284 bytes, references 372 records, symbols 38 labels. The two oversized modules split at routine boundaries into chained parts (`annot-index`/`annot-index2`, `ann-w-fields`/`ann-w-fields2`), byte-identical as always.
- The relocation that goes with the index exposed a live collision the committed tree already carried: the work cells (`|8c90`), the stat landing (`|8d20`) and the page ring (`|8d30`) were org'd into the vocabulary block's span — main.tal emits the vocabulary *after* vars2, so the vocab's strings stomp the work cells at assembly time (the composer verified its id hash against the vocabulary's own strings), the doc-open's four stat bytes corrupt a cat-doc entry, and every ring push writes over the bar's category tables (`cat-quiet` through `cat-hl`). The whole cluster now lives in the free gap after the layout rows (`|a3f8..|a6a3`), with the index and section cells joining it; the runtime drive confirms `rg/n = 1` after a toc jump with the category tables intact — the first time the ring's push has actually executed against the real ROM, since the old interaction sweep drove the drawer with `t`, a key the reader has never bound (the ToC opens with `c`). bar-test also gains its missing `cat-index` table: the wiring's `&idxcat` branch referenced the vocabulary block the suites never include, one dangling forward reference poisoned every later reference in each test build to 0xffff, and the harness's `tap-putd` call landed on zeros after the plan's `1..` — the suites reported PASS with zero assertions.
- Residual, resolved: the assembler's RAM wall that parked the index (the pools exactly full — the app's 1,640 labels cost 22,505 of the dict's 22,528 bytes, refs ~4,558 of 4,608, a 60,437-byte envelope) fell through the renames, the rebalance and the forward-reference discovery recorded above; the parked estimate's numbers live here as the record of what the wall was.- The page history ring moved out of the code image (`0x6a90` → `0x8d30`, the free gap after `stat-buf`) — the one live RAM-layout fault, found by driving the real ROM and watching bytes: the runtime buffers were declared inside the code image's address span (the RAM is exactly full, so the buffers overlay code that the image preserves and the runtime reuses), which mostly works because every consumer re-derives its data — the toc re-streams per page, the regex re-compiles, links re-scan per open. But the ring's four-byte entries are written by *every page turn*, and the old slot sat on the vendored regex's hottest compile path (`c-char`/`alloc-lit`/`push-next`): turn two pages, open find, press Enter, and the compile executes ring bytes instead of its own JMI, underflows, and leaks the call frame (+6 return-stack bytes) — the long-attributed "+2 per repaint" and the Esc-in-highlight fault both traced to this family, plus one real bug of its own: the highlight dispatch's fall-through popped the key before re-dispatching, so any highlight-mode key outside `hjkl`/`s`/`p`/`e` faulted on an empty stack. The pop is gone and the whole interaction sweep (page turns, back, toc jumps, find, goto, highlight, Esc, snarf, plumb, compose, save, margin cycles) now runs with zero stack residue. Still latent, documented here until a RAM-map pass: the docstack and hitbox tables still overlay the regex's cooler code spans, tolerated by the same re-derive discipline — a toc jump or a mouse click followed by a find walks the same risk the ring did.- Every module now fits the 200-non-blank-line gate (`make lint` passes; CI green). Twelve oversized app modules and the assembler's core split at routine boundaries into chained parts (`<mod>.tal` ends with the `~` include of its continuation, so main.tal and every suite pick the parts up with no include-list edits): layout into cell/run/run2, paint into view/misc, anncapture into snarf/plumb, plus inline, acts, links, prompt, doc, pages, vars, ann-writer, flyleaf and the drifblim core (opcodes/refs/stdlib). Each split verified by byte-identical ROM assembly — the chained include lands the part at the same stream position, so no code moved. The assembler's fixpoint holds through its own split.
- The composer's records now bind the document's work identity (reader.md 11.2): the id hashes the resolved work URI instead of the v1 placeholder (`work:bergie/test-docs`), so the same passage anchors the same `h-` id in every writer and the host's upsert dedupes. The resolution rides 11.2's ladder — the binding table `var/cache/works.tsv` (rows `work_uri⇥vfs_path⇥title⇥author`, read whole into the spool at open, the row matched on the vfs path) with the unpublished fallback `work:local/<title-slug>` (the host's own unknown-author shape: the stem lowercased, every non-alphanumeric run folded to one hyphen, ends trimmed). The sidecar header carries the resolved `work:` and `author:` (previously a truncated literal), and the record gains the §11.4 per-record `author:` when known. The new `src/work.tal` holds the resolution and the slug; `work-test` covers the slug's fold and trim vectors. En route the composer's save broke twice, both my own doing: the fresh header staged into the record's staging buffer (it now stages straight into the rewrite base), and its length subtracted the wrong stage head — a negative total wrapped the write to 28 KB of padding. And the vault drive exposed a latent landmine, not mine: `doc-open` stat'ed the file into the raw literal `#5900`, which in today's layout sits inside prompt-key's `?&room` conditional — the four stat bytes silently rewrote the key gate and every compose-line keystroke died. The stat lands in a named `stat-buf` cell now; the code-base's other raw buffer literals were grepped and this was the only one.
- The reader now reads a real vault's sidecars (interop with the deployed host writer): the sidecar path builds the document's stem — `notes/journal/2026-12-01.md` mirrors to `sys/annotations/notes/journal/2026-12-01.rec` — instead of appending `.rec` to the full name, matching the obsidian plugin's writer; one shared stager (`sidecar-stage`) serves both the loader and the composer's save, copies dir + stem + `.rec` into the spool with the NUL at the stem, and the loader passes its own directory through so the margin layer mirrors its own tree again. The `%rec:` descriptor block no longer counts as a record: the closer counts only blocks that staged an `id:` field (the descriptor's work/title/author never do), the first such block drops uncounted and flips the header once, and the marker clears at every close so a sidecar's trailing newline cannot double-count an empty slot. Verified against a live vault: one record parses, resolves through the doc_hash fast path, the gutter marks the annotated row, and the flyleaf counts it under `(none)`. The annot-test grew no new assertions — the existing 19 cover the descriptor and both records.
- The flyleaf (margin mode 2, reader.md 11.8): `m` now cycles the reading view on ↔ off ↔ flyleaf. The leaf is the margin's summary face: the mode heading, each unanchored note record as one `kind: body` line (the body clipped so the whole line fits the 38-column text row — the cap parks in the `tmp/i` scratch cell, never on the stack), and the anchored records rolled into per-section counts under the sections heading; records without a `section:` field group under `(none)` until the record writer stamps it. `Esc` closes the leaf back to margin on — its bar entry renders like the drawer's ` Close`, the menubar's single-glyph key presentation — and the bar's leaf category carries the cycle's return. The leaf borrows the link arena's cells for its line stage and group table (the orgs live in vars.tal; orgs inside flyleaf.tal desynced the include stream) and rides the margin's paint path. Three defects fell out en route, all found by driving the real ROM: the margin dispatch's two-branch compare chains were asymmetric (the first `DUP`'s copy survives its `EQU`, the second consumes the mode as its own operand), so the leaf branch and the fall-through ran on an empty stack and the second `m` press trapped on garbage; the body clip passed its cap on the stack but the loop read the scratch cell, copying nothing; and the kind walk incremented the pointer cell's address instead of the pointer it holds, with a stray `POP` dropping the walk index. The differential test also settled the fork question: this source assembles byte-identical under the fork and under pi-uxn's independent assembler, so the "label lag" behind the landing pads and the earlier residuals' fork attribution was a stale `.sym` file misreading all along — the fork records labels correctly, the flyleaf's pads came out as dead code, and the +2/repaint leak needs a fresh diagnosis.
- The bottom bar's stale ink had a real root cause and it was not the erase: the vendored menubar draws its glyphs through its `menubar/blend` cell, whose default `0x01` is a background-layer sprite, while the reader's whole paint convention draws and erases on the foreground layer (sprite `0x40`) — no fg erase ever lifts bg ink, so every shorter bar left the previous bar's glyph bottoms on screen (the latent `m Onf` tail on every category switch, and a six-glyph tail under the leaf's two entries). The fix is ROM-side through the menubar's designed override point: boot stores `0x41`, and the vendored lib is untouched. The solid clear tile is also 8x8, so every 16px-cell clear now draws it twice — the bar row's clear loop and `paint-clear` both cover the cell's lower half, and a repaint that leaves a cell empty no longer keeps the old glyph bottoms. bar-test grows to 15 assertions with the leaf bar; all suites green.
- Fork capacity fix (user-approved): the reference table grew from `$5c00` (3,925 records) to `$6c00` (4,608) on space taken from the dictionary's slack (`$6800` → `$5800` — the dict holds only label names, ~15K used of 26.6K). The app sat within ~150 references of the cliff; the composer and margin slices had been grazing it. The table shift flows through exactly: refs land at 0x6beb–0xd7eb, syms keeps `$2800` and ends flush with rom/mem. The fixpoint rebuild verifies byte-stable self-assembly.
- The margin mode cycle (`m`, reader.md 11.8): the reading view cycles margin on ↔ off. Off hides every annotation marker — the gutter glyph gate sits in `paint-gutter`, the underline gate in `lay-cell`'s span block, so the layout itself stops marking. The bar carries the state: the reading category's `m` entry shows the mode the key picks (`m Off` while on, `m On` while off), through a second vocabulary table the draw-time category pick consults. The flyleaf state lands with its slice. The bar row now clears before the menubar draws — a shorter label's stale cells must not survive the redraw (this also fixes latent stale ink on every category switch). To fit all six reading entries in the 38-cell bar row, `/ Search` renders as `/ Find`; the key and behavior are unchanged. Landmine confirmed en route: a test build's code crossing the first static org (the ring at 0x6a90) dies at runtime when ring writes clobber the overlapping code — toc-test's toc cluster now assembles first in that suite, well clear of the orgs; the same wall awaits the app's code growth.
- The annotation composer (reader.md 11.8): `e` in highlight mode opens the prompt bar as a compose line. The kind token is the line's own prefix (`highlight: `, one of eight kinds), so the pending record's kind is always visible; `1`..`8` re-pick the kind and the typed text rides through the spool buffer. `Enter` saves through the record writer — an empty body saves a pure highlight — clears the selection, and toasts `Mark saved`. The composer's routines live in the new `src/composer.tal` (prompt.tal stays under the 200-line cap). The timestamp builder now writes its digits into a real buffer (`fmt-a`) instead of through a pointer cell whose self-referential store the fork assembler's label lag turned into wild writes into the code region; the gutter's waiting-row skip pops its leftover byte. Test suites stub the composer's three entry points (`prompt-open-annotate`, `prompt-kind-set`, `composer-save`): the tests do not include the composer, so its references were invalid, and the fork's resolution pass aborts at the first invalid reference — every later forward reference (all of the tap harness's) then emits 0xffff while the build still exits 0, so six suites died silently on their first forward-ref use at a build size that had passed before.
- Snarf (`s` in highlight mode, HIG 5.3, app.md 4.3): the selection's normalized text writes to `.snarf`, the universal clipboard the two readers share with edit — the selection's second purpose beside the highlight save, purpose-agnostic per 11.8. The normalize machine streams: a 240-byte window parks at io-stage, the span's bytes feed one by one, and every full window flushes — the first slice replaces the file, the rest append (edit's snarf-write-gap chunking), so a selection larger than any single buffer copies whole and the clipboard's 4096-byte cap governs instead of the record anchor's 80. Reaching the verb needed the mode model's missing edge: `h` from cursor mode now starts the highlight at the cursor (the anchor drops where the user parked it — not always the screen's first letter), while `h` inside the highlight still extends left; before, the movement dispatch claimed `h` in both selection states, so the keyboard could never reach the highlight state at all and `s` fell through silently. The bar's highlight category gains the `s Snarf` entry.
- Plumb (`p` in highlight mode, 11.8, SPEC.md 2.3): the selection's raw text goes to `sys/plumb` in one write — the dispatch rung beside snarf's copy rung. The destination follows edit's plumb-scheme rule: the raw span's head opening with a scheme (1..10 letters then a colon, never walking past the span's end) sends `to:<scheme>` with the whole selection as the free-form body; otherwise `to:edit`. The body clamps to what the 512-byte spool stage still takes (edit's own body clamp); a write failure toasts `[ NO PLUMB ]` and the ROM continues standalone (E5 degrade); an empty selection toasts `Nothing selected` and writes nothing. The bar's highlight category gains the `p Plumb` entry; the bar-test asserts the category with both verbs.
- The bar renders at the reader's own 8x16 body cut (menubar set-scale 1), not the 8x8 step: the reader's atlas indexes glyphs at 16-byte stride, so the 8x8 setting read the wrong tiles and drew garble. The toolkit menubar also drops the category pointer its `ORAk` keeps on the taken path at `draw-done` (22/22 menubar assertions, zero leaks under the toolkit's harness).
- Residual: the fork-assembled reader integration leaks two working-stack bytes per repaint through the bar's draw path, which the save flow's deep call chains turn into a working-stack overflow. The toolkit menubar passes all its assertions with zero leaks under both assemblers, read's pre-menubar bar drew with zero residue, and micro-tests exonerate the fork's conditional math byte-for-byte — the divergence sits in the fork's emission in this include context, the same defect family as the layout-carve corruption. The fork fix closes all of them at once; until then the annotation save can fault on real hardware after many repaints.
- The bottom bar is the toolkit menubar (HIG 7.8, reader.md 5.5): `vendor/volvelle-lib/menubar.tal` renders the vocabulary block that was already in the manifest format, driven through the same `paint-bar` hook — the category still resolves at draw time from the view state, the menubar picks the atlas, and the reader's 8x16 sprite auto-advance is restored after the bar draws. The bar renders at the body cut's 8x8 step with the atlas pointer stored after the font include (a forward absolute ref across the font org desyncs the fork's pass-2 patch table, so the boot reaches it through a routine assembled after the include). The toolkit menubar gained the per-entry key-glyph presentation (key glyph, space, then the label — volvelle commit 34f0082), so read and edit now render one bar language: the same letters the user press, then the verb. The old table walker (`bar-draw`'s body) and its cells are gone; `bar-cat`'s five-way pick keeps its contract, now with nine assertions in `bar-test`. Dispatch (the manifest entries' routine field) stays reserved for v2; the bar is render-only.
- Residual, the fork's label-recording family: the fork-assembled integration leaks two working-stack bytes per repaint through the bar's draw path — the toolkit menubar itself assembles and passes all 22 assertions with zero leaks under both assemblers, and read's pre-menubar bar drew with zero residue, so the divergence is the fork's emission in this include context, the same defect family as the layout-carve corruption and the dispatch landing pads. The fork fix closes all of them at once.
- The annotation save pipeline works end to end for the first time (reader.md 5.7, 11.3, 11.4): `Enter` in highlight mode captures the selection, composes the 11.4 record (id, created, offset, prefix, anchor, suffix, kind, doc_hash, body), appends it to the mirrored user sidecar through one File write, re-parses and fast-path-resolves the new record, and the span paints immediately. On reopen the sidecar loads, the record resolves through the doc_hash fast path and the span paints again. The save had never worked: the `anncapture` split had severed `ann-w-puts`'s body from its head (the orphaned `&loop` bound to the previous file's last head — the same silent cross-file sublabel rebinding that broke the parked layout carve); the header length cell held `#` runes, which assemble as LIT instructions, not raw data, so the fresh-header copy copied 128 garbage bytes; the field-label strings (`created:`, `offset:`, `prefix:`, `anchor:`, `suffix:`, `doc_hash:`, `body:`) lacked their NUL terminators, so each field staged the rest of the string table after it; `hex-store`'s shift computed with a byte `MUL` feeding a short store (every hex digit rendered the value's low nibble); `ts-pad2` and the kind stager parked their byte on the return stack in the wrong order relative to `STA`'s address-first pop (timestamps read garbage, tokens staged as NULs); the record's offset-presence guard read the start's high word, which is zero for any offset under 64 K, so every fresh record missed the fast path and fell into the anchor search; the search's candidate compare popped two phantom address shorts per candidate; `norm-from` leaves its buffer unterminated, so the staged suffix (and anchor) ran into stale buffer tails and the embedded NULs terminated the parse before `kind` and `doc_hash`; the kind line's `kind:` key was never staged; the composer's scratch cells sat inside the `annots` record table (every parse clobbered composer state and vice versa — they now live in the free gap after the table); and the gutter's waiting-row skip popped a byte off a short leftover, one leak per glyph row. All suites green; nav 47/47; the reopened-document paint is clean.
- The fork's label recording lags the emitted code by three bytes after a conditional (the JCI math in `core.tal` checks out byte-for-byte; the divergence is between the recorded label address and the true code position). The record dispatch's handlers carry a three-byte net-zero landing pad (`#00 POP`) that absorbs the early landing; without it the dispatch underflows. With a corrected fork the pads are dead code and must be removed. The `.sym` file's addresses for this region run ahead of the real code (up to 0x100), so symbolized fault sites there lie — byte-pattern searches are the ground truth.
- Context bar categories now follow every view (HIG 7.8, reader.md 5.5): the vocabulary resolves at draw time from the view state (`bar-cat`: prompt over drawer over walking-over-settled over highlight over reading), so no state change needs to call the bar — every state change repaints and the repaint picks the right verbs. Five categories: reading (c ToC / g Go / / Search / b Back / q Quit), drawer (Esc Close / Space Page / 1 Jump), walk (Esc Abort), prompt (Enter Accept / Esc Cancel), highlight (Enter Save / Esc Clear / h Off). The old toc-bar hook and its boot wiring are gone; `bar-test` asserts the pick under seven state combinations.
- The header indicator now carries the page ratio, `p. 3/14 · 21%` (reader.md 5.5): pure 16-bit math (`ord × 100 / total`), clamped at 655 pages, skipped when the total is absent — and the alignment length now counts the slash it previously missed. The middle dot degrades to a space on the compact atlas cut (unmapped bytes clamp to blank).
- Forked-assembler landmines found while building the bar test, documented here because the fork is vendored (fixing it is a user decision): (1) an invalid forward reference does not merely stub itself — every label reference recorded after it in the same build can resolve to 0xffff, so one missing definition can silently corrupt unrelated modules; (2) the `=` rune (raw absolute, no patch record) plus a zero-page head rewind interacts with reference resolution so that subset builds (tests) can emit 0xffff for labels the full build resolves fine — tests including manifest-bearing modules need the vocabulary block placed after an explicit org in the free gap (`|8c90`), never after `vars.tal`'s doc-window reservation (whose 16 KiB stride wraps the assembler's head past 0xffff); (3) absolute references emitted from code assembled above ~0xf000 can come out as 0xffff in subset builds — keep referencing modules below 0xf000.
- More forked-assembler evidence, from bisecting the layout module split (fixing it is a user decision): a mid-chain include of a file that defines only a trivial routine assembles clean, but adding the same split with real label references corrupts the fork's reference table — one ref resolves to garbage (the error prints a name pointer into the assembler's own `dict/bytes` message string, not a source label), the emitted ROM diverges from the pre-split build across ~17,800 bytes, and the subset ROMs exit after ~68 cycles with no output. Both a single moved file (the span registers) and the full five-file split reproduce it; the trivial-include control does not. Restoring the single-file `layout.tal` restores the green build. Diagnostic artifacts: `/tmp/annot-base.{rom,sym,log}` vs `/tmp/annot-new.{rom,sym,log}` (a fresh pre/post pair for the failing include), `/tmp/layout-carve/` (the five-file split, restructured into self-contained handler routines — the code shape is believed sound, the fork is the suspect).
- Stack-leak fixes (real-hardware WST growth — the harness restores stacks at BRK, so these never faulted in the suites): the dash line's fall-through into the rule scan kept the dispatch byte and its look-ahead on the stack forever (one byte per dash line per layout — 45 bytes on a single digit jump across a 22-page seek); the drawer entry's pre-numbering x/y/style computation was orphaned by the quick-select numbering and pushed three dead bytes per entry row; and both prompt openers popped the length with `NIP2` against `str-len`'s 3-byte result — the byte-count cells then ran on garbage and the prefix copy overran the prompt buffer. A token-attribution tracer (push/LIFO-pop replay over a full eval, leftover tokens = leaks) pinpointed all three; every interaction in the audit sweep now leaves zero stack residue.
- Context verb bar (reader.md 5.5, HIG 7.8): the screen's bottom row now renders the active view's verbs — key glyph then label, the same letters the user presses — so every command is visible, not only reachable. The vocabulary lives in a per-category manifest table (`cat-doc` for the reading view, `cat-toc` for the open drawer) and the bar follows the drawer's state through the `toc-bar` hook; the paint path draws it through the `paint-bar` hook so the suites (no vocabulary) still assemble. To carry the bar's code the static regions re-laid: the ring shrunk to 128 four-byte entries (the cap constant moved with it) and the annotation records trimmed to 8 slots (the slot cap in `annot.tal` moved with it) — the layout now keeps 384 bytes of slack between the code's end and the ring, where bar-draw's tail previously executed straight into the ring's data.
- Document window fixes (they broke every read past the first 16 KB
  of any document larger than 32 KB): the reopen path's chunk base
  masked only bit 14 (`#4000 AND2`), so offsets at or past `0x8000`
  collapsed the base to zero and the skip loop discarded nothing —
  the window content then sat `0x8000` ahead of `ws`, walks stopped
  at the first mis-served byte, and back-window seeks served stale
  bytes. The base now masks the low 14 bits (`#c000 AND2`) in both
  the skip countdown and the `ws` write. The slide path also accepted
  offsets up to `ws+0x8000` while its new window only spans
  `[ws+0x2000, ws+0x6000)` — the reload now checks the offset against
  that ceiling with a 32-bit compare and reopens past it. Backward
  seeks (an offset below `ws`) can no longer be served by the
  forward-only slide and reopen instead. A 21-assertion `win-test`
  writes a real 0x8400-byte fixture file and checks `doc-peek` across
  every window edge (`0x3fff/0x4000`, `0x7fff/0x8000`, the last byte,
  past-end, four backward seeks, and a 17-offset sweep).
- ToC drawer (`c`, reader.md 5.4 — `t` is the host font-scale
  chord, so the drawer binding moves off it): the drawer opens over the content
  region, streams the document from byte 0 collecting ATX heading
  lines (`#`-`####`, the run's length capped 4, a space or line end
  follows the run), one frame-budgeted slice per screen vector tick —
  the full heading list is never buffered, every drawer page
  re-streams, and Esc aborts a mid-walk pass. Entries park
  nine-per-page in a 36-byte stride: off-hi, off-lo, level, then the
  NUL-terminated text (32 chars); the indentation follows the
  heading level and the entry holding the page's start byte renders
  inverted. `1`-`9` (or Enter on the cursor) jumps to that heading's
  page with the origin riding the ring, so `b` returns to where the
  drawer was opened; Space/b page the drawer; Esc closes. A walk's
  page with no entries steps the ordinal back. The walk shows
  `scanning NN%` on the title row (the percent's step derived once
  per pass from the size, then thresholds advanced by the cursor).
  The drawer verifies end-to-end on the machine for the small
  fixture, and the drawer verifies end-to-end on the machine (the
  offsets match the fixture's headings byte-for-byte) and a 16-assertion `toc-test`
  covers the walk, the entry parking, the page-turn math, the
  percent step and the keys.
- RAM layout re-laid (the reader.md 5.1 drift): the code grew past
  its §5.1 budget and spilled into every static buffer — the ring,
  the docstack, the hitbox, the link arena, the span and ledger
  tables, the staging buffers and the first bytes of the docwin all
  overlapped code, so runtime writes (ring pushes, doc loads)
  silently corrupted routines that happened to live there. Buffers
  and the register file now sit above the code; the document window
  shrinks to a 16 KB power-of-two chunk (doc-open's chunk reads and
  doc-ensure's slide math follow), and the font atlas moves out of
  the window to sit below the buffers. The ROM file drops the buffer
  gap padding and shrinks accordingly.
- Test include chains completed: the annot/bal/lay/loop suites
  referenced normal/recfile/regex/toc modules their chains lacked,
  and the fork assembler masked the failures as `Reference invalid`
  warnings (the silent 0xffff hazard). The stock assembler now
  validates the chains; the suites also gain the DateTime and File2
  device declarations the annotation code paths touch.
- The bottom prompt bar (reader.md 5.4, partial): `g` opens the go-to
  page line, `/` the search line — one line editor on the bottom
  indicator row, append-and-backspace with the prefix guard, Enter
  runs the mode's action, Esc closes. The goto takes an ordinal
  (pages-goto widened to a short ordinal, the indicator follows) or a
  `N%` tail (the 32-bit size times count over 100 through the 64-bit
  block helpers, the straight seek); the origin's page start pushes
  onto the ring before any jump, so `b` undoes it. The search line
  compiles with the vendored regex module (reader.md 5.4 — vendored
  from the editor bundle, the recoverable-error patch included) and
  runs against the NUL-terminated window; the match span seeks the
  view. The prompt captures the keyboard while open, reader.md 5.4.
  The prompt verifies end-to-end on the machine for small documents
  (the percent seek, the ring undo, the search's pattern persist);
  verified end-to-end on the machine against both fixtures: the
  ordinal goto lands on the page start (286 for page 2), the percent
  seek lands mid-document, the search seeks to the match's page, and
  the ring undo returns on every path. The search's remaining fault
  was a byte/short imbalance at the persist's mem-cpy (the length
  passes as a short), fixed; the seek's target passes the match's
  32-bit pair; the zero-candidate branch in the walk-back pops its
  carried cur-lo. The search's origin now rides the ring (the
  `b` undo verified). The suite include chains also deduped and completed (the
  fork's include-resume breaks on duplicate sibling includes, and
  several suites were silently resolving missing modules to `ffff`
  — the fork errors on neither; flagged). The hazard is now concrete:
  in the `win-test` build every label declared after the body's last
  section resolved two bytes low (the head lagged two bytes), so
  references silently landed on neighbouring cells — the test now
  avoids test-local label blocks and rides the register file
  (tmp/*, fmt-b), which every read-family build resolves correctly.
  5/5 suites green; ROM 58,956
  bytes.

### Added

- The deep-link contract (reader.md 5.8, 10, 11.8). Activating a link
  resolves its target. A `#slug` anchors internally (a toast stub until
  the ToC slice). An `http:` or `gemini:` target toasts the URL until
  the fetch machinery lands. Any other scheme dispatches verbatim as
  the `to:` slug. A relative path opens against the current document's
  directory. A relative target under `notes/` that does not exist
  escalates as the keyed open request `to:edit` plus `path:`. One
  message makes one File write to `sys/plumb`. A bare Varvara host
  without a `sys/` tree toasts `[ NO PLUMB ]` instead. Existing
  relative targets push the current document onto an eight-entry
  document stack and open. Backspace pops it and restores the page.
  The `q` key exits through the bare exit plumb `to:<return>`. The
  return slug defaults to `launcher` and the open request's `return:`
  key overrides it. Inbound deep links arrive as console argv and as
  the host-written `open` file. The loader consumes and deletes that
  file at reset. Its `path:`, `cursor:`, `page:` and `return:` keys
  feed the loader, the seek and jump, and the exit slug.
- The annotation capture side (reader.md 5.7), in progress. The `h`
  key enters highlight mode: the selection starts at the page's first
  cell and the arrow buttons walk it by word (the separators skip
  between runs). The live selection paints inverted through the same
  span machinery the records use. `Enter` captures the selection (the
  11.3 anchor normalization, the deterministic fnv id, the kind
  selector at `highlight`), stages the 11.4 record text, appends it to
  the mirrored sidecar through one File write, and re-runs the parse
  and resolve so the new span paints immediately. `Esc` clears the
  selection without saving. The write lands: the sidecar file is
  created with the recfile header and the record appends. The record's
  field values and the save's double-fire still need a debugging pass;
  the composer's body editing and the selection menu (11.8) land with
  their slice.
- The annotation read side (reader.md 11). The loader hashes the file
  head for `doc_hash` (the 11.3 staleness identity, cycle budgeted at
  64 bytes as v1). It reads the two mirrored sidecars
  `sys/annotations/<relative-path>.rec` and `sys/margin/<
  relative-path>.rec` and parses their recfile records into a fixed
  16-record table. The 11.3 normalizer reduces the Markdown subset to
  normalized plain text (emphasis and backticks strip away, the
  heading and quote markers strip at the line start, `[label](target)`
  reduces to `label`, curly quotes map to ASCII, en and em dashes map
  to `-`, whitespace runs collapse to one space, and the stream trims).
  Resolution takes the fast path when the record's `doc_hash` matches
  the open file and its `offset` sits in the first window: the byte
  slice normalizes to the anchor's normalized form. The fallback walks
  word starts and scores candidates against the record's normalized
  `prefix`. Records that match nothing flag unanchored and stay.
  Resolved records mark spans that paint an underline in the cells and
  show the kind's glyph in the 1-column gutter (the 11.5 sheet of
  eight 8x8 tiles, compiled into the ROM). The author layer picks the
  underline style: solid for user and shared marginalia, dotted for
  agent marginalia (11.7).

### Fixed

- A whole-program stack-effect audit (the pi-uxn static linter, run
  over the assembled ROM) surfaced six working-stack leaks, all fixed.
  `paint-cell` leaked the style byte it loads for the mask checks on
  the annotation-underline path; `paint-title`'s tc loop merged its
  two exits with different depths (the byte-limit exit drained its
  byte, the NUL exit did not); `word-kind` leaked the style byte on
  the image-word path; `view-setup`'s width clamp leaked the incoming
  width on both clamped branches and its height clamp leaked the
  incoming height on the clamped branch; `open-parse` leaked the
  checked byte on the colon path, at `v-end` and at `done`, and the
  key loop's trailing `POP` popped a byte the second `EQU` had
  already consumed (one byte per key character — a 30-character path
  leaked 30 bytes per open); `doc-ensure` leaked the delta byte into
  `reload` and its window-advance carry stored a stale high byte
  instead of the computed carry (the 0x8000 bit of `ws-lo` never
  reached `ws-hi`). `hex-store`'s stack comment now says `len*` —
  the routine returns a short and every caller popped two. 5/5
  suites green; ROM 58,956 bytes.
- NUL terminators written after a computed address pushed the address
  before the value. The `#00 SWP STA` form inserts the value between
  the address bytes, so the store's address is `lo<<8` and its value
  the pointer's high byte. The sites sat in `open-consume` and
  `open-parse` (the stage, key and return buffers), the document-stack
  path copies, `link-add`'s arena separator and the link resolver's
  slug store. The link resolver's store landed on `plumb-send`'s own
  code (the cursor's high byte over the `LIT` at 0x0e00) and executed
  a corrupted opcode that ended the mouse vector before the
  `sys/plumb` write. Keyed sends staged correctly and never wrote.
  Every site now pushes the value first, then the address.
- `link/n` was declared one byte while every call site drives it as a
  short. `link/focus` shared the counter's only cell, so each focus
  store reset the hitbox count and later links silently missed (the
  verbatim dispatch no-op'd after an escalation). The counter is now a
  real short with the focus byte on its own cell.
- The code outgrew the 0x0100-0x37ff band and overwrote the page ring,
  the document stack and the hitbox table at 0x3000+. Every static that
  sat at 0x3000+ moved up 0x900 (the ring now lives at 0x3900), and the
  doc-open's stat buffer moved with the io stage to 0x5900. A full-image
  RAM-versus-ROM diff now reports zero writes into the code region.
- The span table grew from 8 to 12 bytes per entry (the record link and
  the gutter row ride the spare bytes). The old `span-add` wrote its
  `shi` field one byte off, which zeroed every span's start, and its
  end offsets clobbered the start of the next field. The stride is now
  12 bytes in every reader.
- `hex-nib` rejected the lowercase letters a through f, so the
  `doc_hash: ` values of the annotation sidecars never parsed. The
  16-character rendering is lowercase by spec (11.3) and now maps
  correctly.
- The annotation resolver's loop index shared `ann/i` with `ann-key`'s
  table park, so the resolve guard read a stale pointer and ran zero
  records. The loop now has its own cell.
- The annotation field parser left one byte on the working stack per
  field (the `LTH2 #00 EQU` guard leaked the flag's high byte, the
  `ann-key` length conversion used the byte-to-short idiom where a
  `NIP` was needed, and `dec-parse` results stored as one byte kept the
  value's high byte). Every stack now returns clean.
- The annotation record's `kind:` token and the resolved flag wrote
  through byte-swapped addresses (`SWP` before `STA` on a
  `[value, address]` stack), so kinds landed outside the record and
  the resolver's span never linked. The stores now push the value
  first, then the address.
- Hitbox registration ran during `page-count`'s estimation walks and
  nothing ever reset the table: every render pass appended a full set of
  duplicate entries (docstack returns showed 12 hitboxes for 3 links)
  and grew the target arena toward its end. Registration is now
  paint-mode-only and `paint-page` resets the table and arena per pass.
- The link resolver's scan and decode routes (`fs-done`, `dir-done`, the
  missing-stat jump, the `%XX` failure routes) each left one dead byte on
  the working stack at their merge points, riding into `plumb-send` and
  the return dispatch; every entry route now drops its byte.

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
