* docx_compat_test.do -- compatibility test for docx 1.7.0 (03dec2026)
*
* docx is declared for Stata 16 and later, but has so far been tested on
* Stata 19 only. This file checks whether docx works on YOUR Stata version.
* It is meant for Stata 16.0 to 18.x; on Stata 19 it runs as a reference.
*
* How to run it:
*   1. Install or update docx:
*        net install docx, from("https://raw.githubusercontent.com/szabobarnaKI/docx/main/") replace
*   2. Change to an empty folder (it writes two files there), get this file and run it:
*        cd "<an empty folder>"
*        net get docx, from("https://raw.githubusercontent.com/szabobarnaKI/docx/main/")
*        do docx_compat_test.do
*   3. Please report the result: attach docx_compat_test.log (and say whether
*      docx_compat_test.docx opens in Word without an error message) in the
*      docx thread on Statalist, or open an issue at
*      https://github.com/szabobarnaKI/docx/issues
*
* What it does: runs 16 short tests, each in its own small document in a
* temporary folder (removed at the end); writes docx_compat_test.log and the
* sample report docx_compat_test.docx in the current folder.
* Optional: if your organisation uses sensitivity labels, set
*   global DOCX_COMPAT_LABELFILE "<a .docx that already has your label>"
* before running it, so that the sample report gets that label (docx save, senslabel()).
* It runs -clear all- (the data in memory and any open putdocx document are
* discarded), so it stops first if there are unsaved data or an open document.
* The log contains no serial number, user name or file contents, only the Stata
* version, operating system, the docx version and the test results.

version 16

if c(stata_version) < 16 {
    display as error "docx requires Stata 16 or later; this is Stata " c(stata_version)
    exit 9
}
if c(changed) {
    display as error "The data in memory have unsaved changes. Save them (or type -clear-), then run this file again."
    exit 4
}
capture quietly putdocx describe
if !_rc {
    display as error "A putdocx document is open. Save it (or type -putdocx clear-), then run this file again."
    exit 4
}

clear all
set more off
capture log close dxc
log using "docx_compat_test.log", text replace name(dxc)

global DXC_PASS ""
global DXC_FAIL ""
global DXC_SKIP ""
global DXC_N 0
global DXC_DOCXVER ""

* ------------------------------------------------------------------- helpers
mata:
// temp folder without trailing slash
string scalar dxc_tmpdir()
{
    string scalar t
    t = c("tmpdir")
    while (strlen(t) > 0 & (substr(t, strlen(t), 1) == "/" | substr(t, strlen(t), 1) == char(92))) {
        t = substr(t, 1, strlen(t) - 1)
    }
    return(t)
}

// occurrences of pat (case-sensitive) in the part(s) of an unzipped package;
// part relative to the package root, wildcards allowed in the file name;
// -1 if no part matched
real scalar dxc_count(string scalar td, string scalar part, string scalar pat)
{
    string scalar d, f, s
    string colvector files
    real scalar i, n, k
    pathsplit(part, d, f)
    if (d == "") files = dir(td, "files", f, 1)
    else files = dir(td + "/" + d, "files", f, 1)
    if (rows(files) == 0) return(-1)
    n = 0
    for (i = 1; i <= rows(files); i++) {
        s = invtokens(cat(files[i])', " ")
        k = strpos(s, pat)
        while (k > 0) {
            n++
            s = substr(s, k + strlen(pat), .)
            k = strpos(s, pat)
        }
    }
    return(n)
}

// text safe to display (braces as [ ])
string scalar dxc_safe(string scalar s)
{
    return(subinstr(subinstr(s, "{", "["), "}", "]"))
}

// version number from the first line of an ado-file ("*! version 1.4.1 ...")
string scalar dxc_adover(string scalar f)
{
    string colvector L
    string rowvector t
    L = cat(f, 1, 1)
    if (rows(L) == 0) return("")
    t = tokens(L[1])
    if (cols(t) < 3) return("")
    if (t[2] != "version") return("")
    return(t[3])
}

// 1 if version v >= version w (dotted numbers)
real scalar dxc_vge(string scalar v, string scalar w)
{
    real rowvector a, b
    real scalar k, x, y, m
    a = strtoreal(tokens(subinstr(v, ".", " ")))
    b = strtoreal(tokens(subinstr(w, ".", " ")))
    m = cols(a)
    if (cols(b) > m) m = cols(b)
    for (k = 1; k <= m; k++) {
        x = 0
        y = 0
        if (k <= cols(a)) x = a[k]
        if (k <= cols(b)) y = b[k]
        if (x > y) return(1)
        if (x < y) return(0)
    }
    return(1)
}

// delete a folder with everything in it
void dxc_rmtree(string scalar d)
{
    string colvector f
    real scalar i
    f = dir(d, "files", "*", 1)
    for (i = 1; i <= rows(f); i++) (void) _unlink(f[i])
    f = dir(d, "dirs", "*", 1)
    for (i = 1; i <= rows(f); i++) dxc_rmtree(f[i])
    (void) _rmdir(d)
}
end

mata: st_global("DXC_TMP", dxc_tmpdir() + "/docx_compat_" + subinstr(c("current_time"), ":", "", .))
capture mkdir "$DXC_TMP"

* unzip a .docx into a new folder of DXC_TMP; r(dir)
program define dxc_unzip, rclass
    args file
    global DXC_N = $DXC_N + 1
    local td "$DXC_TMP/unz$DXC_N"
    quietly mkdir "`td'"
    local cwd `"`c(pwd)'"'
    quietly cd "`td'"
    capture quietly unzipfile `"`file'"', replace
    local rc = _rc
    quietly cd `"`cwd'"'
    if `rc' {
        display as error "unzipfile failed (rc `rc'): `file'"
        exit `rc'
    }
    return local dir "`td'"
end

* dxc_cnt <unzipped folder> <part or ""> <pattern>; r(n)
program define dxc_cnt, rclass
    args d part pat
    if `"`part'"' == "" local part "word/document.xml"
    * ~ in pat stands for a double quote
    local pat : subinstr local pat "~" `"""', all
    mata: st_local("n", strofreal(dxc_count(st_local("d"), st_local("part"), st_local("pat"))))
    mata: st_local("q", dxc_safe(st_local("pat")))
    display as text `"  count of "`q'" in `part': "' as result `n'
    return scalar n = `n'
end

* shading colour count: hex code (either case), colour name if no hex found
program define dxc_col, rclass
    args d hex name
    dxc_cnt "`d'" "" "`hex'"
    local n = r(n)
    dxc_cnt "`d'" "" "`=strlower("`hex'")'"
    local n = `n' + r(n)
    if `n' == 0 {
        dxc_cnt "`d'" "" "`name'"
        local n = r(n)
    }
    return scalar n = `n'
end

* run one test: passed / skipped (test sets DXC_SKIPPED) / FAILED
program define dxc_run
    args id
    display as text _n "{hline 72}" _n "Test `id'" _n "{hline 72}"
    global DXC_SKIPPED ""
    capture noisily dxc_`id'
    local rc = _rc
    if `rc' {
        display as error "*** `id' FAILED, rc = `rc'"
        global DXC_FAIL "$DXC_FAIL `id'(rc`rc')"
    }
    else if `"$DXC_SKIPPED"' != "" {
        display as text "`id' skipped: $DXC_SKIPPED"
        global DXC_SKIP "$DXC_SKIP `id'"
    }
    else {
        display as result "`id' passed"
        global DXC_PASS "$DXC_PASS `id'"
    }
    capture putdocx clear
end

* small dataset for the table tests
program define dxc_data
    clear
    quietly set obs 3
    generate str16 s = "{it:cellC}" in 1
    quietly replace s = "plain" in 2
    quietly replace s = "x{sup:2}" in 3
    generate a = _n
end

* --------------------------------------------------------------------- tests
* c01: environment; docx and docxlabel found; docx is version 1.7.0 or later
program define dxc_c01
    display as text "Stata " c(stata_version) " (born " c(born_date) "), " c(os) " " c(osdtl) ", MP=" c(MP) ", SE=" c(SE)
    assert c(stata_version) >= 16
    which docx
    which docxlabel
    capture noisily which putdocx
    foreach c in docx docxlabel {
        capture confirm file `"`c(sysdir_personal)'`c'.ado"'
        if !_rc display as error "NOTE: an old copy of `c'.ado is in PERSONAL (`c(sysdir_personal)'); it hides the installed package. Delete it and run this file again."
    }
    quietly findfile docx.ado
    local fn `"`r(fn)'"'
    mata: st_local("v", dxc_adover(st_local("fn")))
    display as text "docx version: " as result "`v'" as text " (`fn')"
    global DXC_DOCXVER "`v'"
    * putdocx internals docx uses: _docx_save() is documented ([M-5] _docx*()),
    * _docx_table_get_info() and the global ST__DOCX_ID are not
    foreach fn in _docx_save _docx_table_get_info _docx_query_table {
        capture mata: mata which `fn'()
        display as text "  Mata `fn'(): " cond(_rc, "NOT found (rc " + string(_rc) + ")", "found")
    }
    capture putdocx clear
    putdocx begin
    display as text `"  global ST__DOCX_ID after putdocx begin: "$ST__DOCX_ID""'
    local id `"$ST__DOCX_ID"'
    putdocx clear
    assert `"`id'"' != ""
    mata: st_local("ok", strofreal(dxc_vge(st_local("v"), "1.7.0")))
    assert `ok'
end

* c02: the Mata code of docx compiles; SMCL parser works
program define dxc_c02
    tempname sc
    scalar `sc' = "R{sup:2} = {bf:0.31}"
    docx _smclparse `sc', stub(dxcp)
    local n = r(n)
    local any "`r(any)'"
    display as text "  runs: `n'; markup found: `any'"
    forvalues i = 1/`n' {
        capture scalar drop dxcp`i'
    }
    assert `n' >= 3
    assert "`any'" == "1"
end

* c03: title page (begin with footer page number, maintitle, date, author)
program define dxc_c03
    local f "$DXC_TMP/c03.docx"
    docx begin
    docx paragraph
    docx emptylines, lines(2)
    docx maintitle, text(Main {it:title} C03)
    docx maintitle, text(second line) newline
    docx date
    docx author, text(A. Author{sup:1})
    docx pagebreak
    docx paragraph
    putdocx text ("body C03")
    docx save "`f'", replace
    display as text "  r(fname): `r(fname)'"
    confirm file "`f'"
    dxc_unzip "`f'"
    local d "`r(dir)'"
    dxc_cnt "`d'" "word/footer*.xml" "PAGE"
    assert r(n) >= 1
    foreach p in "{it:" "{sup:" {
        dxc_cnt "`d'" "" "`p'"
        assert r(n) == 0
    }
    dxc_cnt "`d'" "" "superscript"
    assert r(n) >= 1
    dxc_cnt "`d'" "" "body C03"
    assert r(n) == 1
end

* c04: table of contents with option nativelink; putdocx links (bookmarks) only in Stata 18 and later
program define dxc_c04
    local f "$DXC_TMP/c04.docx"
    docx begin
    docx starttoc
    docx pagebreak
    docx title, text(1 Intro {&beta}C04) toc page(2) nativelink
    docx subtitle, text(1.1 Sub {it:x}C04) toc page(2) nativelink
    docx subtitle, text(1.2 Plain C04) toc nativelink
    docx paragraph
    putdocx text ("body C04")
    docx save "`f'", replace
    dxc_unzip "`f'"
    local d "`r(dir)'"
    * each heading once in the text and once in the TOC, plus the body line
    dxc_cnt "`d'" "" "C04"
    assert r(n) == 7
    local beta = uchar(946)
    dxc_cnt "`d'" "" "`beta'C04"
    assert r(n) == 2
    foreach p in "{&beta}" "{it:" {
        dxc_cnt "`d'" "" "`p'"
        assert r(n) == 0
    }
    if c(stata_version) >= 18 {
        dxc_cnt "`d'" "" "w:anchor="
        assert r(n) >= 3
        dxc_cnt "`d'" "" "bookmarkStart"
        assert r(n) >= 3
    }
    else {
        dxc_cnt "`d'" "" "toc_bm"
        assert r(n) == 0
        dxc_cnt "`d'" "" "w:hyperlink"
        assert r(n) == 0
        display as text "  (Stata < 18: the TOC lines are written without links, as intended)"
    }
end

* c05: docx text with markup, string and numeric expressions
program define dxc_c05
    local f "$DXC_TMP/c05.docx"
    docx begin
    docx paragraph
    docx text "R{sup:2} = 0.31, HR{sub:adj}, {bf}togC05{sf} after"
    docx text (" {it:P}" + " < 0.001"), linebreak
    docx text (3.14159), nformat(%5.2f)
    docx save "`f'", replace
    dxc_unzip "`f'"
    local d "`r(dir)'"
    foreach p in "superscript" "subscript" "togC05" "3.14" {
        dxc_cnt "`d'" "" "`p'"
        assert r(n) >= 1
    }
    foreach p in "{sup:" "{sub:" "{bf}" "{sf}" "{it:" "3.14159" {
        dxc_cnt "`d'" "" "`p'"
        assert r(n) == 0
    }
    dxc_cnt "`d'" "" "<w:b "
    assert r(n) >= 1
    dxc_cnt "`d'" "" "<w:i "
    assert r(n) >= 1
end

* c06: docx table cells with markup
program define dxc_c06
    local f "$DXC_TMP/c06.docx"
    docx begin
    docx table t = (2,2), border(all)
    docx table t(1,1) = "{&chi}{sup:2}", bold halign(center)
    docx table t(1,2) = "{it}P{sf} trendC06"
    docx table t(2,1) = (1.5), nformat(%4.1f)
    docx save "`f'", replace
    dxc_unzip "`f'"
    local d "`r(dir)'"
    local chi = uchar(967)
    foreach p in "`chi'" "superscript" "trendC06" "1.5" {
        dxc_cnt "`d'" "" "`p'"
        assert r(n) >= 1
    }
    foreach p in "{&chi}" "{sup:" "{it}" "{sf}" {
        dxc_cnt "`d'" "" "`p'"
        assert r(n) == 0
    }
end

* c07: data() table with markup in the data, tableshader with automatic
* header-row detection (uses undocumented putdocx internals)
program define dxc_c07
    local f "$DXC_TMP/c07.docx"
    dxc_data
    docx begin
    docx table d = data(s a), varnames headerrow(1)
    docx tableshader, tbl(d)
    local h = r(header_rows)
    display as text "  r(header_rows) = `h'"
    assert `h' == 1
    docx save "`f'", replace
    dxc_unzip "`f'"
    local d "`r(dir)'"
    dxc_cnt "`d'" "" "w:tblHeader"
    assert r(n) >= 1
    foreach p in "cellC" "plain" "superscript" {
        dxc_cnt "`d'" "" "`p'"
        assert r(n) >= 1
    }
    foreach p in "{it:" "{sup:" {
        dxc_cnt "`d'" "" "`p'"
        assert r(n) == 0
    }
    * header row (2 cells) navajowhite, row 3 (2 cells) antiquewhite
    dxc_col "`d'" FFDEAD navajowhite
    assert r(n) == 2
    dxc_col "`d'" FAEBD7 antiquewhite
    assert r(n) == 2
end

* c08: checkpoint (save without closing; undocumented putdocx internals)
program define dxc_c08
    local ck "$DXC_TMP/c08_ck.docx"
    local f "$DXC_TMP/c08.docx"
    docx begin
    docx paragraph
    putdocx text ("first C08")
    docx checkpoint, name("`ck'") replace
    confirm file "`ck'"
    docx paragraph
    putdocx text ("second C08")
    docx save "`f'", replace
    dxc_unzip "`ck'"
    local d "`r(dir)'"
    dxc_cnt "`d'" "" "first C08"
    assert r(n) == 1
    dxc_cnt "`d'" "" "second C08"
    assert r(n) == 0
    dxc_unzip "`f'"
    local d "`r(dir)'"
    dxc_cnt "`d'" "" "first C08"
    assert r(n) == 1
    dxc_cnt "`d'" "" "second C08"
    assert r(n) == 1
end

* c09: numbered saves with path() and filestub()
program define dxc_c09
    forvalues k = 1/2 {
        docx begin
        docx paragraph
        putdocx text ("C09 `k'")
        docx save, path("$DXC_TMP") filestub("c09_")
        display as text "  r(fname): `r(fname)'"
        assert `"`r(fname)'"' == "$DXC_TMP/c09_`k'.docx"
        confirm file "$DXC_TMP/c09_`k'.docx"
    }
end

* c10: docx collect; Stata 17 and later: markup in a collect label is applied;
* Stata 16: docx collect stops with a clear message (error 199)
program define dxc_c10
    if c(stata_version) < 17 {
        docx begin
        capture noisily docx collect
        local rc = _rc
        display as text "  docx collect in Stata " c(stata_version) " -> rc `rc' (199 expected)"
        assert `rc' == 199
        exit
    }
    local f "$DXC_TMP/c10.docx"
    sysuse auto, clear
    version 17: collect clear
    version 17: quietly collect: regress price mpg weight
    version 17: collect label levels colname weight "Weight {it:lbC10}", modify
    version 17: collect layout (colname) (result[_r_b])
    docx begin
    docx collect
    docx save "`f'", replace
    dxc_unzip "`f'"
    local d "`r(dir)'"
    dxc_cnt "`d'" "" "lbC10"
    assert r(n) >= 1
    dxc_cnt "`d'" "" "{it:"
    assert r(n) == 0
    dxc_cnt "`d'" "" "<w:i "
    assert r(n) >= 1
end

* c11: docx table = etable (needs etable: Stata 17 with updates or later)
program define dxc_c11
    if c(stata_version) < 17 {
        global DXC_SKIPPED "etable needs Stata 17 or later"
        exit
    }
    capture which etable
    if _rc {
        global DXC_SKIPPED "etable not found (update Stata 17 to get it)"
        exit
    }
    local f "$DXC_TMP/c11.docx"
    sysuse auto, clear
    label variable weight "Weight {it:lbC11}"
    docx begin
    * the estimation table must be displayed just before = etable
    regress price mpg weight
    version 17: etable
    docx table e = etable
    docx save "`f'", replace
    dxc_unzip "`f'"
    local d "`r(dir)'"
    dxc_cnt "`d'" "" "{it:"
    assert r(n) == 0
    dxc_cnt "`d'" "" "<w:tbl>"
    assert r(n) >= 1
end

* c12: docxlabel (Java) reports that a putdocx file has no label
program define dxc_c12
    local f "$DXC_TMP/c12.docx"
    putdocx begin
    putdocx paragraph
    putdocx text ("C12")
    putdocx save "`f'", replace
    docxlabel "`f'"
    assert r(found) == 0
    docx label "`f'"
    assert r(found) == 0
end

* c13: sample report docx_compat_test.docx in the current folder (open it in Word)
program define dxc_c13
    local f "docx_compat_test.docx"
    dxc_data
    docx begin
    docx paragraph
    docx emptylines, lines(6)
    docx maintitle, text(docx compatibility test)
    docx maintitle, text(Stata `c(stata_version)') newline
    docx date
    docx author, text(docx $DXC_DOCXVER)
    docx pagebreak
    docx starttoc
    docx pagebreak
    docx title, text(1 Text with {it:markup}) toc page(3)
    docx paragraph
    docx text "R{sup:2} = 0.31, HR{sub:adj} = 0.82, {&beta} {&ge} 0, {bf}bold{sf} and {ul:underlined}."
    docx subtitle, text(1.1 A shaded table) toc page(3)
    docx table d = data(s a), varnames headerrow(1)
    docx tableshader, tbl(d)
    if c(stata_version) >= 17 {
        sysuse auto, clear
        version 17: collect clear
        version 17: quietly collect: regress price mpg weight
        version 17: collect label levels colname weight "Weight ({it:lb})", modify
        version 17: quietly collect layout (colname) (result[_r_b])
        docx subtitle, text(1.2 A collect table) toc page(3)
        docx collect
    }
    * optional: copy a sensitivity label (global DOCX_COMPAT_LABELFILE = a labelled .docx)
    local lab
    if `"$DOCX_COMPAT_LABELFILE"' != "" local lab `"senslabel(`"$DOCX_COMPAT_LABELFILE"')"'
    capture noisily docx save "`f'", replace `lab'
    local rc = _rc
    if `rc' == 603 display as error "  could not write `f': close it in Word and run the test again"
    if `rc' exit `rc'
    assert r(toc_bookmarks) == r(toc_links) & r(toc_bookmarks) >= 2
    confirm file "`f'"
    display as text "  sample report: " as result `"`c(pwd)'/`f'"'
end

* c14: forcelink (all versions; default since 1.5.0): whole TOC lines linked at
* docx save (Java zip rewrite); a plain putdocx save keeps the placemarkers
program define dxc_c14
    local g "$DXC_TMP/c14_plain.docx"
    local f "$DXC_TMP/c14.docx"
    forvalues k = 1/2 {
        docx begin
        docx starttoc
        docx title, text(1 Intro {it:x}C14) toc
        docx subtitle, text(1.1 Sub C14) toc
        if `k' == 1 putdocx save "`g'", replace
        else        docx save "`f'", replace
    }
    display as text "  r(toc_bookmarks) = " r(toc_bookmarks) ", r(toc_links) = " r(toc_links)
    assert r(toc_bookmarks) == 2 & r(toc_links) == 2
    dxc_unzip "`g'"
    local d "`r(dir)'"
    dxc_cnt "`d'" "" "@@DOCX"
    assert r(n) == 4
    dxc_unzip "`f'"
    local d "`r(dir)'"
    dxc_cnt "`d'" "" "@@DOCX"
    assert r(n) == 0
    * each TOC line = one HYPERLINK field: toc_bm3 / toc_bm4 once in the field
    * instruction, once as bookmark name; no <w:hyperlink> anchors
    dxc_cnt "`d'" "" "toc_bm3"
    assert r(n) == 2
    dxc_cnt "`d'" "" "toc_bm4"
    assert r(n) == 2
    dxc_cnt "`d'" "" "w:anchor="
    assert r(n) == 0
    dxc_cnt "`d'" "" " HYPERLINK "
    assert r(n) == 2
    dxc_cnt "`d'" "" "w:fldCharType="
    assert r(n) == 6
    dxc_cnt "`d'" "" "<w:bookmarkStart"
    assert r(n) >= 2
    dxc_cnt "`d'" "" "Hyperlink"
    assert r(n) >= 4
    dxc_cnt "`d'" "" "<w:i "
    assert r(n) >= 2
end

* c15: fonts (1.6.0): document font from docx begin font(), font(fspec) on titles
* (putdocx paragraph font()), starttoc font()/headsize()/rowsize(); TOC keeps its font
program define dxc_c15
    local f "$DXC_TMP/c15.docx"
    docx begin, font("Georgia", 10)
    docx starttoc, font(Verdana) headsize(14) rowsize(10)
    docx maintitle, text(MtC15) font("Times New Roman", 20) bold noitalic
    docx title, text(TiC15) toc font("Courier New", 13)
    docx subtitle, text(SuC15) toc nobold italic
    docx paragraph
    putdocx text ("PaC15")
    docx save "`f'", replace
    assert r(toc_bookmarks) == 2 & r(toc_links) == 2
    dxc_unzip "`f'"
    local d "`r(dir)'"
    * document font in styles.xml
    dxc_cnt "`d'" "word/styles.xml" "Georgia"
    assert r(n) >= 1
    * TOC: header (Contents, Page) and two lines in Verdana; header 28, lines 20 half-points
    dxc_cnt "`d'" "" "w:ascii=~Verdana~"
    assert r(n) >= 4
    dxc_cnt "`d'" "" "w:val=~28~"
    assert r(n) >= 2
    dxc_cnt "`d'" "" "w:val=~20~"
    assert r(n) >= 2
    * heading fonts only in the headings (not in the TOC); Georgia in subtitle and paragraph
    dxc_cnt "`d'" "" "w:ascii=~Times New Roman~"
    assert r(n) >= 1
    dxc_cnt "`d'" "" "w:ascii=~Courier New~"
    assert r(n) >= 1
    dxc_cnt "`d'" "" "w:ascii=~Georgia~"
    assert r(n) >= 2
end

* c16: Word paragraph styles (1.7.0): style() in maintitle, author, date, title,
* subtitle, paragraph (putdocx paragraph style()); the TOC lines keep their format
program define dxc_c16
    local f "$DXC_TMP/c16.docx"
    docx begin
    docx starttoc, font(Verdana)
    docx maintitle, text(MsC16) style(Title)
    docx author, text(AsC16) style(Subtitle)
    docx date, style(Subtitle)
    docx title, text({bf:TsC16}) toc style(Heading1)
    docx subtitle, text(SsC16) toc style(Heading2)
    docx paragraph, style(Heading3)
    putdocx text ("PsC16")
    docx save "`f'", replace
    assert r(toc_bookmarks) == 2 & r(toc_links) == 2
    dxc_unzip "`f'"
    local d "`r(dir)'"
    dxc_cnt "`d'" "" "<w:pStyle "
    assert r(n) == 6
    dxc_cnt "`d'" "" "w:val=~Subtitle~"
    assert r(n) == 2
    foreach h in Heading1 Heading2 Heading3 {
        dxc_cnt "`d'" "" "w:val=~`h'~"
        assert r(n) == 1
    }
    * styled paragraphs get no docx defaults: only the TOC (Verdana) has rFonts
    dxc_cnt "`d'" "" "w:ascii=~Arial~"
    assert r(n) == 0
    * TOC links as in c14
    dxc_cnt "`d'" "" " HYPERLINK "
    assert r(n) == 2
    dxc_cnt "`d'" "" "@@DOCX"
    assert r(n) == 0
    dxc_cnt "`d'" "word/styles.xml" "w:styleId=~Heading3~"
    assert r(n) == 1
end

* ----------------------------------------------------------------------- run
foreach t in c01 c02 c03 c04 c05 c06 c07 c08 c09 c10 c11 c12 c13 c14 c15 c16 {
    dxc_run `t'
}

capture putdocx clear
capture mata: dxc_rmtree(st_global("DXC_TMP"))

local nf : word count $DXC_FAIL
global DXC_NFAIL `nf'
display as text _n "{hline 72}"
display as text "docx compatibility test -- summary"
display as text "{hline 72}"
display as text "Stata:   " as result c(stata_version) as text " (born " c(born_date) "), " c(os) " " c(osdtl)
display as text "docx:    " as result "$DXC_DOCXVER"
display as text "passed: " as result "$DXC_PASS"
display as text "skipped:" as result "$DXC_SKIP"
if `nf' display as error "FAILED: $DXC_FAIL"
else    display as result "ALL TESTS PASSED (skipped tests are for features this Stata version does not have)"
display as text "{hline 72}"
display as text "Thank you! Please report the result, also if everything passed:"
display as text "  - attach the log file " as result `"`c(pwd)'/docx_compat_test.log"'
display as text "  - say whether " as result "docx_compat_test.docx" as text " opens in Word without an error message"
display as text "    and whether its table-of-contents lines are clickable (Ctrl+click)"
display as text "  - post it in the docx thread on Statalist, or open an issue at"
display as text `"    {browse "https://github.com/szabobarnaKI/docx/issues"}"'
display as text "{hline 72}"
log close dxc
