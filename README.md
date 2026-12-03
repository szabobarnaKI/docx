# docx

**Extended functions for `putdocx` in Stata** – build consistently formatted Word (`.docx`) reports with short, readable commands, and give them the right Microsoft Purview sensitivity label.

`docx` adds one-line commands for the parts of a report that otherwise take several `putdocx` calls: title page, section headings, a linked table of contents, zebra-shaded tables, checkpoints, numbered output files and sensitivity labels. Text, titles and table cells can contain **SMCL markup** as in Stata graphs: `R{sup:2}`, `{it:P} < 0.001`, `HR{sub:adj}`, `{&beta}`. Anything `docx` does not define is passed straight to `putdocx`, so you can mix `docx …` and plain `putdocx` commands freely.

## Features

- **One-line document setup** – `docx begin` opens a new document with 0.5-inch margins and centred page numbers in the footer.
- **Title page helpers** – main title, date and author with a standard layout.
- **Standardised headings** – `docx title` and `docx subtitle` give uniform section and subsection headings.
- **Table of contents with internal links** – `docx starttoc` inserts a TOC; each heading added with the `toc` option gets a TOC line that links to it: the whole line is one link (a Word HYPERLINK field), blanks and formatted parts included, in every Stata version (set by `docx save`).
- **Zebra-shaded tables** – `docx tableshader` shades the header rows and every other body row of a `putdocx` table, and detects the number of header rows itself.
- **SMCL markup** – bold, italic, underline, superscript, subscript, Greek letters and symbols in `docx text`, titles, TOC lines, table cells, and the cells of `data()`, `matrix()`, `etable` and `collect` tables (for example from variable labels). Applied in memory: regardless of markup, `docx save` and a plain `putdocx save` give the same file, unless a table of contents is used. With a TOC, save with `docx save`; otherwise the file keeps placemarkers around the title/subtitle texts and the TOC links are not correct (with `nativelink`, `putdocx save` also works).
- **Checkpoints** – `docx checkpoint` writes the document to disk without closing it, so you can look at intermediate output and keep editing.
- **Never overwrite old output** – `docx save, path() filestub()` adds a running number to the file name (`report1.docx`, `report2.docx`, …); `docx save filename` saves to an exact name, like `putdocx save`.
- **Sensitivity labels** – `docx label` (or `docxlabel` on its own) copies a Microsoft Purview sensitivity label from an already-labelled file, so Word opens the Stata output as labelled and editable instead of read-only. `docx save, senslabel()` (abbreviation `sens()`) does this as part of saving.
- **`putdocx` pass-through** – `docx pagebreak`, `docx image …`, `docx textblock …` and so on go to `putdocx` unchanged. `docx text`, `docx table` and `docx collect` take the same syntax as their `putdocx` counterparts and add the markup.

## Requirements

- Stata **16** or later. The links from the table of contents to the headings work in every version (set by `docx save`); only option `nativelink` (putdocx's own links) needs Stata **18**; `docx collect` and `etable` tables need Stata **17**.
- **So far, `docx` has been tested on Stata 19 only.** See [Compatibility test](#compatibility-test-stata-16-18) below – if you use Stata 16.0 to 18.x, your feedback decides how low the minimum version can be set.
- The label functions use only Stata's built-in Java (`java.util.zip`). They do not start Word, PowerShell, VBScript or any other program, so they also work where these are blocked by IT policy.

## Installation

```stata
net install docx, from("https://raw.githubusercontent.com/szabobarnaKI/docx/main/") replace
help docx
```

This installs `docx` and `docxlabel` with their help files. To update later, run the same `net install` line again.

> `docxlabel.ado` contains a Java class and must be loaded by autoloading from the ado-path (which `net install` takes care of). Do not `run` or `do` the ado-file: an ado-file has its own Java instance, and the command would then fail with a "class not found" error.

## Compatibility test (Stata 16–18)

The minimum version is set to 16 because the commands `docx` uses exist there, but `docx` also relies on two undocumented parts of `putdocx` (its document handle `ST__DOCX_ID`, used by checkpoints, and `_docx_table_get_info()`, used by the header-row detection in `tableshader` and for markup in tables) that may be missing or behave differently in older versions. The package therefore includes a test do-file. If you use **Stata 16.0 to 18.x**, please run it after installing `docx`:

```stata
cd "C:/some/empty/folder"
net get docx, from("https://raw.githubusercontent.com/szabobarnaKI/docx/main/")
do docx_compat_test.do
```

It runs 16 short tests in a temporary folder and writes `docx_compat_test.log` and a sample report `docx_compat_test.docx` in the current folder. If your organisation uses sensitivity labels, first set `global DOCX_COMPAT_LABELFILE "<a .docx that already has your label>"`, so the sample report gets it. It runs `clear all`, so it stops first if you have unsaved data or an open `putdocx` document. The log contains only the Stata version, the operating system, the `docx` version and the test results.

Please report the result – a report that everything passed is just as useful – either in the `docx` thread on Statalist or in a [GitHub issue](https://github.com/szabobarnaKI/docx/issues):

1. attach `docx_compat_test.log`;
2. say whether `docx_compat_test.docx` opens in Word without an error message, and whether its table-of-contents lines are clickable (the default whole-line links, so they should be in every version).

The `version` statement will then be set to the lowest version that is known to work.

## Quick start

```stata
* --- title page ------------------------------------------------------------
docx begin
docx paragraph
docx emptylines, lines(14)
docx maintitle, text(Statistical analysis report)
docx maintitle, text(Project 1) newline
docx date
docx author, text(Jane Doe)
docx pagebreak                        // passed through to putdocx

* --- table of contents -----------------------------------------------------
docx starttoc
docx pagebreak

* --- body ------------------------------------------------------------------
docx title, text(1 Baseline characteristics) toc page(3)
docx subtitle, text(1.1 Study population) toc page(3)
docx paragraph
docx text "Adjusted {bf:HR}{sub:adj} = 0.82, R{sup:2} = 0.31, {it:P} {&lt} 0.001"

putdocx textblock begin, indent(left,0.5)
Text to be added to the paragraph...
putdocx textblock end

sysuse auto, clear
docx table t1 = data(make price mpg) in 1/10, varnames headerrow(1)
docx tableshader, tbl(t1)

docx subtitle, text(1.2 Outcomes) toc page(4)

* --- intermediate copy, then final save with a sensitivity label -----------
docx checkpoint, name("C:/Project1/Results/draft.docx") replace
docx save, path("C:/Project1/Results") filestub("report") ///
    senslabel("H:/templates/labelled.docx")
display "Saved to `r(fname)'"
```

## Subcommands

Subcommand names are not case-sensitive.

| Subcommand | What it does |
|---|---|
| `begin` (also `open`, `start`) | Clears any document in memory and starts a new one with 0.5-inch margins and a centred page number in the footer. Document font `font("Arial", 11)` unless `font(name[, size[, color]])` is given; its font name is also the default of the headings, the author line, the date, `paragraph` and the table of contents. Other options are passed to `putdocx begin` (e.g. `landscape`, `pagesize()`). |
| `maintitle, text()` `[newline style() font() bold noitalic]` | Main title: centred, document font, 24 pt, italic. `newline` continues the previous main-title paragraph on a new line (for titles of several lines; not with `style()`). |
| `author, text()` `[style() font() bold noitalic]` | Author line: centred, document font, 16 pt, italic. |
| `date` `[, style()]` | Today's date as a centred paragraph (document font, 16 pt), in `YYYY-MM-DD` format. |
| `starttoc` `[, nopage font() headsize(#) rowsize(#)]` | Inserts a table of contents at the current position. `nopage` leaves out the "Page" column heading. `font(name)` sets its font name (default: the document font name; the `font()` of headings does not change the TOC), `headsize(#)` the size of the header row (default 13), `rowsize(#)` the size of the TOC lines (default 11). Lines written with `nativelink` show the document font and size instead (`putdocx` drops the font of linked text in table cells). Must come **before** any `title`/`subtitle` that uses `toc`. |
| `title, text()` `[toc page(#) nativelink style() font() nobold italic]` | Section heading: left-aligned, document font, 13 pt, bold. `toc` adds a line to the table of contents, linked to the heading (set by `docx save`); `page(#)` writes that page number in the TOC; `nativelink` uses `putdocx`'s own link instead, see [Links in the table of contents](#links-in-the-table-of-contents). |
| `subtitle, text()` `[toc page(#) indentation(#) nativelink style() font() nobold italic]` | Subsection heading: left-aligned, document font, 11 pt, bold. `indentation(#)` sets how far its TOC line is indented (default 1). |
| `text "text"` \| `(exp)` `[, options]` | Text with SMCL markup in the current paragraph. Same syntax and options as `putdocx text`; `bold`, `italic`, `underline[()]` and `script()` act as if they enclosed the whole text. Numeric expressions and `nformat()` go to `putdocx text` unchanged. |
| `table name(i,j) = "text"` \| `(exp)` `[, options]` | Cell text with SMCL markup; cell options (`colspan()`, `halign()`, `shading()`, …) are applied once, font options to every run. |
| `table name = data()`\|`matrix()`\|`etable`\|`mata()` `[, options]` | `putdocx table`, then the cells whose text has markup are rewritten. Any other `docx table` form goes to `putdocx table` unchanged. |
| `collect` `[, options]` | `putdocx collect`, then the cells whose text has markup are rewritten. Needs Stata 17. |
| `paragraph` `[, style() putdocx paragraph options]` | New paragraph in the body style: left-aligned, 0.5-inch left indent, document font, 11 pt. With options (e.g. `style(sname)`), it is `putdocx paragraph` with exactly those options and none of these defaults. |
| `emptylines, lines(#)` | Adds `#` line breaks to the current paragraph. |
| `tableshader, tbl(name)` `[headerrow(#) title notes color1() color2()]` | Shades the header rows of table `name` in `color1` and every other body row in `color2` (defaults `navajowhite` and `antiquewhite`; same format as `shading()` in `putdocx table`). The number of header rows is read from the table unless `headerrow(#)` is given. Use `title` / `notes` when the first / last row holds a table title / notes that should not be shaded. |
| `checkpoint, name()` `[replace]` | Writes the current document to `name` and keeps it open for further editing. |
| `save filename` `[, putdocx save options senslabel() rc]` | Saves to exactly `filename` (`.docx` added if there is no extension), sets the table-of-contents links and closes the document. Other options go to `putdocx save`. |
| `save, path() filestub()` `[senslabel() rc]` | Saves the document as `path/filestubN.docx`, where `N` is the first number not yet used, and closes it. `senslabel(file)` copies the label of a labelled file into the new one; `rc` shows the output of that step. Both forms set the table-of-contents links. |
| `label` *target* `[, from() saving() replace]` | Copies or reports a sensitivity label – the same as `docxlabel`, see below. |
| *anything else* | Passed unchanged to `putdocx`. |

Paths and file names in `path()`, `filestub()` and `name()` should be in double quotes (or compound double quotes).

### Fonts of headings

`font(fspec)` on `maintitle`, `author`, `title` and `subtitle` works as in `putdocx paragraph` (`fspec` = `fontname[, size[, color]]`) and replaces the default font of that one paragraph (the document font name and the size above). `bold`/`noitalic` (main title, author) and `nobold`/`italic` (title, subtitle) switch the default emphasis. The table of contents keeps its own font (`starttoc` options).

`style(sname)` on `maintitle`, `author`, `date`, `title`, `subtitle` and `paragraph` applies a Word paragraph style, as in `putdocx paragraph` (e.g. `style(Heading1)`, `style(Heading2)`, `style(Title)`; headings with Heading styles also appear in Word's navigation pane). With `style()`, the paragraph looks as the style defines it: the `docx` defaults (alignment, document font and size, bold or italic, indent) are not applied; in `maintitle`, `author`, `title` and `subtitle` only `font()` and the switches given in the same call are added (`nobold`/`noitalic` then have no effect); for bold or italic that is not a default, use SMCL markup in `text()`, e.g. `{bf:...}`, `{it:...}`. Each switch exists in one form only (`bold` and `noitalic` for the main title and author, `nobold` and `italic` for headings). `maintitle` does not allow `style()` with `newline`. The TOC line of a styled heading keeps the TOC format.

```stata
docx open, font("Calibri", 11)
docx starttoc, font("Cambria") headsize(12) rowsize(10)
docx maintitle, text(Annual report) font("Cambria", 28) bold noitalic
docx title, text(1 Results) toc font("Cambria", 14, darkblue)
docx subtitle, text(1.1 Survival) toc nobold italic
docx title, text(2 Methods) toc style(Heading1)
docx subtitle, text({bf:2.1 Data}) toc style(Heading2) italic
docx paragraph, style(Heading3)
```

## SMCL markup

The markup is the one of Stata graph text (`help graph_text`):

| Markup | Result |
|---|---|
| `{bf:text}` | bold |
| `{it:text}` | italic |
| `{ul:text}` | underline |
| `{sup:text}`, `{superscript:text}` | superscript |
| `{sub:text}`, `{subscript:text}` | subscript |
| `{sf:text}`, `{rm:text}` | regular (not bold, italic or underlined) |
| `{bf}`, `{it}`, `{ul}` | toggle: bold, italic, underline from here on |
| `{sup}`, `{sub}` (`{superscript}`, `{subscript}`) | toggle: superscript, subscript from here on |
| `{sf}`, `{rm}` | toggle: back to regular (ends bold/italic/underline) |
| `{reset}` | toggle: regular and normal script |
| `{c -(}`, `{c )-}` | literal `{` and `}` |
| `{&name}` | symbol: all 148 names of `help graph_text`, e.g. `{&alpha}` α, `{&Delta}` Δ, `{&ge}` ≥, `{&le}` ≤, `{&plusminus}` ±, `{&chi}` χ, `{&degree}` ° |

- Directives nest: `{bf:R{sup:2}}`, `HR{sub:{it:adj}}`. Superscript and subscript cannot be combined in Word; the innermost wins.
- Names are case-sensitive (`{BF}` stays literal); a blank before the closing brace of a toggle is allowed (`{bf }`).
- Toggles (1.4.0) work as in Stata graphs: a toggle sets its attribute for all following text, up to the end of the text or of the enclosing span of the same attribute; repeating it does not switch it off. Bold, italic and underline are one attribute (the face): `{it}` after `{bf}` gives italic, not bold italic, and `{ul}` after `{bf}` underline only; `{sf}`/`{rm}` go back to regular. Graphs have no underline; `{ul}` follows the rules of `{bf}` and `{it}`. `{sub}` after `{sup}` gives subscript; only `{reset}` returns to normal script. Example: `{bf}HR{sf} = 0.82, R{sup}2{reset} = 0.31`.
- A span restores only its own attribute at its end: in `{bf:a {it}b} c`, c is regular; in `{sup:2 {bf}x} y`, y is bold in normal script.
- Spans add to each other: `{bf:a {it:b}}` gives a bold italic b (graphs would show italic only), `{bf}a {ul:b}` a bold underlined b.
- Options cannot be switched off by markup: with `bold`, `{it}x` is bold italic and `{ul}x` bold underlined, and `{sf}`/`{reset}` leave the text bold.
- Not supported (literal text plus a note): `{reset:…}`, `{txt}`, and the graph font tags `{stSans}`, `{stSerif}`, `{stMono}`, `{stSymbol}`, `{fontface …}` (use the `font()` option).
- Unknown directives and unbalanced braces stay as literal text, with a note. Text is never dropped.
- Text without markup gives exactly the same output as the `putdocx` command.
- Markup is applied in what `docx` writes: `docx text`, the `text()` of `maintitle`, `author`, `title`, `subtitle` (and their TOC lines), `docx table`, `docx collect`. Plain `putdocx` commands and `putdocx textblock` are not changed: `docx textblock` is passed to `putdocx textblock` unchanged, and the block must be ended with `putdocx textblock end`, not `docx textblock end`.

```stata
docx title, text(2 Effect of {it:x} on {&beta}{sub:2}) toc
docx paragraph
docx text (" (n {&ge} " + string(_N) + ")"), linebreak
docx table t = (2,2), border(all)
docx table t(1,1) = "{&chi}{sup:2}", bold halign(center)
docx table t(1,2) = "{it}P{sf} for trend"

sysuse auto, clear
label variable weight "Weight ({it:lb})"
regress price weight mpg
etable
docx collect
```

Limitations:

- **Tables filled by `putdocx`** (`data()`, `matrix()`, `etable`, `mata()`, `collect`): only cells with one paragraph of plain text are rewritten; others are left as they are and listed in a note. A rewritten cell keeps its cell properties (borders, vertical alignment, shading, merges), its horizontal alignment, and the font, size, colour, bold/italic/underline and run shading of its first run; other paragraph formatting (spacing, indentation) is reset to the `putdocx` default. `docx` saves a temporary copy of the document in `c(tmpdir)` to find these cells.
- **Links in cells**: `putdocx` drops the format of linked runs in table cells. In TOC lines and cells with `bookmarklink()`/`hyperlink()`, only the parts without markup format are clickable; if the whole text is formatted, the link is kept and the format lost.
- `docx table name = etable` (like `putdocx table = etable`) needs the estimation results displayed just before; any `putdocx`/`docx` command in between gives error 111. Replay the estimation command first.
- A later native `putdocx table name(i,j) = …` writes its text as it is; use `docx table` for cells with markup.
- `char(10)` is passed through as in `putdocx` (Word shows a space); use `linebreak`. A directive cannot span a line break or cell boundary.

## Links in the table of contents

Since version 1.5.0, every TOC line written with `toc` is one link to its heading (a Word HYPERLINK field), blanks and formatted parts included, in **every** Stata version:

```stata
docx title, text(3 Effect of {it:x}) toc
docx subtitle, text(3.1 Results for {&beta}{sub:1}) toc
docx save "report.docx", replace
```

`putdocx` cannot make this link, so `docx` writes two visible placemarkers – `@@DOCXBM#@@` at the start of the heading and `@@DOCXLK#@@` at the end of the TOC line – and `docx save` turns them into the bookmark and the link in the saved file (with Stata's Java). `docx checkpoint` does the same in its copy; the open document keeps the placemarkers until `docx save`.

**Save such a document with `docx save`.** Saved with `putdocx save`, the file contains the placemarkers as text and those TOC lines have no links.

With `nativelink`, the line is linked with `putdocx`'s own bookmarks instead, without placemarkers (so `putdocx save` works): this needs Stata 18, and `putdocx` drops the formatting of linked text in table cells, so only the parts of a line without markup formatting are clickable; if the whole line is formatted, every part is clickable but loses its formatting, and each part is a separate link (Word marks only the clicked part as visited). Headings with and without `nativelink` can be mixed.

## Sensitivity labels: `docx label` / `docxlabel`

In organisations that require sensitivity labels, Word opens a `putdocx` file without a label as read-only. `docx label` copies the label metadata from any file that already has the right label (for example a template saved from Word), so that Word opens the new file as labelled and editable.

The same command is available on its own as **`docxlabel`**, for `.docx` files that were not made with `docx`, and for `.xlsx` and `.pptx` files. `docx label …` and `docxlabel …` take the same syntax and store the same results.

```stata
* copy the label of a labelled template into a report (changes the report in place)
docx label "report.docx", from("H:/templates/labelled.docx")

* write the labelled copy to a new file instead
docx label "report.docx", from("H:/templates/labelled.docx") saving("report_labelled.docx") replace

* report the label of a file
docxlabel "report.docx"
```

| Option | Meaning |
|---|---|
| `from(source)` | Labelled file whose label is copied. Without `from()`, the command only reports the label of *target*. |
| `saving(newfile)` | Write the result to `newfile`; by default *target* is changed in place. |
| `replace` | Allow `saving()` to overwrite an existing file. |

Office stores a label in up to two places, and both are copied when present: the `MSIP_Label_*` custom document properties (`docProps/custom.xml`) and the `docMetadata/LabelInfo.xml` part with its relationship and content type. Any existing label in the target is removed first; nothing else in the file changes.

Limitations: only the label metadata is copied – visual markings that a label may add (header, footer, watermark) are not created; Word may add them the next time it saves the file. Files encrypted by a protecting label or a password cannot be read or changed. Close the target in Word before running the command.

## Stored results

| Subcommand | Results in `r()` |
|---|---|
| `docx save` | `r(fname)` – full name of the saved file; if the document has TOC placemarkers also `r(toc_bookmarks)` and `r(toc_links)` – number of bookmarks set and of TOC lines linked; `docx checkpoint` stores the same two when it sets links |
| `docx tableshader` | `r(tablename)`; `r(title)`, `r(notes)` (`yes`/`no`); `r(header_rows)` (scalar) |
| `docx label`, `docxlabel` | scalars `r(found)` (1 if a label was found), `r(nprops)` (number of `MSIP_Label_*` properties), `r(labelinfo)` (1 if `LabelInfo.xml` is present); macros `r(name)` (label name, if stored), `r(labelid)`, `r(siteid)` (tenant id), `r(file)`, and when copying `r(source)`, `r(saved)` |

## Notes

- **TOC page numbers are set by hand.** `putdocx` cannot tell on which page a heading ends up (as of Stata 19), so give `page(#)` yourself or leave it out. The links from the TOC to the headings work either way. In Word you can also replace the table with a native Word TOC after saving.
- **`docx begin` discards any unsaved document** that is open in `putdocx`.
- **Automatic header-row detection** in `tableshader` uses the repeating-header-row flags that `putdocx table …, headerrow(#)` writes. For tables made without `headerrow()`, give `docx tableshader, … headerrow(#)`.
- `checkpoint` uses the documented Mata function `_docx_save()` together with `putdocx`'s document handle (the undocumented global `ST__DOCX_ID`); the header-row detection in `tableshader` and the markup in tables that `putdocx` fills also use the undocumented `_docx_table_get_info()`. `docx` checks for them and stops with a clear message (or, for markup in filled tables, leaves the cells unchanged with a note) if a Stata version does not have them.
- Heading and title text goes inside `text()`; one pair of outer quotes is removed, so `text(My title)` and `text("My title")` are the same. Avoid double quotes within the text.

## Repository contents

| File | Purpose |
|---|---|
| `docx.ado`, `docx.sthlp` | The `docx` command and its help file |
| `docxlabel.ado`, `docxlabel.sthlp` | The `docxlabel` command (also `docx label`) and its help file |
| `docx_compat_test.do` | Compatibility test for Stata 16–18 (`net get docx`) |
| `docx.pkg`, `stata.toc` | Package description used by `net install` |

## Help

After installation, type `help docx` and `help docxlabel` in Stata.

## AI disclosure

This command was developed with substantial help from Claude AI Opus 5.5, with human supervision and thorough testing.

Barna Szabó-Söderberg, Karolinska Institutet
