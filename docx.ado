*! version 1.8.0  03dec2026 (no Java in the package: TOC links set with unzipfile/zipfile, docxlabel 2.0.0 in Mata, so everything works in Stata 16 (docx collect: 17); 1.7.0: style(sname) in maintitle/author/date/title/subtitle/paragraph as in putdocx paragraph: no docx defaults then, emphasis via SMCL markup, the TOC keeps its format; one form per bold/italic switch; 1.6.0: font(fspec) as in putdocx paragraph and bold/italic switches in maintitle/author/title/subtitle; document font Arial 11 by default, its name used by docx paragraphs and the TOC; starttoc font() headsize() rowsize(); 1.5.0: TOC links over the whole entry, set at docx save and docx checkpoint; nativelink = putdocx links; no link on the empty TOC line; 1.4.1: minimum Stata 16: TOC links need 18, docx collect needs 17; 1.4.0: SMCL toggles {bf} {it} {ul} {sup} {sub} {sf} {rm} {reset} and {sf:} {rm:} spans; 1.3.0: SMCL markup in docx text, titles, TOC, docx table, docx collect; save option senslabel())
*! docx: extended functions for putdocx; docx label forwards to docxlabel
//capture program drop docx
program define docx, rclass
	version 16
	if "`1'"!="" {
		local subcmd=subinstr("`1'",",","",.)
	    if inlist(strlower("`subcmd'"),"open","begin","start") {
			syntax anything, [*]
		    capture putdocx clear
			// forget forcelink placemarkers of an earlier document
			global DOCX_FL ""
			// document font: Arial 11 unless font() is given; its name is the
			// default of docx titles, author, date, paragraph and the TOC
			global DOCX_TOCFONT ""
			global DOCX_TOCSIZE ""
			docx_docfont, `options'
			putdocx begin, footer(footer1) margin(all,0.5) `docx_bopts'
			putdocx paragraph, tofooter(footer1) halign(center)
			putdocx pagenumber
		}
		else if inlist(strlower("`1'"),"maintitle,","maintitle") {
		    main_title `0'
		}
		else if inlist(strlower("`1'"),"date,","date") {
			// style(sname) as in putdocx paragraph: then no docx defaults
			syntax anything, [STYle(string)]
			if `"`style'"'=="" {
				mata: st_local("pf", _docx_fontopt("", _docx_docfontname(), "16"))
				putdocx paragraph, halign(center) font(`pf')
			}
			else putdocx paragraph, style(`style')
			// numeric daily date, so nformat() applies (it has no effect on strings)
			putdocx text (date(c(current_date),"DMY")), nformat(%tdCCYY-NN-DD)
		}
	    else if inlist(strlower("`1'"),"author,","author") {
		    main_author `0'
		}
		else if inlist(strlower("`1'"),"title,","title") {
		    paragraph_title `0'
		}
		else if inlist(strlower("`1'"),"subtitle,","subtitle") {
		    subparagraph_title `0'
		}
	    else if inlist(strlower("`1'"),"paragraph,","paragraph") {
			// without options: the docx body paragraph; with options (style(sname)
			// or any other putdocx paragraph option): putdocx paragraph with exactly
			// those options, no docx defaults (as docx passed them up to 1.6.0)
			syntax anything, [*]
			if `"`options'"'=="" {
				mata: st_local("pf", _docx_fontopt("", _docx_docfontname(), "11"))
				putdocx paragraph, halign(left) indent(left,0.5) font(`pf')
			}
			else putdocx paragraph, `options'
		}
		else if inlist(strlower("`1'"),"emptylines,","emptylines") {
		    empty_lines `0'
		}
	    else if inlist(strlower("`1'"),"save,","save") {
		    save_docx `0'
			return add
		}
	    else if inlist(strlower("`1'"),"checkpoint,","checkpoint") {
		    save_checkpoint_docx `0'
			// TOC links in the copy (internal checkpoints call
			// save_checkpoint_docx directly and keep the placemarkers)
			if "$DOCX_FL"=="1" {
				syntax anything, name(string) [replace]
				docx_forcelink `"`name'"'
				return add
			}
		}
		else if inlist(strlower("`1'"),"starttoc,","starttoc") {
			syntax [anything], [nopage FONT(string asis) HEADsize(real 13) ROWsize(real 11) *]
			// TOC font: name from font() or the document font; header and row sizes
			// separate; the font of titles (their font() option) is not used here
			if `headsize'<=0 | `rowsize'<=0 {
				display as error "docx starttoc: headsize() and rowsize() must be positive"
				exit 198
			}
			mata: st_local("tn", _docx_tocfontname(st_local("font")))
			global DOCX_TOCFONT `"`tn'"'
			global DOCX_TOCSIZE "`rowsize'"
			putdocx table toc=(1,18), layout(fixed) border(all,nil) cellmargin(bottom,0.125)
			putdocx table toc(.,.), font("`tn'", `rowsize')
			if !("`page'"=="nopage") putdocx table toc(1,17)=("Page"), colspan(2) font("`tn'", `headsize') bold
			putdocx table toc(1,1)=("Contents"), colspan(16) font("`tn'", `headsize') bold
			addtocline, contents( ) page(-1) indentation(0)
		}
	    else if inlist(strlower("`1'"),"tableshader,","tableshader") {
		    tbl_shader `0'
			return add
		}
		else if strlower("`subcmd'")=="label" {
			// forward everything after the subcommand name to docxlabel
			gettoken sub rest : 0, parse(" ,")
			docxlabel `rest'
			return add
		}
		else if strlower("`subcmd'")=="text" {
			// SMCL markup in text (plain putdocx text stays available as putdocx text)
			docx_text_cmd `macval(0)'
		}
		else if strlower("`subcmd'")=="table" {
			// putdocx table syntax; SMCL markup in cell text (tbl(i,j) = ...) and
			// in the cells of tables created by docx table
			docx_table_cmd `macval(0)'
		}
		else if strlower("`subcmd'")=="collect" {
			// putdocx collect; SMCL markup in the cells is applied at once
			docx_collect_cmd `macval(0)'
		}
		else if inlist("`1'","_smclargs","_smclunq","_smclplan","_smclcargs","_smclcplan") {
			// internal: phase 2/3 test hooks
			smcl_text_test `0'
			return add
		}
		else if "`1'"=="_smclparse" {
			// internal: parser test hook (docx _smclparse <strscalar>, stub(name))
			smcl_parse_test `0'
			return add
		}
		else putdocx `0'
	}
	else display "{txt}Error. Type of action not defined.{break}Define {it:open}, {it:maintitle}, {it:author}, {it:date}, {it:text}, {it:table}, {it:collect}, {it:title}, {it:subtitle}, {it:paragraph}, {it:emptylines}, {it:starttoc}, {it:tableshader}, {it:checkpoint}, {it:save} or {it:label}. You can also use docx with putdocx options."
end

program define docx_docfont
	// docx open: font() of putdocx begin, default "Arial", 11; posts its name in
	// global DOCX_FONTNAME and the putdocx begin options in local docx_bopts
	syntax [, FONT(string asis) *]
	if `"`font'"'=="" local font `""Arial", 11"'
	mata: st_global("DOCX_FONTNAME", _docx_fontname(st_local("font")))
	c_local docx_bopts `"`options' font(`font')"'
end

program define main_title
	// italic by default (noitalic), bold adds bold; style(sname) as in putdocx
	// paragraph switches the docx defaults (centred, document font name, size 24,
	// italic) off: then only font() and bold given here are added
	// (one form per switch only: bold and noitalic; with style() noitalic has
	// no effect, italic via {it:} markup in text())
	syntax anything, text(string asis) [newline STYle(string) FONT(string asis) BOLD noITALic]
	if `"`style'"'!="" & "`newline'"=="newline" {
		display as error "docx maintitle: options style() and newline may not be combined (newline continues the paragraph, whose style is already set)"
		exit 198
	}
	local runfont
	if `"`style'"'!="" {
		local popt `"style(`style')"'
		if `"`font'"'!="" local popt `"`popt' font(`font')"'
		putdocx paragraph, `popt'
		local fmt
	}
	else {
		// font(fspec) as in putdocx paragraph (passed unchanged); default: document
		// font name, size 24
		mata: st_local("pf", _docx_fontopt("", _docx_docfontname(), "24"))
		if `"`font'"'!="" local pf `"`font'"'
		if "`newline'"!="newline" {
			putdocx paragraph, halign(center) font(`pf')
		}
		else {
			putdocx text (""), linebreak(1)
			// continues the paragraph: a font() given here goes on the runs
			if `"`font'"'!="" local runfont `"font(`pf')"'
		}
		local fmt = cond("`italic'"=="noitalic", "", "italic")
	}
	tempname sc
	mata: st_strscalar(st_local("sc"), _docx_unquote(st_local("text")))
	smcl_putruns `sc', `fmt' `bold' `runfont'
	scalar drop `sc'
end

program define save_docx, rclass
	// two forms:
	//   docx save filename [, replace append[()] <other putdocx save options> SENSlabel() rc]
	//   docx save, path() filestub() [SENSlabel() rc]  (numbered: stub1.docx, stub2.docx, ...)
	syntax anything(everything) [, path(string) filestub(string) SENSlabel(string) rc FORCElink *]
	if "`forcelink'"!="" {
		display as error "option forcelink not allowed"
		exit 198
	}
	gettoken sub fname : anything
	local fname = strtrim(`"`fname'"')
	if `"`fname'"' != "" {
		if `"`path'`filestub'"' != "" {
			display as error "specify either a filename or path() and filestub(), not both"
			exit 198
		}
		// strip one pair of outer quotes (plain or compound)
		local fname `fname'
		if `"`options'"' != "" local saveopts `", `options'"'
		putdocx save `"`fname'"' `saveopts'
		// putdocx assumes .docx when no extension is given
		mata: st_local("fname", st_local("fname") + (pathsuffix(st_local("fname")) == "" ? ".docx" : ""))
	}
	else {
		if `"`path'"' == "" | `"`filestub'"' == "" {
			display as error "specify a filename, or both path() and filestub()"
			exit 198
		}
		if `"`options'"' != "" {
			display as error `"option(s) `options' only allowed with a filename"'
			exit 198
		}
		// find the next free number
		local x=1
		while fileexists("`path'/`filestub'`x'.docx") {
			local x=`x'+1
		}
		local fname "`path'/`filestub'`x'.docx"
		putdocx save "`fname'"
	}
	// TOC links (1.5.0, always): placemarkers of docx title/subtitle ..., toc
	// -> bookmarks and HYPERLINK fields over the whole TOC entries (all Stata
	// versions); nothing to do for documents without placemarkers
	local fl_run = ("$DOCX_FL"=="1")
	if `fl_run' {
		docx_forcelink `"`fname'"'
		local fl_bm = r(toc_bookmarks)
		local fl_lk = r(toc_links)
	}
	global DOCX_FL ""
	// copy a security label from an example file, if requested
	if `"`senslabel'"'!="" {
		`=cond("`rc'"=="","quietly","")' docxlabel "`fname'", from(`"`senslabel'"')
	}
	// return information
	if `fl_run' {
		return scalar toc_bookmarks = `fl_bm'
		return scalar toc_links = `fl_lk'
	}
	return local fname="`fname'"
end

program define save_checkpoint_docx
	syntax [anything], name(string) [replace]
	if "`replace'"!="replace" {
		confirm new file `"`name'"'
	}
	
	docx_chk_internals
	mata: fname = st_local("name")
	mata: doc_id = strtoreal(st_global("ST__DOCX_ID"))
	mata: rc = _docx_save(doc_id, fname, 1)
end

program define main_author
	// italic by default (noitalic), bold adds bold; style(sname) as in putdocx
	// paragraph switches the docx defaults (centred, document font name, size 16,
	// italic) off: then only font() and bold given here are added (noitalic has
	// no effect; italic via {it:} markup in text())
	syntax anything, text(string asis) [STYle(string) FONT(string asis) BOLD noITALic]
	if `"`style'"'!="" {
		local popt `"style(`style')"'
		if `"`font'"'!="" local popt `"`popt' font(`font')"'
		putdocx paragraph, `popt'
		local fmt
	}
	else {
		// font(fspec) as in putdocx paragraph (passed unchanged); default: document
		// font name, size 16
		mata: st_local("pf", _docx_fontopt("", _docx_docfontname(), "16"))
		if `"`font'"'!="" local pf `"`font'"'
		putdocx paragraph, halign(center) font(`pf')
		local fmt = cond("`italic'"=="noitalic", "", "italic")
	}
	tempname sc
	mata: st_strscalar(st_local("sc"), _docx_unquote(st_local("text")))
	smcl_putruns `sc', `fmt' `bold'
	scalar drop `sc'
end

program define tbl_shader, rclass
	syntax anything, tbl(string asis) [HEADerrow(int -1) Title Notes color1(string asis) color2(string asis)]

	if "`color1'"=="" local color1="navajowhite,black,clear"
	if "`color2'"=="" local color2="antiquewhite,black,clear"
	quietly: capture putdocx describe "`tbl'"
	if _rc!=0 { // `anything' is not an existing table name
		display "Docx table `tbl' is not found."
		error 197
	}
	else {
		local rowmax=r(nrows)
		if `headerrow'<0 {
			capture noisily docx_chk_internals, table
			if _rc {
				display as error "docx tableshader: the number of header rows cannot be detected in this Stata version; specify headerrow(#)"
				exit 199
			}
			quietly save_checkpoint_docx, name("`c(tmpdir)'chkpoint.docx") replace
			quietly find_docx_tbl_header, fname("`c(tmpdir)'chkpoint.docx") tbl(`tbl')
			local headerrow=r(headerrowcount)
			erase "`c(tmpdir)'chkpoint.docx"
		}
		if "`notes'"=="notes" local rowmax=`rowmax'-1
		if "`title'"=="title" local start=1
			else local start=0
		local x1=`start'+`headerrow'+2 // start with white row after header
		forvalues i=`x1'(2)`rowmax' {
			putdocx table `tbl'(`i',.), shading(`color2')
		}
		local x1=`start'+1
		local x2=`start'+`headerrow'
		forvalues i=`x1'(1)`x2' {
			putdocx table `tbl'(`i',.), shading(`color1')
		}
	}
	return local tablename="`tbl'"
	if "`title'"== "title" return local title="yes"
		else return local title="no"
	if "`notes'"== "notes" return local notes="yes"
		else return local notes="no"
	return scalar header_rows=`headerrow'
end

// TOC link mode of docx title/subtitle (1.5.0): the whole-line link
// (internally "forcelink") is the only scheme besides nativelink: every toc
// line gets placemarkers that docx save / docx checkpoint turn into a HYPERLINK
// field + heading bookmark; nativelink gives putdocx's own links (Stata 18+,
// plain putdocx save works).
// r(forcelink) = "forcelink" or ""
program define docx_linkmode, rclass
	syntax , [toc(string) nativelink]
	if "`nativelink'"!="" & "`toc'"=="" {
		display as error "option nativelink requires option toc"
		exit 198
	}
	return local forcelink = cond("`toc'"!="" & "`nativelink'"=="", "forcelink", "")
end

program define paragraph_title
	// bold by default (nobold), italic adds italic; style() switches the defaults
	// off; the TOC keeps its own font
	syntax anything, text(string asis) [toc PAGEnumber(integer -1) NATivelink FONT(string asis) STYle(string) noBOLD ITALic]
	docx_linkmode, toc(`toc') `nativelink'
	local forcelink `"`r(forcelink)'"'
	tempname sc
	mata: st_strscalar(st_local("sc"), _docx_unquote(st_local("text")))
	if "`toc'"!="" {
	    //paragraph title needs to be added to table of contents
		//if pagenumber==-1, no pagenumber shall be entered
		addtocline, csc(`sc') page(`pagenumber') indentation(0) `forcelink'
		local flrow = r(toc_row)
		// bookmark() needs Stata 18; older versions get the TOC line without link;
		// forcelink (default): placemarker now, bookmark at docx save / checkpoint
		if "`forcelink'"=="" & cond("$DOCX_SIMVERSION"=="",c(stata_version),real("$DOCX_SIMVERSION"))>=18 local book_mark="bookmark(toc_bm`flrow')"
	}
	// style(sname), font(fspec) as in putdocx paragraph (passed unchanged).
	// Without style(): halign(left), font() default document font name, size 13,
	// bold unless nobold (as up to 1.6.0). With style(): the Word style decides;
	// only font() and italic given here are added (nobold has no effect; bold via
	// {bf:} markup in text()). One form per switch only (never bold and nobold)
	if `"`style'"'=="" {
		mata: st_local("pf", _docx_fontopt("", _docx_docfontname(), "13"))
		if `"`font'"'!="" local pf `"`font'"'
		putdocx paragraph, halign(left) font(`pf')
		local fmt = cond("`bold'"=="nobold", "", "bold")
	}
	else {
		local popt `"style(`style')"'
		if `"`font'"'!="" local popt `"`popt' font(`font')"'
		putdocx paragraph, `popt'
		local fmt
	}
	if "`forcelink'"!="" putdocx text ("@@DOCXBM`flrow'@@")
	smcl_putruns `sc', `fmt' `italic' `book_mark'
	scalar drop `sc'
end

program define subparagraph_title
	// bold by default (nobold), italic adds italic; style() switches the defaults
	// off; the TOC keeps its own font
	syntax anything, text(string asis) [toc PAGEnumber(integer -1) indentation(integer 1) NATivelink FONT(string asis) STYle(string) noBOLD ITALic]
	docx_linkmode, toc(`toc') `nativelink'
	local forcelink `"`r(forcelink)'"'
	tempname sc
	mata: st_strscalar(st_local("sc"), _docx_unquote(st_local("text")))
	if "`toc'"!="" {
	    //paragraph title needs to be added to table of contents
		//if pagenumber==-1, no pagenumber shall be entered
		addtocline, csc(`sc') page(`pagenumber') indentation(`indentation') `forcelink'
		local flrow = r(toc_row)
		// bookmark() needs Stata 18; older versions get the TOC line without link;
		// forcelink (default): placemarker now, bookmark at docx save / checkpoint
		if "`forcelink'"=="" & cond("$DOCX_SIMVERSION"=="",c(stata_version),real("$DOCX_SIMVERSION"))>=18 local book_mark="bookmark(toc_bm`flrow')"
	}
	// style(sname), font(fspec) as in putdocx paragraph (passed unchanged).
	// Without style(): halign(left), font() default document font name, size 11,
	// bold unless nobold (as up to 1.6.0). With style(): the Word style decides;
	// only font() and italic given here are added (nobold has no effect; bold via
	// {bf:} markup in text()). One form per switch only (never bold and nobold)
	if `"`style'"'=="" {
		mata: st_local("pf", _docx_fontopt("", _docx_docfontname(), "11"))
		if `"`font'"'!="" local pf `"`font'"'
		putdocx paragraph, halign(left) font(`pf')
		local fmt = cond("`bold'"=="nobold", "", "bold")
	}
	else {
		local popt `"style(`style')"'
		if `"`font'"'!="" local popt `"`popt' font(`font')"'
		putdocx paragraph, `popt'
		local fmt
	}
	if "`forcelink'"!="" putdocx text ("@@DOCXBM`flrow'@@")
	smcl_putruns `sc', `fmt' `italic' `book_mark'
	scalar drop `sc'
end

program define empty_lines
	syntax anything, lines(integer)
	putdocx text (""), linebreak(`lines')
end

program define addtocline, rclass
	// contents(): literal text; csc(): name of a string scalar with the text (exact)
	syntax, page(integer) indentation(integer) [contents(string asis) csc(name) forcelink]
	//if page==-1, no pagenumber shall be entered
	quietly putdocx describe toc
	local y=r(nrows)
	local y1=r(nrows)+1
	local x0=r(ncols)-1
	local x=`indentation'+1
	local x1=r(ncols)-2-`indentation'
	putdocx table toc(`y',.), addrows(1)
	// TOC row font (docx starttoc): name and row size; new rows get no font
	// from the table, so every cell call sets it
	local tfn `"$DOCX_TOCFONT"'
	if `"`tfn'"'=="" mata: st_local("tfn", _docx_docfontname())
	local tfs "$DOCX_TOCSIZE"
	if "`tfs'"=="" local tfs 11
	local tf `"font("`tfn'", `tfs')"'
	if "`page'"!="-1" {
		putdocx table toc(`y1',`x0')=("`page'"), colspan(2) `tf'
	}
	// bookmarklink() needs Stata 18 (putdocx bookmarks); older versions: no link
	// forcelink (default): no putdocx link; a placemarker run at the end of the cell
	// is replaced at docx save / checkpoint by one HYPERLINK field over the cell
	// the empty line under the TOC header (docx starttoc) gets no link: there is
	// no heading with bookmark toc_bm2 (up to 1.5.0 it linked to a missing bookmark)
	local bml
	if "`forcelink'"=="" & cond("$DOCX_SIMVERSION"=="",c(stata_version),real("$DOCX_SIMVERSION"))>=18 & !("`csc'"=="" & strtrim(`"`contents'"')=="") {
		local bml "bookmarklink(toc_bm`y1')"
	}
	if "`csc'"!="" {
		// SMCL runs; bookmarklink() on every run keeps every run linked (P18 P3)
		smcl_putcell `csc', docxcell(toc(`y1',`x')) docxquiet colspan(`x1') `bml' `tf'
	}
	else putdocx table toc(`y1',`x')=("`contents'"), colspan(`x1') `bml' `tf'
	// nativelink: putdocx drops font() on linked cell runs (T28), and a later
	// no-text font() call does not reach them either (T44 run 2026-12-02): such
	// lines show the document default font (documented limitation)
	if "`forcelink'"!="" {
		putdocx table toc(`y1',`x')=("@@DOCXLK`y1'@@"), append
		global DOCX_FL "1"
	}
	return scalar toc_row=`y1'
end

program define docx_abspath
	// absolute path with / (docx_forcelink changes the working folder while
	// it unpacks and repacks the file)
	args path
	local p = subinstr(`"`path'"', "\", "/", .)
	if !(substr(`"`p'"', 1, 1) == "/" | regexm(`"`p'"', "^[A-Za-z]:/")) {
		local p = subinstr(c(pwd), "\", "/", .) + "/" + `"`p'"'
	}
	c_local docx_path `"`p'"'
end

program define docx_forcelink, rclass
	// docx save / docx checkpoint (TOC links): in word/document.xml of the saved file, the run
	// @@DOCXBM#@@ in a heading becomes bookmarkStart toc_bm# (bookmarkEnd at the
	// end of the paragraph), and the run @@DOCXLK#@@ in a TOC cell is removed and
	// all runs of that cell paragraph become the result of one Word field
	// HYPERLINK \l "toc_bm#", with the Hyperlink character style (their
	// formatting is kept).
	// Works in every Stata version (no putdocx bookmarks needed). Zip I/O with
	// Stata's unzipfile and zipfile (1.8.0; Java before, which Stata 16 lacks);
	// zipfile's backslashes in entry names are turned into "/" (_docx_zipslash()).
	args file
	docx_abspath `"`file'"'
	local fl_zip `"`docx_path'"'
	confirm file `"`fl_zip'"'
	tempfile tf fl_new
	local ud "`tf'_fl"
	local fl_out "`tf'_fl.zip"
	local cpwd `"`c(pwd)'"'
	capture docx_removedir "`ud'"
	quietly mkdir "`ud'"
	quietly cd "`ud'"
	capture quietly unzipfile `"`fl_zip'"', replace
	local urc = _rc
	quietly cd `"`cpwd'"'
	local fl_xml "`ud'/word/document.xml"
	if !`urc' {
		capture confirm file "`fl_xml'"
		if _rc local urc 692
	}
	if `urc' {
		capture docx_removedir "`ud'"
		display as error `"docx (TOC links): word/document.xml of `fl_zip' could not be unpacked (rc `urc'); links not set"'
		exit `urc'
	}
	mata: _docx_fl_file(st_local("fl_xml"), st_local("fl_new"))
	if "`_fl_changed'"=="1" {
		capture copy "`fl_new'" "`fl_xml'", replace
		local zrc = _rc
		if !`zrc' {
			mata: st_local("items", _docx_zipitems(st_local("ud")))
			quietly cd "`ud'"
			capture quietly zipfile `items', saving("`fl_out'", replace)
			local zrc = _rc
			quietly cd `"`cpwd'"'
			if !`zrc' {
				// zip entry names with "/" (zipfile writes "\" on Windows)
				mata: st_local("nfix", strofreal(_docx_zipslash(st_local("fl_out"))))
				if `nfix' < 0 local zrc 692
			}
		}
		capture docx_removedir "`ud'"
		if `zrc' {
			capture erase "`fl_out'"
			display as error "docx (TOC links): the file could not be repacked (rc `zrc'); links not set"
			exit 692
		}
		capture copy "`fl_out'" `"`fl_zip'"', replace
		local crc = _rc
		capture erase "`fl_out'"
		if `crc' {
			display as error `"docx (TOC links): could not write `fl_zip' (rc `crc'); is the file open in Word?"'
			exit 603
		}
	}
	else capture docx_removedir "`ud'"
	if `_fl_bad' {
		display as text "{p}note: docx (TOC links): `_fl_bad' placemarker(s) not in the expected place were removed without setting a link{p_end}"
	}
	if `_fl_bm' != `_fl_lk' {
		display as text "{p}note: docx (TOC links): `_fl_bm' heading bookmark(s) but `_fl_lk' table-of-contents link(s){p_end}"
	}
	return scalar toc_bookmarks = `_fl_bm'
	return scalar toc_links = `_fl_lk'
end

// Hidden global DOCX_SIMVERSION (e.g. 16.1) makes the version gates of docx
// (nativelink >= 18, docx collect >= 17) act as in that version, so the older
// paths can be tested in Stata 19 (1.8.0)

program define docx_chk_internals
	// _docx_save() and the other [M-5] _docx*() functions are documented (Stata 13+);
	// not documented: the putdocx global ST__DOCX_ID (document handle) and
	// _docx_table_get_info() (table index) -> check them, clear message if missing
	syntax [, table]
	if `"$ST__DOCX_ID"'=="" {
		display as error "docx: putdocx document handle (global ST__DOCX_ID) not found in Stata " c(stata_version) "; is a document open?"
		exit 199
	}
	if "`table'"!="" {
		capture mata: mata which _docx_table_get_info()
		if _rc {
			display as error "docx: the putdocx internal _docx_table_get_info() is not available in Stata " c(stata_version)
			exit 199
		}
	}
end

program define find_table_index, rclass
	syntax anything(name=tblname)
	docx_chk_internals, table
	
	mata: tbl = st_local("tblname")
	mata: doc_id = strtoreal(st_global("ST__DOCX_ID"))
	mata: tinfo = J(1,3,.)
	mata: sret = _docx_table_get_info(doc_id, tbl)
	mata: stinfo = tokens(sret, "|")
	mata: st_local("tbl_index", stinfo[1])
	return scalar tbl_index=`tbl_index'
end

program define find_docx_tbl_header, rclass
	syntax, fname(string) TBLname(string asis)
	quietly find_table_index `tblname'
	local tblnum=`r(tbl_index)'
	
	local cpwd=c(pwd)
	// unpack everything in a temporary directory
	quietly {
		cd "`c(tmpdir)'"
		capture docx_removedir "`c(tmpdir)'docx_file_unzip"
		mkdir "`c(tmpdir)'docx_file_unzip"
		
		cd "`c(tmpdir)'docx_file_unzip"
		unzipfile `"`fname'"', replace
	}

	// open the document and count header rows
	file open docfile using "word/document.xml", read text

	local continue=1
	local tbl_i=0
	local headerrowcount=0
	while `continue'==1 {
		file read docfile line
		if r(eof)==1 local continue=0
		if strpos(`"`line'"',"</w:tbl>")!=0 local tbl_i=`tbl_i'+1
		if `tbl_i'>`tblnum' local continue=0
		if strpos(`"`line'"',`"<w:tblHeader w:val="true"/>"')!=0 & `tbl_i'==`tblnum' local headerrowcount=`headerrowcount'+1
	}
 
	file close docfile
	cd `"`cpwd'"'
	quietly docx_removedir "`c(tmpdir)'docx_file_unzip"
	
	return scalar headerrowcount=`headerrowcount'
end

program define docx_removedir
	syntax anything(name=path)
	capture rmdir `path'
	if _rc!=0 {
		// remove all files in the directory
		local filelist: dir `path' files "*.*"
		foreach i of local filelist {
			local fname=`path/' + "/`i'"
			erase `"`fname'"'
		}
		// try to remove all subdirectories in the directory
		local dirlist: dir `path' dirs "*"
		foreach i of local dirlist {
			local dname=`path/' + "/`i'"
			docx_removedir `"`dname'"'
		}
		capture rmdir `path'
	}
end

program define docx_text_cmd
	// docx text "markup" [, putdocx text options]     (also compound-quoted or bare text)
	// docx text (exp) [, putdocx text options]        (string exp: markup parsed;
	//                                                   numeric exp or nformat(): putdocx text)
	tempname sc
	mata: st_local("kind", strofreal(_docx_text_args(st_local("0"), st_local("sc"))))
	if `kind'==0 {
		display as error "docx text: text or (expression) required"
		exit 198
	}
	if `kind'==2 {
		if `_a_nformat' {
			putdocx `macval(0)'
			exit
		}
		capture scalar `sc' = `macval(_a_expr)'
		if _rc {
			// let putdocx report the error in the expression
			putdocx `macval(0)'
			exit
		}
		mata: st_local("isnum", strofreal(_docx_isnumsc(st_local("sc"))))
		if `isnum' {
			scalar drop `sc'
			putdocx `macval(0)'
			exit
		}
	}
	local c
	if `"`macval(_a_opts)'"' != "" local c ","
	capture noisily smcl_putruns `sc' `c' `macval(_a_opts)'
	local rc = _rc
	capture scalar drop `sc'
	exit `rc'
end

program define smcl_putruns
	// writes string scalar <src> as SMCL runs into the current paragraph;
	// the options are putdocx text options (bookmark() goes on the first run,
	// linebreak on the last, trim trims the outer runs, the rest on every run)
	syntax name(name=src) [, *]
	tempname r
	mata: _docx_smcl_plan(st_strscalar(st_local("src")), st_local("options"), st_local("r"))
	if `"`macval(_smcl_warn)'"' != "" {
		mata: _docx_smcl_note(st_local("_smcl_warn"))
	}
	local rc 0
	forvalues i = 1/`_smcl_n' {
		local o `"`macval(_smcl_o`i')'"'
		if `"`macval(o)'"' != "" local o `", `macval(o)'"'
		capture noisily putdocx text (`r'`i') `macval(o)'
		local rc = _rc
		if `rc' continue, break
	}
	mata: _docx_smcl_drop(st_local("r"), `_smcl_n')
	if `rc' exit `rc'
end

program define docx_table_cmd
	// putdocx table syntax:
	//   docx table tblname = ... [, options]         putdocx table, then the cells
	//                                                with markup are rewritten
	//   docx table tblname(i,j) = (exp) [, options]  cell text with SMCL markup (also
	//                                                "text", compound-quoted or bare);
	//                                                a number, nformat() or an evaluation
	//                                                error go to putdocx table unchanged,
	//                                                and so do = image(...), = table(...)
	//   any other form (no =): putdocx table unchanged
	tempname sc
	mata: st_local("kind", strofreal(_docx_cell_args(st_local("0"), st_local("sc"))))
	if `kind'==-1 {
		putdocx `macval(0)'
		exit
	}
	if strpos(`"`_c_target'"', "(")==0 {
		// a new table; = (r,c) is empty, memtable/toheader/tofooter tables are
		// not in the document body: nothing to scan
		capture scalar drop `sc'
		putdocx `macval(0)'
		local o = " " + strlower(`"`macval(_a_opts)'"')
		if `kind'==1 & !strpos(`"`o'"', " memtable") & !strpos(`"`o'"', " tohead") & !strpos(`"`o'"', " tofoot") {
			docx_smcl_table `_c_target'
		}
		exit
	}
	if `kind'==0 {
		display as error "docx table: text or (expression) required after ="
		exit 198
	}
	if `kind'==3 {
		putdocx table `macval(_c_rest)'
		exit
	}
	if `kind'==2 {
		if `_a_nformat' {
			putdocx table `macval(_c_rest)'
			exit
		}
		capture scalar `sc' = `macval(_a_expr)'
		if _rc {
			putdocx table `macval(_c_rest)'
			exit
		}
		mata: st_local("isnum", strofreal(_docx_isnumsc(st_local("sc"))))
		if `isnum' {
			scalar drop `sc'
			putdocx table `macval(_c_rest)'
			exit
		}
	}
	capture noisily smcl_putcell `sc', docxcell(`macval(_c_target)') `macval(_a_opts)'
	local rc = _rc
	capture scalar drop `sc'
	exit `rc'
end

program define docx_collect_cmd
	// docx collect [, putdocx collect options]: putdocx collect, then the cells
	// with markup are rewritten; without tablename() it gets the name _docxcN
	if cond("$DOCX_SIMVERSION"=="",c(stata_version),real("$DOCX_SIMVERSION"))<17 {
		display as error "docx collect requires Stata 17 or later (putdocx collect); this is Stata " c(stata_version)
		exit 199
	}
	mata: _docx_collect_opt(st_local("0"), "")
	local tname `"`_t_tn'"'
	if `"`tname'"'=="" {
		docx_smcl_seq
		local tname "_docxc`seq'"
		mata: _docx_collect_opt(st_local("0"), "tablename(" + st_local("tname") + ")")
	}
	putdocx `macval(_t_line)'
	docx_smcl_table `tname'
end

program define docx_smcl_table, rclass
	// markup in the cells of table tname that putdocx filled itself
	// (data(), matrix(), etable, collect): finds the cells with recognised
	// markup in a checkpoint copy and rewrites them at once with putdocx
	syntax name(name=tname)
	capture docx_chk_internals, table
	if _rc {
		display as text "{p}note: SMCL markup in the cells of table `tname' not applied: putdocx internals that docx needs for this are missing in Stata " c(stata_version) "{p_end}"
		return scalar n_cells = 0
		exit
	}
	quietly find_table_index `tname'
	local idx = r(tbl_index)
	local ck "`c(tmpdir)'docx_smcl_tscan.docx"
	local ud "`c(tmpdir)'docx_smcl_tscan"
	quietly save_checkpoint_docx, name("`ck'") replace
	local cpwd `"`c(pwd)'"'
	capture docx_removedir "`ud'"
	quietly mkdir "`ud'"
	quietly cd "`ud'"
	capture unzipfile "`ck'", replace
	local urc = _rc
	quietly cd `"`cpwd'"'
	if `urc' {
		capture docx_removedir "`ud'"
		capture erase "`ck'"
		display as error "docx: the checkpoint copy could not be unpacked (rc `urc'); SMCL markup in table `tname' not applied"
		exit `urc'
	}
	tempname s
	mata: _docx_tscan(st_local("ud") + "/word/document.xml", `idx', st_local("s"))
	capture docx_removedir "`ud'"
	capture erase "`ck'"
	if `"`macval(_ts_warn)'"' != "" {
		mata: _docx_smcl_note(st_local("_ts_warn"))
	}
	local rc 0
	forvalues k = 1/`_ts_n' {
		if !`rc' {
			capture noisily smcl_putcell `s'`k', docxcell(`tname'(`_ts_c`k'')) `_ts_o`k''
			local rc = _rc
		}
		capture scalar drop `s'`k'
	}
	if `rc' exit `rc'
	return scalar n_cells = `_ts_n'
end

program define smcl_putcell
	// writes string scalar <src> as SMCL runs into table cell docxcell();
	// the options are putdocx table cell options: cell-level ones (halign,
	// valign, colspan, rowspan, span, width, height, border, append) on the
	// first call, run options as in smcl_putruns, append on later runs
	// docxquiet: no markup note (TOC cells; the title itself shows it)
	syntax name(name=src), docxcell(string) [docxquiet *]
	tempname r
	mata: _docx_cell_plan(st_strscalar(st_local("src")), st_local("options"), st_local("r"))
	if `"`macval(_smcl_warn)'"' != "" & "`docxquiet'"=="" {
		mata: _docx_smcl_note(st_local("_smcl_warn"))
	}
	if "`_smcl_any'"=="1" {
		// putdocx drops the run format of linked runs in cells (T28): links
		// only on the runs without markup format
		mata: _docx_cell_linkfix(st_strscalar(st_local("src")), `_smcl_n')
	}
	local rc 0
	forvalues i = 1/`_smcl_n' {
		local o `"`macval(_smcl_o`i')'"'
		if `"`macval(o)'"' != "" local o `", `macval(o)'"'
		capture noisily putdocx table `docxcell' = (`r'`i') `macval(o)'
		local rc = _rc
		if `rc' continue, break
	}
	mata: _docx_smcl_drop(st_local("r"), `_smcl_n')
	if `rc' exit `rc'
end

program define docx_smcl_seq
	// next number for hidden marker bookmarks, returned in local seq
	local n = 0$DOCX_SMCL_SEQ + 1
	global DOCX_SMCL_SEQ `n'
	c_local seq `n'
end

program define smcl_text_test, rclass
	// internal test hooks (used by test_docx.do), all text in string scalars:
	//   docx _smclargs <sc>, stub(s)         -> <s>a (arg), <s>o (opts); r(kind)
	//   docx _smclunq <sc>, stub(s)          -> <s> (one quote pair stripped)
	//   docx _smclplan <sctext> <scopts>, stub(s) -> <s>1..<s>N; r(n), r(o1)..r(oN)
	//   docx _smclcargs <sc>, stub(s)        -> <s>t (target), <s>a, <s>o; r(kind)
	//   docx _smclcplan <sctext> <scopts>, stub(s) -> as _smclplan, cell plan
	syntax anything, stub(name)
	gettoken sub rest : anything
	gettoken a1 rest : rest
	gettoken a2 rest : rest
	if "`sub'"=="_smclargs" {
		mata: st_local("k", strofreal(_docx_hook_args(st_local("a1"), st_local("stub"))))
		return local kind "`k'"
	}
	else if "`sub'"=="_smclcargs" {
		mata: st_local("k", strofreal(_docx_hook_cargs(st_local("a1"), st_local("stub"))))
		return local kind "`k'"
	}
	else if "`sub'"=="_smclunq" {
		mata: st_strscalar(st_local("stub"), _docx_unquote(st_strscalar(st_local("a1"))))
	}
	else {
		if "`sub'"=="_smclcplan" {
			mata: _docx_cell_plan(st_strscalar(st_local("a1")), st_strscalar(st_local("a2")), st_local("stub"))
		}
		else {
			mata: _docx_smcl_plan(st_strscalar(st_local("a1")), st_strscalar(st_local("a2")), st_local("stub"))
		}
		return local n "`_smcl_n'"
		forvalues i = 1/`_smcl_n' {
			return local o`i' `"`macval(_smcl_o`i')'"'
		}
	}
end

program define smcl_parse_test, rclass
	// parses the string scalar <sc>; run texts go to string scalars <stub>1..<stub>N,
	// r(n) r(any) r(warn) r(f1)..r(fN) as locals (internal, used by test_docx.do)
	syntax anything, stub(name)
	gettoken sub sc : anything
	local sc = strtrim("`sc'")
	mata: _docx_smcl_post(st_strscalar(st_local("sc")), st_local("stub"))
	return local n "`_smcl_n'"
	return local any "`_smcl_any'"
	return local warn `"`macval(_smcl_warn)'"'
	forvalues i = 1/`_smcl_n' {
		return local f`i' "`_smcl_f`i''"
	}
end

* ---------------------------------------------------------------------------
* SMCL run parser (port of smcl_parse_ref.py; same rules and test table).
* No backticks, dollar signs or comment openers in Mata strings: the ado is
* macro-expanded at load.
* ---------------------------------------------------------------------------
version 16
mata:

struct _docx_smcl_state {
	real colvector kind, mt, skip, fc, fs, fv, os, tp, op, oa
	string colvector txt, o
	real scalar n, fp, on, b, i, u, sc, anyrec, cp, ca
	string scalar warn
}

// number of leading ASCII letters of t
real scalar _docx_smcl_nalpha(string scalar t)
{
	real scalar j, L
	string scalar abc
	abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
	L = strlen(t)
	for (j = 1; j <= L; j++) {
		if (strpos(abc, substr(t, j, 1)) == 0) break
	}
	return(j - 1)
}

// toggle code of a name: 1 bf, 2 it, 3 ul, 4 sup, 5 sub, 6 sf/rm, 7 reset, else 0
real scalar _docx_smcl_togglecode(string scalar name)
{
	if (name == "bf") return(1)
	if (name == "it") return(2)
	if (name == "ul") return(3)
	if (name == "sup" | name == "superscript") return(4)
	if (name == "sub" | name == "subscript") return(5)
	if (name == "sf" | name == "rm") return(6)
	if (name == "reset") return(7)
	return(0)
}

// byte length of an atom ({c -(}, {c )-}, {&name}, toggle {bf} {it} {ul} {sup}
// {superscript} {sub} {subscript} {sf} {rm} {reset}, blanks before the
// closing brace allowed) starting at i, else 0
real scalar _docx_smcl_atomlen(string scalar s, real scalar i)
{
	real scalar m, j
	if (substr(s, i, 6) == "{c -(}" | substr(s, i, 6) == "{c )-}") return(6)
	if (substr(s, i, 1) != "{") return(0)
	if (substr(s, i + 1, 1) == "&") {
		m = _docx_smcl_nalpha(substr(s, i + 2, .))
		if (m > 0 & substr(s, i + 2 + m, 1) == "}") return(m + 3)
		return(0)
	}
	m = _docx_smcl_nalpha(substr(s, i + 1, .))
	if (m == 0) return(0)
	if (_docx_smcl_togglecode(substr(s, i + 1, m)) == 0) return(0)
	j = i + 1 + m
	while (substr(s, j, 1) == " ") j = j + 1
	if (substr(s, j, 1) == "}") return(j - i + 1)
	return(0)
}

// tokens: kind 1 atom, 2 open, 3 close, 4 text; pos = start byte; returns the count
real scalar _docx_smcl_tok(string scalar s, real colvector kind, string colvector txt,
	real colvector pos)
{
	real scalar n, i, j, L, m
	string scalar c
	L = strlen(s)
	kind = J(L, 1, 0)
	txt = J(L, 1, "")
	pos = J(L, 1, 0)
	n = 0
	i = 1
	while (i <= L) {
		m = _docx_smcl_atomlen(s, i)
		c = substr(s, i, 1)
		n = n + 1
		pos[n] = i
		if (m > 0) {
			kind[n] = 1
			txt[n] = substr(s, i, m)
			i = i + m
		}
		else if (c == "{" | c == "}") {
			kind[n] = (c == "{" ? 2 : 3)
			txt[n] = c
			i = i + 1
		}
		else {
			for (j = i; j <= L; j++) {
				c = substr(s, j, 1)
				if (c == "{" | c == "}") break
			}
			kind[n] = 4
			txt[n] = substr(s, i, j - i)
			i = j
		}
	}
	return(n)
}

// brace matching: mt[k] = index of the partner, 0 if unmatched
real colvector _docx_smcl_match(real colvector kind, real scalar n, real scalar unbal)
{
	real colvector mt, st
	real scalar k, sp, o
	mt = J(n, 1, 0)
	st = J(n, 1, 0)
	sp = 0
	for (k = 1; k <= n; k++) {
		if (kind[k] == 2) {
			sp = sp + 1
			st[sp] = k
		}
		else if (kind[k] == 3) {
			if (sp > 0) {
				o = st[sp]
				sp = sp - 1
				mt[o] = k
				mt[k] = o
			}
			else unbal = 1
		}
	}
	if (sp > 0) unbal = 1
	return(mt)
}

// colon form: 1 bf, 2 it, 3 ul, 4 superscript, 5 subscript, 6 sf/rm,
// 0 unknown (case-sensitive)
real scalar _docx_smcl_stylecode(string scalar name)
{
	if (name == "bf") return(1)
	if (name == "it") return(2)
	if (name == "ul") return(3)
	if (name == "sup" | name == "superscript") return(4)
	if (name == "sub" | name == "subscript") return(5)
	if (name == "sf" | name == "rm") return(6)
	return(0)
}

string scalar _docx_smcl_fmt(real scalar code)
{
	string scalar f
	f = ""
	if (mod(code, 2) == 1) f = f + " bold"
	if (mod(floor(code / 2), 2) == 1) f = f + " italic"
	if (mod(floor(code / 4), 2) == 1) f = f + " underline"
	if (floor(code / 8) == 1) f = f + " script(super)"
	if (floor(code / 8) == 2) f = f + " script(sub)"
	return(strtrim(f))
}

void _docx_smcl_addwarn(struct _docx_smcl_state scalar S, string scalar msg)
{
	if (strpos(S.warn, msg) > 0) return
	S.warn = S.warn + (S.warn == "" ? "" : "; ") + msg
}

void _docx_smcl_emit(struct _docx_smcl_state scalar S, string scalar t)
{
	if (t == "") return
	S.on = S.on + 1
	S.o[S.on] = t
	S.os[S.on] = (S.b > 0) + 2 * (S.i > 0) + 4 * (S.u > 0) + 8 * S.sc
	S.op[S.on] = S.cp
	S.oa[S.on] = S.ca
}

void _docx_smcl_atom(struct _docx_smcl_state scalar S, string scalar t)
{
	string scalar sym
	real scalar tg
	if (substr(t, 2, 1) != "&" & t != "{c -(}" & t != "{c )-}") {
		// toggle (1.4.0): graph rules, face (bold, italic or underline)
		// single-valued, no off by repeat
		tg = _docx_smcl_togglecode(strrtrim(substr(t, 2, strlen(t) - 2)))
		if (tg == 4 | tg == 5) S.sc = tg - 3
		else {
			S.b = (tg == 1)
			S.i = (tg == 2)
			S.u = (tg == 3)
			if (tg == 7) S.sc = 0
		}
		S.anyrec = 1
		return
	}
	if (t == "{c -(}") {
		_docx_smcl_emit(S, "{")
		S.anyrec = 1
		return
	}
	if (t == "{c )-}") {
		_docx_smcl_emit(S, "}")
		S.anyrec = 1
		return
	}
	sym = _docx_smcl_sym(substr(t, 3, strlen(t) - 3))
	if (sym != "") {
		_docx_smcl_emit(S, sym)
		S.anyrec = 1
	}
	else {
		S.ca = 0
		_docx_smcl_emit(S, t)
		_docx_smcl_addwarn(S, "unknown directive " + t + " kept as text")
	}
}

void _docx_smcl_open(struct _docx_smcl_state scalar S, real scalar k)
{
	string scalar nt, c
	real scalar m, st
	nt = ""
	if (k < S.n) {
		if (S.kind[k + 1] == 4) nt = S.txt[k + 1]
	}
	m = _docx_smcl_nalpha(nt)
	c = substr(nt, m + 1, 1)
	st = 0
	if (m > 0 & c == ":") st = _docx_smcl_stylecode(substr(nt, 1, m))
	if (S.mt[k] > 0 & st > 0) {
		S.skip[k + 1] = m + 1
		S.fp = S.fp + 1
		S.fc[S.fp] = S.mt[k]
		S.fs[S.fp] = st
		// each span saves only its own attribute (script or face; the
		// face = bold + 2 italic + 4 underline)
		if (st == 4 | st == 5) {
			S.fv[S.fp] = S.sc
			S.sc = st - 3
		}
		else {
			S.fv[S.fp] = S.b + 2 * S.i + 4 * S.u
			if (st == 1) S.b = 1
			else if (st == 2) S.i = 1
			else if (st == 3) S.u = 1
			else {
				S.b = 0
				S.i = 0
				S.u = 0
			}
		}
		S.anyrec = 1
		return
	}
	_docx_smcl_emit(S, "{")
	if (S.mt[k] == 0) return
	S.fp = S.fp + 1
	S.fc[S.fp] = S.mt[k]
	S.fs[S.fp] = 0
	if (m == 0) return
	if (c == ":") _docx_smcl_addwarn(S, "unknown directive {" + substr(nt, 1, m) + ": kept as text")
	else if (c == "" & k + 2 <= S.n) {
		if (S.kind[k + 2] == 3) _docx_smcl_addwarn(S, "unknown directive {" + nt + " kept as text")
	}
}

void _docx_smcl_close(struct _docx_smcl_state scalar S, real scalar k)
{
	real scalar st
	if (S.fp > 0) {
		if (S.fc[S.fp] == k) {
			st = S.fs[S.fp]
			S.fp = S.fp - 1
			if (st == 0) _docx_smcl_emit(S, "}")
			else if (st == 4 | st == 5) S.sc = S.fv[S.fp + 1]
			else {
				S.b = mod(S.fv[S.fp + 1], 2)
				S.i = mod(floor(S.fv[S.fp + 1] / 2), 2)
				S.u = floor(S.fv[S.fp + 1] / 4)
			}
			return
		}
	}
	_docx_smcl_emit(S, "}")
}

// the parser walk: tokenise, match braces, emit pieces o/os with source
// byte position op and atom flag oa (phase 4 keeps the positions)
void _docx_smcl_walk(string scalar s, struct _docx_smcl_state scalar S)
{
	real colvector kind, pos
	string colvector txt
	real scalar k, n, unbal
	unbal = 0
	n = _docx_smcl_tok(s, kind, txt, pos)
	S.n = n
	S.kind = kind
	S.txt = txt
	S.tp = pos
	S.mt = _docx_smcl_match(kind, n, unbal)
	S.skip = J(n, 1, 0)
	S.fc = J(n, 1, 0)
	S.fs = J(n, 1, 0)
	S.fv = J(n, 1, 0)
	S.o = J(n, 1, "")
	S.os = J(n, 1, 0)
	S.op = J(n, 1, 0)
	S.oa = J(n, 1, 0)
	S.fp = 0
	S.on = 0
	S.b = 0
	S.i = 0
	S.u = 0
	S.sc = 0
	S.anyrec = 0
	S.cp = 0
	S.ca = 0
	S.warn = ""
	if (unbal) _docx_smcl_addwarn(S, "unbalanced braces kept as text")
	for (k = 1; k <= n; k++) {
		S.cp = S.tp[k]
		S.ca = 0
		if (S.kind[k] == 4) {
			S.cp = S.tp[k] + S.skip[k]
			_docx_smcl_emit(S, substr(S.txt[k], S.skip[k] + 1, .))
		}
		else if (S.kind[k] == 1) {
			S.ca = 1
			_docx_smcl_atom(S, S.txt[k])
		}
		else if (S.kind[k] == 2) _docx_smcl_open(S, k)
		else _docx_smcl_close(S, k)
	}
}

// parse s into runs: T = texts, F = putdocx option strings, warn = notes;
// returns 1 if any directive was recognised, else 0 (then T = s, F = "")
real scalar _docx_smcl_runs(string scalar s, string colvector T, string colvector F, string scalar warn)
{
	struct _docx_smcl_state scalar S
	real colvector rc
	real scalar k, nr
	_docx_smcl_walk(s, S)
	warn = S.warn
	if (S.anyrec == 0) {
		T = s
		F = ""
		return(0)
	}
	T = J(max((S.on, 1)), 1, "")
	rc = J(max((S.on, 1)), 1, 0)
	nr = 0
	for (k = 1; k <= S.on; k++) {
		if (nr > 0) {
			if (rc[nr] == S.os[k]) {
				T[nr] = T[nr] + S.o[k]
				continue
			}
		}
		nr = nr + 1
		T[nr] = S.o[k]
		rc[nr] = S.os[k]
	}
	if (nr == 0) nr = 1
	T = T[|1 \ nr|]
	F = J(nr, 1, "")
	for (k = 1; k <= nr; k++) F[k] = _docx_smcl_fmt(rc[k])
	return(1)
}

// post runs of s: texts to string scalars <stub>1..<stub>N (exact, no macro
// quoting needed, P18 C4), formats to locals _smcl_f1.._smcl_fN, and the
// locals _smcl_n, _smcl_any, _smcl_warn in the calling program
void _docx_smcl_post(string scalar s, string scalar stub)
{
	string colvector T, F
	string scalar w
	real scalar a, k
	a = _docx_smcl_runs(s, T, F, w)
	for (k = 1; k <= rows(T); k++) {
		st_strscalar(stub + strofreal(k), T[k])
		st_local("_smcl_f" + strofreal(k), F[k])
	}
	st_local("_smcl_n", strofreal(rows(T)))
	st_local("_smcl_any", strofreal(a))
	st_local("_smcl_warn", w)
}

// drop the run scalars <stub>1..<stub>n
void _docx_smcl_drop(string scalar stub, real scalar n)
{
	real scalar k
	for (k = 1; k <= n; k++) (void) _stata("capture scalar drop " + stub + strofreal(k), 1)
}

// show the parser warning as one note line (braces escaped for SMCL)
void _docx_smcl_note(string scalar w)
{
	string scalar t
	if (w == "") return
	t = subinstr(subinstr(w, "{", char(1)), "}", char(2))
	t = subinstr(subinstr(t, char(1), "{c -(}"), char(2), "{c )-}")
	printf("{txt}note: SMCL markup: %s\n", t)
	displayflush()
}

// ---------------------------------------------------------------------------
// Phase 2: docx text / titles (port of smcl_text_ref.py; same test tables).
// Quote characters via char(): 34 double quote, 39 apostrophe, 96 backtick.
// ---------------------------------------------------------------------------

// a and b joined with one blank, empty parts skipped
string scalar _docx_join(string scalar a, string scalar b)
{
	if (a == "") return(b)
	if (b == "") return(a)
	return(a + " " + b)
}

// one outer pair of plain or compound quotes stripped when the trimmed
// string is fully quoted; else s unchanged (decision 5)
string scalar _docx_unquote(string scalar s)
{
	string scalar t
	real scalar L
	t = strtrim(s)
	L = strlen(t)
	if (L >= 4) {
		if (substr(t, 1, 2) == char(96) + char(34) & substr(t, L - 1, 2) == char(34) + char(39)) return(substr(t, 3, L - 4))
	}
	if (L >= 2) {
		if (substr(t, 1, 1) == char(34) & substr(t, L, 1) == char(34)) return(substr(t, 2, L - 2))
	}
	return(s)
}

// font spec "name [, size [, colour]]" -> its parts, split at commas outside
// double quotes; the name without one pair of outer quotes
string rowvector _docx_fontparts(string scalar s)
{
	string rowvector p
	string scalar c, ch
	real scalar i, inq
	p = J(1, 0, "")
	c = ""
	inq = 0
	for (i = 1; i <= strlen(s); i++) {
		ch = substr(s, i, 1)
		if (ch == char(34)) inq = !inq
		if (ch == "," & !inq) {
			p = p, strtrim(c)
			c = ""
		}
		else c = c + ch
	}
	p = p, strtrim(c)
	p[1] = strtrim(_docx_unquote(p[1]))
	return(p)
}

// the font name of a font spec ("" if none given)
string scalar _docx_fontname(string scalar spec)
{
	string rowvector p
	p = _docx_fontparts(spec)
	return(p[1])
}

// document font name (docx open), Arial if docx open was not used
string scalar _docx_docfontname()
{
	string scalar n
	n = st_global("DOCX_FONTNAME")
	return(n == "" ? "Arial" : n)
}

// font() argument for a docx paragraph: "name", size[, colour]; the parts the
// user left out (empty or missing) take the defaults
string scalar _docx_fontopt(string scalar spec, string scalar defname, string scalar defsize)
{
	string rowvector p
	string scalar nm, sz, col
	p = _docx_fontparts(spec)
	if (cols(p) > 3) {
		errprintf("font(): at most a font name, a size and a colour\n")
		exit(198)
	}
	nm = p[1]
	if (nm == "") nm = defname
	sz = ""
	if (cols(p) >= 2) sz = p[2]
	if (sz == "") sz = defsize
	col = ""
	if (cols(p) >= 3) col = p[3]
	if (col != "") col = ", " + col
	return(char(34) + nm + char(34) + ", " + sz + col)
}

// docx starttoc font(): a font name only (sizes: headsize(), rowsize())
string scalar _docx_tocfontname(string scalar spec)
{
	string rowvector p
	p = _docx_fontparts(spec)
	if (cols(p) > 1) {
		errprintf("docx starttoc: font() takes a font name only; use headsize() and rowsize() for the sizes\n")
		exit(198)
	}
	return(p[1] == "" ? _docx_docfontname() : p[1])
}

// split the raw line "text <arg> [, opts]" at the first comma outside quotes
// and parentheses; returns kind 0 no text, 1 string (unquoted), 2 expression
real scalar _docx_argsplit(string scalar s, string scalar arg, string scalar opts)
{
	real scalar i, j, L, cq, inq, par, cut
	string scalar c, nx, Q, A, B
	Q = char(34)
	A = char(39)
	B = char(96)
	L = strlen(s)
	i = 1
	while (i <= L) {
		if (substr(s, i, 1) != " ") break
		i++
	}
	while (i <= L) {
		c = substr(s, i, 1)
		if (c == " " | c == ",") break
		i++
	}
	cq = 0
	inq = 0
	par = 0
	cut = 0
	for (j = i; j <= L; j++) {
		c = substr(s, j, 1)
		nx = substr(s, j + 1, 1)
		if (inq) {
			if (c == Q) inq = 0
		}
		else if (cq > 0) {
			if (c == Q & nx == A) {
				cq--
				j++
			}
			else if (c == B & nx == Q) {
				cq++
				j++
			}
		}
		else {
			if (c == B & nx == Q) {
				cq++
				j++
			}
			else if (c == Q) inq = 1
			else if (c == "(") par++
			else if (c == ")") par--
			else if (c == "," & par <= 0) {
				cut = j
				break
			}
		}
	}
	if (cut == 0) {
		arg = substr(s, i, .)
		opts = ""
	}
	else {
		arg = substr(s, i, cut - i)
		opts = substr(s, cut + 1, .)
	}
	arg = strtrim(arg)
	opts = strtrim(opts)
	if (arg == "") return(0)
	if (substr(arg, 1, 1) == "(") return(2)
	arg = _docx_unquote(arg)
	return(1)
}

// top-level blank-separated option tokens (parentheses and quotes kept)
string colvector _docx_opttok(string scalar opts)
{
	string colvector toks
	string scalar cur, c, nx, Q, A, B
	real scalar j, L, cq, inq, par
	Q = char(34)
	A = char(39)
	B = char(96)
	toks = J(0, 1, "")
	cur = ""
	cq = 0
	inq = 0
	par = 0
	L = strlen(opts)
	for (j = 1; j <= L; j++) {
		c = substr(opts, j, 1)
		nx = substr(opts, j + 1, 1)
		if (inq) {
			if (c == Q) inq = 0
			cur = cur + c
		}
		else if (cq > 0) {
			if (c == Q & nx == A) {
				cq--
				cur = cur + c + nx
				j++
			}
			else if (c == B & nx == Q) {
				cq++
				cur = cur + c + nx
				j++
			}
			else cur = cur + c
		}
		else {
			if (c == B & nx == Q) {
				cq++
				cur = cur + c + nx
				j++
			}
			else if (c == " " & par <= 0) {
				if (cur != "") toks = toks \ cur
				cur = ""
			}
			else {
				if (c == Q) inq = 1
				else if (c == "(") par++
				else if (c == ")") par--
				cur = cur + c
			}
		}
	}
	if (cur != "") toks = toks \ cur
	return(toks)
}

real scalar _docx_isabbrev(string scalar n, string scalar full, real scalar m)
{
	if (strlen(n) < m) return(0)
	return(substr(full, 1, strlen(n)) == n)
}

// sort putdocx text options: bookmark() -> first run, linebreak[()] -> last
// run, trim -> flag only, everything else -> every run; flags " b i u s
// trim nformat " mark user options that replace markup formats
void _docx_optplan(string scalar opts, string scalar every, string scalar first,
	string scalar last, string scalar flags)
{
	string colvector tk
	string scalar t, n
	real scalar k
	every = ""
	first = ""
	last = ""
	flags = " "
	tk = _docx_opttok(opts)
	for (k = 1; k <= rows(tk); k++) {
		t = tk[k]
		n = strlower(substr(t, 1, _docx_smcl_nalpha(t)))
		if (n == "bookmark") first = _docx_join(first, t)
		else if (n == "linebreak") last = _docx_join(last, t)
		else if (n == "trim") flags = flags + "trim "
		else {
			if (n == "bold") flags = flags + "b "
			else if (n == "italic") flags = flags + "i "
			else if (_docx_isabbrev(n, "underline", 5)) flags = flags + "u "
			else if (n == "script") flags = flags + "s "
			else if (_docx_isabbrev(n, "nformat", 4)) flags = flags + "nformat "
			every = _docx_join(every, t)
		}
	}
}

// markup format of a run without bold/italic the user gives for all runs
string scalar _docx_runfmt(string scalar f, string scalar flags)
{
	string rowvector w
	string scalar o
	real scalar k
	w = tokens(f)
	o = ""
	for (k = 1; k <= cols(w); k++) {
		if (w[k] == "bold" & strpos(flags, " b ")) continue
		if (w[k] == "italic" & strpos(flags, " i ")) continue
		o = _docx_join(o, w[k])
	}
	return(o)
}

// the user options for a run with markup format f: user underline[()] and
// script() act as if they enclosed the whole text, so the run's own {ul:},
// {sup:} or {sub:} wins over them
string scalar _docx_runevery(string scalar f, string scalar every)
{
	string colvector tk
	string scalar o, n
	real scalar k, hasu, hass
	if (every == "") return("")
	hasu = (strpos(" " + f + " ", " underline ") > 0)
	hass = (strpos(f, "script(") > 0)
	if (hasu == 0 & hass == 0) return(every)
	tk = _docx_opttok(every)
	o = ""
	for (k = 1; k <= rows(tk); k++) {
		n = strlower(substr(tk[k], 1, _docx_smcl_nalpha(tk[k])))
		if (hasu & _docx_isabbrev(n, "underline", 5)) continue
		if (hass & n == "script") continue
		o = _docx_join(o, tk[k])
	}
	return(o)
}

// plan the putdocx text calls for s with user options opts: run texts to
// string scalars <stub>1..N, option strings (no comma) to locals
// _smcl_o1.._smcl_oN, plus _smcl_n, _smcl_any, _smcl_warn
void _docx_smcl_plan(string scalar s, string scalar opts, string scalar stub)
{
	string colvector T, F
	string scalar w, every, first, last, flags, o, t
	real scalar a, k, n
	w = ""
	every = ""
	first = ""
	last = ""
	flags = ""
	a = _docx_smcl_runs(s, T, F, w)
	_docx_optplan(opts, every, first, last, flags)
	n = rows(T)
	for (k = 1; k <= n; k++) {
		t = T[k]
		if (strpos(flags, " trim ")) {
			if (k == 1) t = strltrim(t)
			if (k == n) t = strrtrim(t)
		}
		o = _docx_join(_docx_runfmt(F[k], flags), _docx_runevery(F[k], every))
		if (k == 1) o = _docx_join(o, first)
		if (k == n) o = _docx_join(o, last)
		st_strscalar(stub + strofreal(k), t)
		st_local("_smcl_o" + strofreal(k), o)
	}
	st_local("_smcl_n", strofreal(n))
	st_local("_smcl_any", strofreal(a))
	st_local("_smcl_warn", w)
}

// docx text: split the raw line; kind 1 text -> string scalar sc; posts
// locals _a_expr (kind 2), _a_opts, _a_nformat; returns the kind
real scalar _docx_text_args(string scalar line, string scalar sc)
{
	string scalar arg, opts, e, f, l, fl
	real scalar kind
	arg = ""
	opts = ""
	e = ""
	f = ""
	l = ""
	fl = ""
	kind = _docx_argsplit(line, arg, opts)
	if (kind == 1) st_strscalar(sc, arg)
	st_local("_a_expr", (kind == 2 ? arg : ""))
	st_local("_a_opts", opts)
	_docx_optplan(opts, e, f, l, fl)
	st_local("_a_nformat", strofreal(strpos(fl, " nformat ") > 0))
	return(kind)
}

// 1 if the scalar named sc is numeric (same test as putdocx)
real scalar _docx_isnumsc(string scalar sc)
{
	return(st_numscalar(sc) != J(0, 0, .))
}

// test hook: docx _smclargs; scalars <stub>a (arg), <stub>o (opts)
real scalar _docx_hook_args(string scalar sc, string scalar stub)
{
	string scalar arg, opts
	real scalar kind
	arg = ""
	opts = ""
	kind = _docx_argsplit(st_strscalar(sc), arg, opts)
	st_strscalar(stub + "a", arg)
	st_strscalar(stub + "o", opts)
	return(kind)
}

// ---------------------------------------------------------------------------
// Phase 3: docx table cells / TOC cells (port of smcl_cell_ref.py; same test tables).
// ---------------------------------------------------------------------------

// 1 if the (lower-case) option name belongs on the first cell call only
real scalar _docx_iscellopt(string scalar n)
{
	if (n == "halign" | n == "valign" | n == "rowspan" | n == "colspan") return(1)
	if (n == "span" | n == "width" | n == "height" | n == "append") return(1)
	if (n == "stocell") return(1)
	return(_docx_isabbrev(n, "border", 4))
}

// split the raw line "cell <target> = <rhs> [, opts]": target before the first
// = outside parentheses (none before a top-level comma -> -1); rhs split like
// docx text; image(...) / table(...) -> 3; rest = everything after the word
real scalar _docx_cellsplit(string scalar s, string scalar target,
	string scalar arg, string scalar opts, string scalar rest)
{
	real scalar i, j, L, par, eq
	string scalar c, rhs, t
	target = ""
	arg = ""
	opts = ""
	L = strlen(s)
	i = 1
	while (i <= L) {
		if (substr(s, i, 1) != " ") break
		i++
	}
	while (i <= L) {
		c = substr(s, i, 1)
		if (c == " " | c == ",") break
		i++
	}
	rest = substr(s, i, .)
	par = 0
	eq = 0
	for (j = i; j <= L; j++) {
		c = substr(s, j, 1)
		if (c == "(") par++
		else if (c == ")") par--
		else if (c == "," & par <= 0) break
		else if (c == "=" & par <= 0) {
			eq = j
			break
		}
	}
	if (eq == 0) return(-1)
	target = strtrim(substr(s, i, eq - i))
	if (target == "") return(-1)
	rhs = substr(s, eq + 1, .)
	t = strtrim(rhs)
	if (substr(t, 1, 6) == "image(" | substr(t, 1, 6) == "table(") return(3)
	return(_docx_argsplit("x " + rhs, arg, opts))
}

// plan the putdocx table calls of one cell: run plan as docx text with the
// run-level options; cell-level options on the first call, append on the rest
void _docx_cell_plan(string scalar s, string scalar opts, string scalar stub)
{
	string colvector tk
	string scalar run, cell, n, o
	real scalar k, m
	tk = _docx_opttok(opts)
	run = ""
	cell = ""
	for (k = 1; k <= rows(tk); k++) {
		n = strlower(substr(tk[k], 1, _docx_smcl_nalpha(tk[k])))
		if (_docx_iscellopt(n)) cell = _docx_join(cell, tk[k])
		else run = _docx_join(run, tk[k])
	}
	_docx_smcl_plan(s, run, stub)
	m = strtoreal(st_local("_smcl_n"))
	st_local("_smcl_o1", _docx_join(st_local("_smcl_o1"), cell))
	for (k = 2; k <= m; k++) {
		o = "_smcl_o" + strofreal(k)
		st_local(o, _docx_join(st_local(o), "append"))
	}
}

// docx table cell: split the raw line; kind 1 text -> string scalar sc; posts
// locals _c_target, _c_rest, _a_expr (kind 2), _a_opts, _a_nformat
real scalar _docx_cell_args(string scalar line, string scalar sc)
{
	string scalar target, arg, opts, rest, e, f, l, fl
	real scalar kind
	target = ""
	arg = ""
	opts = ""
	rest = ""
	e = ""
	f = ""
	l = ""
	fl = ""
	kind = _docx_cellsplit(line, target, arg, opts, rest)
	if (kind == 1) st_strscalar(sc, arg)
	st_local("_c_target", target)
	st_local("_c_rest", rest)
	st_local("_a_expr", (kind == 2 ? arg : ""))
	st_local("_a_opts", opts)
	_docx_optplan(opts, e, f, l, fl)
	st_local("_a_nformat", strofreal(strpos(fl, " nformat ") > 0))
	return(kind)
}

// test hook: docx _smclcargs; scalars <stub>t (target), <stub>a, <stub>o
real scalar _docx_hook_cargs(string scalar sc, string scalar stub)
{
	string scalar target, arg, opts, rest
	real scalar kind
	target = ""
	arg = ""
	opts = ""
	rest = ""
	kind = _docx_cellsplit(st_strscalar(sc), target, arg, opts, rest)
	st_strscalar(stub + "t", target)
	st_strscalar(stub + "a", arg)
	st_strscalar(stub + "o", opts)
	return(kind)
}

// ---------------------------------------------------------------------------
// Phase 4: docx collect options
// ---------------------------------------------------------------------------

// docx collect line: posts _t_line (the line with option extra added) and
// _t_tn (tablename(), unquoted)
void _docx_collect_opt(string scalar s, string scalar extra)
{
	real scalar i, j, L, cq, inq, par, cut, k, m
	string scalar c, nx, Q, A, B, head, opts, o, n, tn
	string colvector tk
	Q = char(34)
	A = char(39)
	B = char(96)
	L = strlen(s)
	i = 1
	while (i <= L) {
		if (substr(s, i, 1) != " ") break
		i++
	}
	while (i <= L) {
		c = substr(s, i, 1)
		if (c == " " | c == ",") break
		i++
	}
	cq = 0
	inq = 0
	par = 0
	cut = 0
	for (j = i; j <= L; j++) {
		c = substr(s, j, 1)
		nx = substr(s, j + 1, 1)
		if (inq) {
			if (c == Q) inq = 0
		}
		else if (cq > 0) {
			if (c == Q & nx == A) {
				cq--
				j++
			}
			else if (c == B & nx == Q) {
				cq++
				j++
			}
		}
		else {
			if (c == B & nx == Q) {
				cq++
				j++
			}
			else if (c == Q) inq = 1
			else if (c == "(") par++
			else if (c == ")") par--
			else if (c == "," & par <= 0) {
				cut = j
				break
			}
		}
	}
	if (cut == 0) {
		head = s
		opts = ""
	}
	else {
		head = substr(s, 1, cut - 1)
		opts = substr(s, cut + 1, .)
	}
	tk = _docx_opttok(opts)
	o = ""
	tn = ""
	for (k = 1; k <= rows(tk); k++) {
		n = strlower(substr(tk[k], 1, _docx_smcl_nalpha(tk[k])))
		m = strlen(n)
		if (_docx_isabbrev(n, "tablename", 5)) {
			if (substr(tk[k], m + 1, 1) == "(") {
				tn = strtrim(_docx_unquote(strtrim(substr(tk[k], m + 2, strlen(tk[k]) - m - 2))))
			}
		}
		o = _docx_join(o, tk[k])
	}
	o = _docx_join(o, extra)
	st_local("_t_line", strtrim(head) + (o != "" ? ", " + o : ""))
	st_local("_t_tn", tn)
}

// ---------------------------------------------------------------------------
// word/document.xml as a list of XML elements (phase 4; used by _docx_tscan)
// ---------------------------------------------------------------------------

struct _docx_b2doc {
	real colvector K, P, drop
	string colvector N, R
	real scalar n
	string scalar warn
}

// element list: K 1 open, 2 close, 3 empty, 4 text, 5 other; N name; R raw
real scalar _docx_b2_elems(string scalar doc, struct _docx_b2doc scalar D)
{
	transmorphic scalar t
	real scalar nT, i, ne, j, L
	string rowvector T
	string scalar body, nm, c, f
	t = tokeninit(char(1), ("<", ">"), (char(2) + char(3)), 0, 0)
	tokenset(t, doc)
	T = tokengetall(t)
	nT = cols(T)
	D.K = J(nT, 1, 0)
	D.N = J(nT, 1, "")
	D.R = J(nT, 1, "")
	ne = 0
	i = 1
	while (i <= nT) {
		if (T[i] == "<" & i + 2 <= nT) {
			if (T[i + 2] == ">" & T[i + 1] != "<" & T[i + 1] != ">") {
				body = T[i + 1]
				ne++
				D.R[ne] = "<" + body + ">"
				f = substr(body, 1, 1)
				L = strlen(body)
				if (f == "?" | f == "!") D.K[ne] = 5
				else if (f == "/") D.K[ne] = 2
				else if (substr(body, L, 1) == "/") D.K[ne] = 3
				else D.K[ne] = 1
				nm = (f == "/" ? substr(body, 2, .) : body)
				for (j = 1; j <= strlen(nm); j++) {
					c = substr(nm, j, 1)
					if (c == " " | c == "/" | c == char(9) | c == char(10) | c == char(13)) break
				}
				D.N[ne] = substr(nm, 1, j - 1)
				i = i + 3
				continue
			}
		}
		if (ne > 0) {
			if (D.K[ne] == 4) {
				D.R[ne] = D.R[ne] + T[i]
				i++
				continue
			}
		}
		ne++
		D.K[ne] = 4
		D.R[ne] = T[i]
		i++
	}
	D.n = ne
	if (ne == 0) return(doc == "")
	D.K = D.K[|1 \ ne|]
	D.N = D.N[|1 \ ne|]
	D.R = D.R[|1 \ ne|]
	D.drop = J(ne, 1, 0)
	return(invtokens(D.R', "") == doc)
}

// partner of every open/close element (0 if unmatched)
void _docx_b2_partners(struct _docx_b2doc scalar D)
{
	real colvector st
	real scalar j, sp, q, o
	D.P = J(D.n, 1, 0)
	st = J(D.n, 1, 0)
	sp = 0
	for (j = 1; j <= D.n; j++) {
		if (D.K[j] == 1) {
			sp++
			st[sp] = j
		}
		else if (D.K[j] == 2) {
			for (q = sp; q >= 1; q--) {
				if (D.N[st[q]] == D.N[j]) {
					o = st[q]
					sp = q - 1
					D.P[o] = j
					D.P[j] = o
					break
				}
			}
		}
	}
}

// value of attribute a in a raw tag, "" if absent
string scalar _docx_b2_attr(string scalar raw, string scalar a)
{
	real scalar k, e
	string scalar t
	k = strpos(raw, " " + a + "=" + char(34))
	if (k == 0) return("")
	t = substr(raw, k + strlen(a) + 3, .)
	e = strpos(t, char(34))
	if (e == 0) return("")
	return(substr(t, 1, e - 1))
}

real scalar _docx_b2_hex(string scalar h)
{
	real scalar v, j, d
	string scalar dg
	dg = "0123456789abcdef"
	v = 0
	h = strlower(h)
	for (j = 1; j <= strlen(h); j++) {
		d = strpos(dg, substr(h, j, 1))
		if (d == 0) return(.)
		v = 16 * v + d - 1
	}
	return(v)
}

// XML text -> bytes (the five entities and numeric references)
string scalar _docx_b2_dec(string scalar t)
{
	string scalar o, ent, rep, c
	real scalar i, e, L, v
	if (strpos(t, "&") == 0) return(t)
	o = ""
	L = strlen(t)
	i = 1
	while (i <= L) {
		c = substr(t, i, 1)
		if (c == "&") {
			e = strpos(substr(t, i, 12), ";")
			if (e > 0) {
				ent = substr(t, i + 1, e - 2)
				rep = char(1)
				if (ent == "amp") rep = "&"
				else if (ent == "lt") rep = "<"
				else if (ent == "gt") rep = ">"
				else if (ent == "quot") rep = char(34)
				else if (ent == "apos") rep = char(39)
				else if (substr(ent, 1, 2) == "#x" | substr(ent, 1, 2) == "#X") {
					v = _docx_b2_hex(substr(ent, 3, .))
					if (v < .) rep = uchar(v)
				}
				else if (substr(ent, 1, 1) == "#") {
					v = strtoreal(substr(ent, 2, .))
					if (v < . & v == floor(v) & v >= 0) rep = uchar(v)
				}
				if (rep != char(1)) {
					o = o + rep
					i = i + e
					continue
				}
			}
		}
		o = o + c
		i++
	}
	return(o)
}

real scalar _docx_b2_isanchor(string scalar n)
{
	return(n == "w:bookmarkStart" | n == "w:bookmarkEnd" | n == "w:proofErr" | n == "w:permStart" | n == "w:permEnd")
}

real scalar _docx_b2_isspecial(string scalar n)
{
	if (n == "w:br" | n == "w:tab" | n == "w:cr" | n == "w:noBreakHyphen") return(1)
	return(n == "w:softHyphen" | n == "w:sym" | n == "w:lastRenderedPageBreak")
}

// top-level children of element a (open) .. b (close): rows (first, last)
real matrix _docx_b2_children(struct _docx_b2doc scalar D, real scalar a, real scalar b)
{
	real matrix C
	real scalar j, m
	C = J(max((b - a, 1)), 2, 0)
	m = 0
	j = a + 1
	while (j < b) {
		m++
		if (D.K[j] == 1 & D.P[j] > j) {
			C[m, 1] = j
			C[m, 2] = D.P[j]
			j = D.P[j] + 1
		}
		else {
			C[m, 1] = j
			C[m, 2] = j
			j++
		}
	}
	if (m == 0) return(J(0, 2, 0))
	return(C[|1, 1 \ m, 2|])
}

// simple run a..b: 1 (rPr range ra..rb, 0 if none; items IT 1 text 2 special,
// IV decoded text or raw special), 0 if complex (field, drawing, ...)
real scalar _docx_b2_run(struct _docx_b2doc scalar D, real scalar a, real scalar b,
	real scalar ra, real scalar rb, real colvector IT, string colvector IV)
{
	real matrix C
	real scalar k, c1, c2, j
	string scalar n, t
	ra = 0
	rb = 0
	IT = J(0, 1, 0)
	IV = J(0, 1, "")
	C = _docx_b2_children(D, a, b)
	for (k = 1; k <= rows(C); k++) {
		c1 = C[k, 1]
		c2 = C[k, 2]
		n = D.N[c1]
		if (D.K[c1] == 4) {
			if (strtrim(subinstr(subinstr(subinstr(D.R[c1], char(9), " "), char(10), " "), char(13), " ")) != "") return(0)
			continue
		}
		if (n == "w:rPr") {
			ra = c1
			rb = c2
		}
		else if (n == "w:t") {
			t = ""
			for (j = c1 + 1; j < c2; j++) {
				if (D.K[j] != 4) return(0)
				t = t + D.R[j]
			}
			IT = IT \ 1
			IV = IV \ _docx_b2_dec(t)
		}
		else if (D.K[c1] == 3 & _docx_b2_isspecial(n)) {
			IT = IT \ 2
			IV = IV \ D.R[c1]
		}
		else return(0)
	}
	return(1)
}

// read a whole file as bytes
string scalar _docx_b2_read(string scalar fn)
{
	real scalar fh
	string scalar s
	string matrix c
	fh = fopen(fn, "r")
	s = ""
	while ((c = fread(fh, 1048576)) != J(0, 0, "")) s = s + c
	fclose(fh)
	return(s)
}

// ---------------------------------------------------------------------------
// Tables putdocx fills itself (docx table tbl = ..., docx collect): find the
// cells with recognised markup in word/document.xml of a checkpoint; docx
// then rewrites them at once with putdocx (so putdocx save gives the final
// document). The rewrite with = keeps tcPr but resets pPr and the runs (P5),
// so halign() and the first run's bold/italic/underline/font (name, size,
// colour) and run shading are re-applied (P19).
// ---------------------------------------------------------------------------

// first child element of a..b named nm (open or empty), 0 if none
real scalar _docx_ts_child(struct _docx_b2doc scalar D, real scalar a, real scalar b, string scalar nm)
{
	real matrix C
	real scalar k
	if (a == 0) return(0)
	if (D.K[a] != 1) return(0)
	C = _docx_b2_children(D, a, b)
	for (k = 1; k <= rows(C); k++) {
		if (D.N[C[k, 1]] == nm & (D.K[C[k, 1]] == 1 | D.K[C[k, 1]] == 3)) return(C[k, 1])
	}
	return(0)
}

// 1 if on/off element e (w:b, w:i) is on
real scalar _docx_ts_on(struct _docx_b2doc scalar D, real scalar e)
{
	string scalar v
	if (e == 0) return(0)
	v = strlower(_docx_b2_attr(D.R[e], "w:val"))
	return(v == "" | v == "true" | v == "1" | v == "on")
}

// 6-digit hex colour in upper case, "" for anything else (auto, names)
string scalar _docx_ts_hex(string scalar v)
{
	if (!ustrregexm(v, "^[0-9A-Fa-f]{6}$")) return("")
	return(strupper(v))
}

// putdocx options that restore paragraph pa..pb and run properties ra..rb
string scalar _docx_ts_fmt(struct _docx_b2doc scalar D, real scalar pa, real scalar pb,
	real scalar ra, real scalar rb)
{
	string scalar o, v, f, z, cl, sf, sc, sv
	real scalar e
	o = ""
	e = _docx_ts_child(D, pa, pb, "w:jc")
	if (e > 0) {
		v = _docx_b2_attr(D.R[e], "w:val")
		if (v == "center") o = "halign(center)"
		else if (v == "right" | v == "end") o = "halign(right)"
		else if (v == "left" | v == "start") o = "halign(left)"
	}
	if (_docx_ts_on(D, _docx_ts_child(D, ra, rb, "w:b"))) o = _docx_join(o, "bold")
	if (_docx_ts_on(D, _docx_ts_child(D, ra, rb, "w:i"))) o = _docx_join(o, "italic")
	e = _docx_ts_child(D, ra, rb, "w:u")
	if (e > 0) {
		v = _docx_b2_attr(D.R[e], "w:val")
		if (v == "double") o = _docx_join(o, "underline(double)")
		else if (v != "none") o = _docx_join(o, "underline")
	}
	// font(name, size, colour): each part optional (P19: font(, , FF0000),
	// font("Arial", , FF0000) and font(, 9) work; colour as 6-digit hex)
	e = _docx_ts_child(D, ra, rb, "w:rFonts")
	f = (e > 0 ? _docx_b2_attr(D.R[e], "w:ascii") : "")
	if (strpos(f, char(34)) > 0) f = ""
	e = _docx_ts_child(D, ra, rb, "w:sz")
	z = (e > 0 ? _docx_b2_attr(D.R[e], "w:val") : "")
	if (!(strtoreal(z) < . & strtoreal(z) > 0)) z = ""
	else z = strofreal(strtoreal(z) / 2)
	e = _docx_ts_child(D, ra, rb, "w:color")
	cl = (e > 0 ? _docx_ts_hex(_docx_b2_attr(D.R[e], "w:val")) : "")
	if (f != "" | z != "" | cl != "") {
		v = (f != "" ? char(34) + f + char(34) : "")
		if (z != "" | cl != "") v = v + ", " + z
		if (cl != "") v = v + ", " + cl
		o = _docx_join(o, "font(" + v + ")")
	}
	// run shading (w:shd in rPr; cell shading is in tcPr, which the rewrite keeps)
	e = _docx_ts_child(D, ra, rb, "w:shd")
	if (e > 0) {
		sf = _docx_ts_hex(_docx_b2_attr(D.R[e], "w:fill"))
		sc = _docx_ts_hex(_docx_b2_attr(D.R[e], "w:color"))
		sv = _docx_b2_attr(D.R[e], "w:val")
		if (sf != "") {
			if ((sv == "clear" | sv == "") & (sc == "" | sc == "000000")) o = _docx_join(o, "shading(" + sf + ")")
			else if (sc != "" & ustrregexm(sv, "^[A-Za-z0-9]+$")) o = _docx_join(o, "shading(" + sf + ", " + sc + ", " + sv + ")")
			else o = _docx_join(o, "shading(" + sf + ")")
		}
	}
	return(o)
}


// cells of the table with 0-based index idx (putdocx _docx_table_get_info)
// in document.xml file fn whose text has recognised markup: text in string
// scalars <stub>1..N, locals _ts_c# ("i,j"), _ts_o# (options), _ts_n,
// _ts_warn (cells left as is)
void _docx_tscan(string scalar fn, real scalar idx, string scalar stub)
{
	struct _docx_b2doc scalar D
	real matrix R, C, Q, X
	real colvector IT
	string colvector IV, T, F
	string scalar doc, txt, w, warn, fmt, addr
	real scalar j, t, nt, k, q, m, x, i, c, n, np, pa, pb, ra, rb, xa, xb, cplx, pp
	n = 0
	warn = ""
	st_local("_ts_n", "0")
	st_local("_ts_warn", "")
	doc = _docx_b2_read(fn)
	if (_docx_b2_elems(doc, D) == 0) {
		st_local("_ts_warn", "document.xml could not be split into XML elements, table left as is")
		return
	}
	_docx_b2_partners(D)
	t = 0
	nt = 0
	for (j = 1; j <= D.n; j++) {
		if (D.K[j] == 1 & D.N[j] == "w:tbl" & D.P[j] > j) {
			if (nt == idx) {
				t = j
				break
			}
			nt++
		}
	}
	if (t == 0) {
		st_local("_ts_warn", "table not found in the document, left as is")
		return
	}
	R = _docx_b2_children(D, t, D.P[t])
	i = 0
	for (k = 1; k <= rows(R); k++) {
		if (D.N[R[k, 1]] != "w:tr" | D.K[R[k, 1]] != 1) continue
		i++
		C = _docx_b2_children(D, R[k, 1], R[k, 2])
		c = 0
		for (q = 1; q <= rows(C); q++) {
			if (D.N[C[q, 1]] != "w:tc" | D.K[C[q, 1]] != 1) continue
			c++
			addr = strofreal(i) + "," + strofreal(c)
			Q = _docx_b2_children(D, C[q, 1], C[q, 2])
			np = 0
			pp = 0
			for (m = 1; m <= rows(Q); m++) {
				if (D.N[Q[m, 1]] == "w:p") {
					np++
					if (D.K[Q[m, 1]] == 1) pp = m
				}
			}
			if (pp == 0) continue
			// text of the cell, simple runs only
			txt = ""
			cplx = (np > 1)
			pa = 0
			pb = 0
			ra = 0
			rb = 0
			for (m = 1; m <= rows(Q); m++) {
				if (D.N[Q[m, 1]] != "w:p" | D.K[Q[m, 1]] != 1) continue
				X = _docx_b2_children(D, Q[m, 1], Q[m, 2])
				for (x = 1; x <= rows(X); x++) {
					if (D.N[X[x, 1]] == "w:pPr") {
						pa = X[x, 1]
						pb = X[x, 2]
					}
					else if (D.K[X[x, 1]] == 4) continue
					else if (D.K[X[x, 1]] == 3 & (_docx_b2_isanchor(D.N[X[x, 1]]) | D.N[X[x, 1]] == "w:r")) continue
					else if (D.N[X[x, 1]] == "w:r" & D.K[X[x, 1]] == 1) {
						if (_docx_b2_run(D, X[x, 1], X[x, 2], xa, xb, IT, IV) == 0) {
							cplx = 1
							continue
						}
						if (rows(IT) > 0) {
							if (sum(IT :== 2) > 0) cplx = 1
							txt = txt + invtokens(select(IV, IT :== 1)', "")
							if (ra == 0 & xa > 0) {
								ra = xa
								rb = xb
							}
						}
					}
					else cplx = 1
				}
			}
			w = ""
			if (_docx_smcl_runs(txt, T, F, w) == 0) continue
			if (cplx) {
				warn = _docx_join(warn, "cell (" + addr + ")") 
				continue
			}
			fmt = _docx_ts_fmt(D, pa, pb, ra, rb)
			n++
			st_strscalar(stub + strofreal(n), txt)
			st_local("_ts_c" + strofreal(n), addr)
			st_local("_ts_o" + strofreal(n), fmt)
		}
	}
	st_local("_ts_n", strofreal(n))
	if (warn != "") st_local("_ts_warn", "markup not applied in " + warn + " (several paragraphs, line breaks, tabs, fields or other content)")
}

// links in cells: putdocx drops the run format of linked runs (T28), so
// with markup, bookmarklink() and hyperlink() stay only on the runs without
// markup format; if every run has one, all runs keep the link (format lost)
void _docx_cell_linkfix(string scalar s, real scalar n)
{
	string colvector T, F, tk
	string scalar w, o, nm
	real scalar k, j, nplain
	w = ""
	(void) _docx_smcl_runs(s, T, F, w)
	if (rows(T) != n) return
	nplain = sum(F :== "")
	if (nplain == 0 | nplain == n) return
	for (k = 1; k <= n; k++) {
		if (F[k] == "") continue
		tk = _docx_opttok(st_local("_smcl_o" + strofreal(k)))
		o = ""
		for (j = 1; j <= rows(tk); j++) {
			nm = strlower(substr(tk[j], 1, _docx_smcl_nalpha(tk[j])))
			if (nm == "bookmarklink" | nm == "hyperlink") continue
			o = _docx_join(o, tk[j])
		}
		st_local("_smcl_o" + strofreal(k), o)
	}
}

// {&name} symbol, "" if unknown (148 names of help graph_text, Stata 19)
string scalar _docx_smcl_sym(string scalar name)
{
	string rowvector nm
	real rowvector cp
	real scalar k
	// >>> SYMBOLS (generated by smcl_gen_cases.py from smcl_parse_ref.py, do not edit)
	nm = tokens(
		"Alpha Beta Gamma Delta Epsilon Zeta Eta Theta Iota Kappa Lambda Mu" +
		" Nu Xi Omicron Pi Rho Sigma Tau Upsilon Phi Chi Psi Omega" +
		" alpha beta gamma delta epsilon zeta eta theta thetasym iota kappa lambda" +
		" mu nu xi omicron pi piv rho sigma sigmaf tau upsilon upsih" +
		" phi chi psi omega weierp image imaginary real alefsym amp lt gt" +
		" le ge ne fnof function forall part exist empty nabla isin element" +
		" notin prod sum minus plusmn plusminus lowast radic sqrt prop infin infinity" +
		" ang angle and or cap intersect cup union int integral there4 therefore" +
		" sim cong asymp equiv sub subset sup superset nsub nsubset sube subsete" +
		" supe supersete oplus otimes perp orthog sdot dot prime Prime frasl larr" +
		" uarr rarr darr harr crarr lArr uArr rArr dArr hArr trade trademark" +
		" reg copy copyright bull bullet hellip ellipsis loz lozenge diamond spades clubs" +
		" hearts diams diamonds degree")
	cp = (
		913, 914, 915, 916, 917, 918, 919, 920, 921, 922, 923, 924, 925, 926, 927, 928,
		929, 931, 932, 933, 934, 935, 936, 937, 945, 946, 947, 948, 949, 950, 951, 952,
		977, 953, 954, 955, 956, 957, 958, 959, 960, 982, 961, 963, 962, 964, 965, 978,
		966, 967, 968, 969, 8472, 8465, 8465, 8476, 8501, 38, 60, 62, 8804, 8805, 8800, 402,
		402, 8704, 8706, 8707, 8709, 8711, 8712, 8712, 8713, 8719, 8721, 8722, 177, 177, 8727, 8730,
		8730, 8733, 8734, 8734, 8736, 8736, 8743, 8744, 8745, 8745, 8746, 8746, 8747, 8747, 8756, 8756,
		8764, 8773, 8776, 8801, 8834, 8834, 8835, 8835, 8836, 8836, 8838, 8838, 8839, 8839, 8853, 8855,
		8869, 8869, 8901, 8901, 8242, 8243, 8260, 8592, 8593, 8594, 8595, 8596, 8629, 8656, 8657, 8658,
		8659, 8660, 8482, 8482, 174, 169, 169, 8226, 8226, 8230, 8230, 9674, 9674, 9674, 9824, 9827,
		9829, 9830, 9830, 176)
	// <<< SYMBOLS
	for (k = 1; k <= cols(nm); k++) {
		if (nm[k] == name) return(uchar(cp[k]))
	}
	return("")
}


// ---------------------------------------------------------------------------
// forcelink (docx save ..., forcelink): placemarker runs -> bookmarks / links
// ---------------------------------------------------------------------------
// read document.xml, rewrite, write it (only if something changed);
// locals _fl_bm _fl_lk _fl_bad _fl_changed
void _docx_fl_file(string scalar fin, string scalar fout)
{
	string scalar s, t
	real scalar fh, nbm, nlk, nbad
	s = _docx_b2_read(fin)
	nbm = 0
	nlk = 0
	nbad = 0
	t = _docx_fl_rewrite(s, nbm, nlk, nbad)
	st_local("_fl_bm", strofreal(nbm))
	st_local("_fl_lk", strofreal(nlk))
	st_local("_fl_bad", strofreal(nbad))
	st_local("_fl_changed", "0")
	if (t != s) {
		if (fileexists(fout)) unlink(fout)
		fh = fopen(fout, "w")
		fwrite(fh, t)
		fclose(fh)
		st_local("_fl_changed", "1")
	}
}

// last start of pat that begins before position upto (searched in a window
// of 100000 bytes before upto; 0 if none)
real scalar _docx_fl_lastpos(string scalar s, string scalar pat, real scalar upto)
{
	real scalar a, k, last
	string scalar w
	a = upto - 100000
	if (a < 1) a = 1
	w = substr(s, a, upto - a)
	last = 0
	k = strpos(w, pat)
	while (k > 0) {
		last = k
		k = strpos(substr(w, last + 1, .), pat)
		if (k > 0) k = k + last
	}
	if (last == 0) return(0)
	return(a + last - 1)
}

// first start of pat at or after position from (0 if none)
real scalar _docx_fl_nextpos(string scalar s, string scalar pat, real scalar from)
{
	real scalar k
	k = strpos(substr(s, from, .), pat)
	if (k == 0) return(0)
	return(from + k - 1)
}

// largest w:id="#" in the document (-1 if none)
real scalar _docx_fl_maxid(string scalar s)
{
	real scalar k, j, v, m
	string scalar r, pat
	pat = "w:id=" + char(34)
	m = -1
	r = s
	k = strpos(r, pat)
	while (k > 0) {
		r = substr(r, k + 6, .)
		j = strpos(r, char(34))
		if (j > 1) {
			v = strtoreal(substr(r, 1, j - 1))
			if (v < . & v > m) m = v
		}
		k = strpos(r, pat)
	}
	return(m)
}

// add the Hyperlink character style as first rPr child of every <w:r> in b
string scalar _docx_fl_style(string scalar b)
{
	string scalar out, rest, st, rpr
	real scalar k, j, e
	st = "<w:rStyle w:val=" + char(34) + "Hyperlink" + char(34) + "/>"
	out = ""
	rest = b
	k = strpos(rest, "<w:r>")
	while (k > 0) {
		out = out + substr(rest, 1, k + 4)
		rest = substr(rest, k + 5, .)
		j = strpos(rest, "<")
		if (j > 0 & substr(rest, j, 7) == "<w:rPr>") {
			e = strpos(rest, "</w:rPr>")
			rpr = substr(rest, j, e - j)
			if (strpos(rpr, "<w:rStyle") == 0) {
				out = out + substr(rest, 1, j + 6) + st
				rest = substr(rest, j + 7, .)
			}
		}
		else out = out + "<w:rPr>" + st + "</w:rPr>"
		k = strpos(rest, "<w:r>")
	}
	return(out + rest)
}

// the whole TOC line as ONE link: a Word HYPERLINK field (\l = bookmark) whose
// result is the paragraph's runs, each with the Hyperlink style added.
// History: one <w:hyperlink> around several runs -> Word follows a click only on
// the first run (P27); one <w:hyperlink> per run works, but Word marks only the
// clicked part as visited; the field acts as a single link over runs and blanks
// (P28, 2026-12-01, user's Word check; also how Word itself links TOC lines).
string scalar _docx_fl_links(string scalar b, string scalar anchor)
{
	string scalar q, f
	q = char(34)
	f = "<w:r><w:fldChar w:fldCharType=" + q + "begin" + q + "/></w:r>" +
	    "<w:r><w:instrText xml:space=" + q + "preserve" + q + "> HYPERLINK " + char(92) + "l " + q + anchor + q + " </w:instrText></w:r>" +
	    "<w:r><w:fldChar w:fldCharType=" + q + "separate" + q + "/></w:r>"
	return(f + _docx_fl_style(b) + "<w:r><w:fldChar w:fldCharType=" + q + "end" + q + "/></w:r>")
}

// marker number after position k of "@@DOCXBM"/"@@DOCXLK" ("" if malformed)
string scalar _docx_fl_num(string scalar s, real scalar k)
{
	real scalar j
	string scalar num
	j = strpos(substr(s, k + 8, 12), "@@")
	if (j < 2) return("")
	num = substr(s, k + 8, j - 1)
	if (strtoreal(num) >= . | strtoreal(num) != floor(strtoreal(num)) | strtoreal(num) < 1) return("")
	if (strofreal(strtoreal(num)) != num) return("")
	return(num)
}

string scalar _docx_fl_rewrite(string scalar s0, real scalar nbm, real scalar nlk, real scalar nbad)
{
	string scalar s, num, mk, q, body
	real scalar k, rs, re, pe, ps, cs, pp, id, ok
	q = char(34)
	s = s0
	id = _docx_fl_maxid(s) + 1
	// headings: marker run -> bookmarkStart, bookmarkEnd at the paragraph end
	k = strpos(s, "@@DOCXBM")
	while (k > 0) {
		ok = 0
		num = _docx_fl_num(s, k)
		if (num != "") {
			mk = "@@DOCXBM" + num + "@@"
			rs = _docx_fl_lastpos(s, "<w:r>", k)
			re = _docx_fl_nextpos(s, "</w:r>", k)
			pe = _docx_fl_nextpos(s, "</w:p>", k)
			ps = _docx_fl_lastpos(s, "<w:p>", k)
			if (rs > 0 & re > 0 & pe > re & ps > 0 & ps < rs) {
				if (strpos(substr(s, rs, re - rs), ">" + mk + "</w:t>") > 0 &
				    _docx_fl_lastpos(s, "</w:r>", k) < rs) ok = 1
			}
		}
		if (ok) {
			re = re + 6
			s = substr(s, 1, rs - 1) +
			    "<w:bookmarkStart w:name=" + q + "toc_bm" + num + q + " w:id=" + q + strofreal(id) + q + "/>" +
			    substr(s, re, pe - re) +
			    "<w:bookmarkEnd w:id=" + q + strofreal(id) + q + "/>" +
			    substr(s, pe, .)
			id++
			nbm++
		}
		else {
			nbad++
			s = substr(s, 1, k - 1) + substr(s, k + 8, .)
		}
		k = strpos(s, "@@DOCXBM")
	}
	// TOC cells: marker run removed, the paragraph content becomes one HYPERLINK field
	k = strpos(s, "@@DOCXLK")
	while (k > 0) {
		ok = 0
		num = _docx_fl_num(s, k)
		if (num != "") {
			mk = "@@DOCXLK" + num + "@@"
			rs = _docx_fl_lastpos(s, "<w:r>", k)
			re = _docx_fl_nextpos(s, "</w:r>", k)
			pe = _docx_fl_nextpos(s, "</w:p>", k)
			ps = _docx_fl_lastpos(s, "<w:p>", k)
			if (rs > 0 & re > 0 & pe > re & ps > 0 & ps < rs) {
				if (strpos(substr(s, rs, re - rs), ">" + mk + "</w:t>") > 0 &
				    _docx_fl_lastpos(s, "</w:r>", k) < rs &
				    _docx_fl_lastpos(s, "</w:p>", k) < ps) ok = 1
			}
		}
		if (ok) {
			// content starts after </w:pPr> if the paragraph has properties
			cs = ps + 5
			pp = strpos(substr(s, ps, rs - ps), "</w:pPr>")
			if (pp > 0) cs = ps + pp - 1 + 8
			re = re + 6
			body = substr(s, cs, rs - cs) + substr(s, re, pe - re)
			if (strpos(body, "<w:hyperlink") > 0 | strpos(body, "<w:fldChar") > 0) {
				// already linked (should not happen): only drop the marker run
				s = substr(s, 1, rs - 1) + substr(s, re, .)
				nbad++
			}
			else {
				s = substr(s, 1, cs - 1) + _docx_fl_links(body, "toc_bm" + num) + substr(s, pe, .)
				nlk++
			}
		}
		else {
			nbad++
			s = substr(s, 1, k - 1) + substr(s, k + 8, .)
		}
		k = strpos(s, "@@DOCXLK")
	}
	return(s)
}

// quoted list of the top-level files and folders of an unpacked package,
// [Content_Types].xml first (argument list for zipfile; 1.8.0)
string scalar _docx_zipitems(string scalar root)
{
	string colvector f
	string scalar s, q
	real scalar i
	q = char(34)
	s = ""
	f = dir(root, "files", "*")
	for (i = 1; i <= rows(f); i++) {
		if (f[i] == "[Content_Types].xml") s = q + f[i] + q + " " + s
		else s = s + q + f[i] + q + " "
	}
	f = dir(root, "dirs", "*")
	for (i = 1; i <= rows(f); i++) {
		if (f[i] != "." & f[i] != "..") s = s + q + f[i] + q + " "
	}
	return(strtrim(s))
}

// Stata's zipfile on Windows stores entry names with backslashes
// (word\document.xml); Word accepts that, but the zip format requires "/" and
// other zip readers (Java's ZipFile) then miss _rels/.rels. Rewrites
// the names in the central directory and the local headers in place (same
// length; compressed data and CRCs untouched). Returns the number of names
// fixed, or -1 if fn is not a readable zip file (1.8.0)
real scalar _docx_zipslash(string scalar fn)
{
	real scalar fh, e, k, lo, ncd, p, i, nl, loff, ln, nfix
	string scalar z, c, sig, nm
	fh = fopen(fn, "r")
	z = ""
	while ((c = fread(fh, 1048576)) != J(0, 0, "")) z = z + c
	fclose(fh)
	sig = "PK" + char((5, 6))
	e = 0
	lo = max((1, strlen(z) - 65557))
	for (k = strlen(z) - 21; k >= lo; k--) {
		if (substr(z, k, 4) == sig) {
			e = k
			break
		}
	}
	if (e == 0) return(-1)
	ncd = _docx_le(substr(z, e + 10, 2))
	p = _docx_le(substr(z, e + 16, 4)) + 1
	nfix = 0
	for (i = 1; i <= ncd; i++) {
		if (substr(z, p, 4) != "PK" + char((1, 2))) return(-1)
		nl = _docx_le(substr(z, p + 28, 2))
		loff = _docx_le(substr(z, p + 42, 4)) + 1
		nm = substr(z, p + 46, nl)
		if (strpos(nm, char(92))) {
			nm = subinstr(nm, char(92), "/")
			z = substr(z, 1, p + 45) + nm + substr(z, p + 46 + nl, .)
			if (substr(z, loff, 4) != "PK" + char((3, 4))) return(-1)
			ln = _docx_le(substr(z, loff + 26, 2))
			if (ln == nl) z = substr(z, 1, loff + 29) + nm + substr(z, loff + 30 + nl, .)
			nfix++
		}
		p = p + 46 + nl + _docx_le(substr(z, p + 30, 2)) + _docx_le(substr(z, p + 32, 2))
	}
	if (nfix) {
		unlink(fn)
		fh = fopen(fn, "w")
		fwrite(fh, z)
		fclose(fh)
	}
	return(nfix)
}

// little-endian unsigned integer from a byte string
real scalar _docx_le(string scalar b)
{
	real rowvector a
	real scalar k, v
	a = ascii(b)
	v = 0
	for (k = cols(a); k >= 1; k--) v = v * 256 + a[k]
	return(v)
}

end
