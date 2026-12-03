*! version 2.0.0  03dec2026 (Mata port of the Java version 1.0.3: same results; no Java, works in Stata 16)
*! docxlabel: copy a Microsoft Purview (MIP) sensitivity label from one Office
*! Open XML file to another, or report the label of a file. Pure Stata + Mata
*! (unzipfile, zipfile); no Java, no shell, no scripts, no Word.
program docxlabel, rclass
    version 16
    syntax anything(name=file id="file name"), [FROM(string) SAVing(string) REPLACE]

    gettoken file rest : file
    if `"`rest'"' != "" {
        di as err `"only one file name allowed; put quotes around names with spaces"'
        exit 198
    }
    _dl_abspath `"`file'"'
    local dl_tgt `"`dl_path'"'
    confirm file `"`dl_tgt'"'

    if `"`from'"' == "" {
        if `"`saving'"' != "" | "`replace'" != "" {
            di as err "saving() and replace may only be used with from()"
            exit 198
        }
        local dl_mode query
    }
    else {
        local dl_mode copy
        _dl_abspath `"`from'"'
        local dl_src `"`dl_path'"'
        confirm file `"`dl_src'"'
        if `"`saving'"' != "" {
            _dl_abspath `"`saving'"'
            local dest `"`dl_path'"'
            capture confirm new file `"`dest'"'
            if _rc & "`replace'" == "" {
                di as err `"file `dest' already exists; specify replace"'
                exit 602
            }
        }
        else local dest `"`dl_tgt'"'
    }

    // unpack, read / change the label parts in Mata, pack again (2.0.0)
    tempfile tf
    local dl_s "`tf'_s"
    local dl_t "`tf'_t"
    local dl_out "`tf'_out.zip"
    local dl_rc 0
    local dl_msg ""
    if "`dl_mode'" == "copy" mata: _dl_zipcheck(st_local("dl_src"))
    if "`dl_rc'" == "0" mata: _dl_zipcheck(st_local("dl_tgt"))
    if "`dl_rc'" == "0" & "`dl_mode'" == "copy" _dl_unz `"`dl_src'"' "`dl_s'"
    if "`dl_rc'" == "0" _dl_unz `"`dl_tgt'"' "`dl_t'"
    if "`dl_rc'" == "0" {
        capture noisily mata: _dl_run(st_local("dl_mode"), st_local("dl_s"), st_local("dl_t"), st_local("dl_src"), st_local("dl_tgt"))
        if _rc {
            local dl_rc = _rc
            local dl_msg "internal error in the Mata part"
        }
    }
    if "`dl_rc'" == "0" & "`dl_mode'" == "copy" {
        local cpwd `"`c(pwd)'"'
        mata: st_local("items", _dl_zipitems(st_local("dl_t")))
        quietly cd "`dl_t'"
        capture quietly zipfile `items', saving("`dl_out'", replace)
        local zrc = _rc
        quietly cd `"`cpwd'"'
        if !`zrc' {
            // zip entry names with "/" (zipfile writes "\" on Windows)
            mata: st_local("nfix", strofreal(_dl_zipslash(st_local("dl_out"))))
            if `nfix' < 0 local zrc 692
        }
        if `zrc' {
            local dl_rc 692
            local dl_msg "the changed file could not be packed (zipfile rc `zrc')"
        }
    }
    capture mata: _dl_rmtree(st_local("dl_s"))
    capture mata: _dl_rmtree(st_local("dl_t"))
    if "`dl_rc'" != "0" {
        capture erase "`dl_out'"
        di as err `"docxlabel: `dl_msg'"'
        exit `dl_rc'
    }

    if "`dl_mode'" == "copy" {
        capture copy `"`dl_out'"' `"`dest'"', replace
        if _rc {
            di as err `"could not write `dest' (rc `=_rc'); is the file open in Word?"'
            exit 603
        }
        capture erase `"`dl_out'"'
    }

    if `"`dl_name'"' != "" local what `""`dl_name'""'
    else local what "(name not stored in file)"
    if "`dl_mode'" == "query" {
        if "`dl_found'" == "1" {
            di as txt `"Sensitivity label of `dl_tgt':"'
            di as txt "  name:   " as res `"`what'"'
            di as txt "  id:     " as res "`dl_id'"
            di as txt "  tenant: " as res "`dl_site'"
            di as txt "  stored: " as res "`dl_nprops' MSIP_Label_* custom properties" ///
                cond("`dl_labelinfo'" == "1", " + LabelInfo.xml", "")
        }
        else di as txt `"No sensitivity label found in `dl_tgt'"'
    }
    else {
        di as txt `"Sensitivity label "' as res `"`what'"' as txt " (id `dl_id')"
        di as txt `"  copied from `dl_src'"'
        di as txt `"  to          `dest'"'
    }

    return local file     `"`dl_tgt'"'
    if "`dl_mode'" == "copy" {
        return local source `"`dl_src'"'
        return local saved  `"`dest'"'
    }
    return local name     `"`dl_name'"'
    return local labelid  "`dl_id'"
    return local siteid   "`dl_site'"
    return scalar labelinfo = `dl_labelinfo'
    return scalar nprops    = `dl_nprops'
    return scalar found     = `dl_found'
end

program _dl_abspath
    args path
    local p = subinstr(`"`path'"', "\", "/", .)
    if !(substr(`"`p'"', 1, 1) == "/" | regexm(`"`p'"', "^[A-Za-z]:/")) {
        local p = subinstr(c(pwd), "\", "/", .) + "/" + `"`p'"'
    }
    c_local dl_path `"`p'"'
end

program _dl_unz
    // unpack zip file `1' into the new folder `2' (cwd restored)
    args zip dir
    local cpwd `"`c(pwd)'"'
    capture mata: _dl_rmtree(st_local("dir"))
    quietly mkdir "`dir'"
    quietly cd "`dir'"
    capture quietly unzipfile `"`zip'"', replace
    local rc = _rc
    quietly cd `"`cpwd'"'
    if `rc' {
        c_local dl_rc 610
        c_local dl_msg `"`zip' could not be unpacked (unzipfile rc `rc')"'
    }
end

mata:
mata set matastrict on

// docxlabel 2.0.0: Mata port of the Java class DocxLabelJ (1.0.3); works on
// unpacked packages (folders); checked part by part against the Java version.
// No dollar sign, backtick or comment tokens inside strings (ado files are
// macro-expanded): quotes as char(34), backslash as char(92).

struct _dl_lab {
	string scalar custom, part, reltype, ct, xml, name, id, site
	real scalar haspart
	string colvector props
}

void _dl_fail(real scalar rc, string scalar msg)
{
	st_local("dl_rc", strofreal(rc))
	st_local("dl_msg", msg)
}

// file contents; ok = 0 if there is no such file
string scalar _dl_rd(string scalar fn, real scalar ok)
{
	real scalar fh
	string scalar s, c
	ok = fileexists(fn)
	if (!ok) return("")
	fh = fopen(fn, "r")
	s = ""
	while ((c = fread(fh, 1048576)) != J(0, 0, "")) s = s + c
	fclose(fh)
	return(s)
}

void _dl_mkdirs(string scalar d)
{
	string scalar sofar, part
	real scalar k
	if (direxists(d)) return
	sofar = ""
	part = d
	while ((k = strpos(part, "/")) > 0) {
		sofar = sofar + substr(part, 1, k)
		part = substr(part, k + 1, .)
		if (sofar != "/" & !direxists(sofar)) (void) _mkdir(sofar)
	}
	if (!direxists(d)) (void) _mkdir(d)
}

void _dl_wr(string scalar fn, string scalar s)
{
	real scalar fh, k
	k = 0
	while (strpos(substr(fn, k + 1, .), "/") > 0) k = k + strpos(substr(fn, k + 1, .), "/")
	if (k > 1) _dl_mkdirs(substr(fn, 1, k - 1))
	if (fileexists(fn)) unlink(fn)
	fh = fopen(fn, "w")
	fwrite(fh, s)
	fclose(fh)
}

// last position of t in s (0 if none)
real scalar _dl_lastpos(string scalar s, string scalar t)
{
	real scalar k, off, j
	k = 0
	off = 0
	while ((j = strpos(substr(s, off + 1, .), t)) > 0) {
		k = off + j
		off = k
	}
	return(k)
}

// tags <nm ...> (nm followed by blank, tab, newline, > or /); P = start positions
string colvector _dl_tags(string scalar s, string scalar nm, real colvector P)
{
	string colvector T
	string scalar c
	real scalar off, k, e
	T = J(0, 1, "")
	P = J(0, 1, .)
	off = 0
	while ((k = strpos(substr(s, off + 1, .), nm)) > 0) {
		k = off + k
		c = substr(s, k + strlen(nm), 1)
		if (c == " " | c == ">" | c == "/" | c == char(9) | c == char(10) | c == char(13)) {
			e = strpos(substr(s, k, .), ">")
			if (e == 0) break
			T = T \ substr(s, k, e)
			P = P \ k
			off = k + e - 1
		}
		else off = k
	}
	return(T)
}

// attribute value; has = 0 if the tag has no such attribute
string scalar _dl_attr(string scalar tag, string scalar nm, real scalar has)
{
	string scalar q
	q = char(34)
	has = ustrregexm(tag, "\s" + nm + "\s*=\s*" + q + "([^" + q + "]*)" + q)
	if (has) return(ustrregexs(1))
	return("")
}

real scalar _dl_ends(string scalar s, string scalar t)
{
	if (strlen(s) < strlen(t)) return(0)
	return(substr(s, strlen(s) - strlen(t) + 1, .) == t)
}

string scalar _dl_norm(string scalar t0)
{
	string scalar t
	t = subinstr(t0, char(92), "/")
	while (substr(t, 1, 1) == "/") t = substr(t, 2, .)
	if (substr(t, 1, 2) == "./") t = substr(t, 3, .)
	return(t)
}

string scalar _dl_unesc(string scalar s0)
{
	string scalar s
	s = subinstr(s0, "&lt;", "<")
	s = subinstr(s, "&gt;", ">")
	s = subinstr(s, "&quot;", char(34))
	s = subinstr(s, "&apos;", "'")
	s = subinstr(s, "&amp;", "&")
	return(s)
}

// s without the tags whose keep is 0
string scalar _dl_keeptags(string scalar s, string colvector T, real colvector P, real colvector keep)
{
	string scalar out
	real scalar cur, i
	out = ""
	cur = 1
	for (i = 1; i <= rows(T); i++) {
		if (!keep[i]) {
			out = out + substr(s, cur, P[i] - cur)
			cur = P[i] + strlen(T[i])
		}
	}
	return(out + substr(s, cur, .))
}

string scalar _dl_overridect(string scalar ctx, string scalar part, real scalar has)
{
	string colvector T
	real colvector P
	string scalar pn
	real scalar i, h
	T = _dl_tags(ctx, "<Override", P)
	for (i = 1; i <= rows(T); i++) {
		pn = _dl_attr(T[i], "PartName", h)
		if (h & strlower(_dl_norm(pn)) == strlower(part)) return(_dl_attr(T[i], "ContentType", has))
	}
	has = 0
	return("")
}

string scalar _dl_removeoverride(string scalar ctx, string scalar part)
{
	string colvector T
	real colvector P, keep
	string scalar pn
	real scalar i, h
	T = _dl_tags(ctx, "<Override", P)
	keep = J(rows(T), 1, 1)
	for (i = 1; i <= rows(T); i++) {
		pn = _dl_attr(T[i], "PartName", h)
		if (h & strlower(_dl_norm(pn)) == strlower(part)) keep[i] = 0
	}
	return(_dl_keeptags(ctx, T, P, keep))
}

string scalar _dl_removelabelrels(string scalar rels)
{
	string colvector T
	real colvector P, keep
	string scalar ty
	real scalar i, h
	T = _dl_tags(rels, "<Relationship", P)
	keep = J(rows(T), 1, 1)
	for (i = 1; i <= rows(T); i++) {
		ty = _dl_attr(T[i], "Type", h)
		if (h & _dl_ends(ty, "/classificationlabels")) keep[i] = 0
	}
	return(_dl_keeptags(rels, T, P, keep))
}

// add before the last closing; rc 610 if there is none
string scalar _dl_insertbefore(string scalar xml, string scalar closing, string scalar add, real scalar rc)
{
	real scalar i
	i = _dl_lastpos(xml, closing)
	if (i == 0) {
		_dl_fail(610, "malformed package part: " + closing + " not found")
		rc = 610
		return(xml)
	}
	return(substr(xml, 1, i - 1) + add + substr(xml, i, .))
}

string scalar _dl_newrelid(string scalar rels)
{
	real scalar k
	k = 1
	while (strpos(rels, "Id=" + char(34) + "rIdDL" + strofreal(k) + char(34)) > 0) k++
	return("rIdDL" + strofreal(k))
}

// MSIP_Label_* property blocks (start tag to the first </property> after it); S = start positions
string colvector _dl_propblocks(string scalar cx, real colvector S)
{
	string colvector T, B
	real colvector P
	string scalar nm
	real scalar i, h, e
	T = _dl_tags(cx, "<property", P)
	B = J(0, 1, "")
	S = J(0, 1, .)
	for (i = 1; i <= rows(T); i++) {
		nm = _dl_attr(T[i], "name", h)
		if (!h | substr(nm, 1, 11) != "MSIP_Label_") continue
		e = strpos(substr(cx, P[i] + strlen(T[i]), .), "</property>")
		if (e == 0) continue
		if (rows(B)) {
			if (P[i] < S[rows(S)] + strlen(B[rows(B)])) continue
		}
		B = B \ substr(cx, P[i], strlen(T[i]) + e - 1 + 11)
		S = S \ P[i]
	}
	return(B)
}

string scalar _dl_dropblocks(string scalar cx, string colvector B, real colvector S)
{
	string scalar out
	real scalar cur, i
	out = ""
	cur = 1
	for (i = 1; i <= rows(B); i++) {
		out = out + substr(cx, cur, S[i] - cur)
		cur = S[i] + strlen(B[i])
	}
	return(out + substr(cx, cur, .))
}

// label of an unpacked package; rc 610 (and dl_rc/dl_msg) if it is not a valid package
void _dl_readlabel(string scalar root, string scalar label, struct _dl_lab scalar L, real scalar rc)
{
	string scalar rels, ctx, ty, tg, x, rest, t, v, cx, nm, guid, suf, val, c
	string colvector T, G, En, Nm, Si
	real colvector P, S
	real scalar ok1, ok2, ok, h, h1, h2, i, j, pick
	L.custom = "docProps/custom.xml"
	L.part = ""
	L.haspart = 0
	L.reltype = "http://schemas.microsoft.com/office/2020/02/relationships/classificationlabels"
	L.ct = "application/vnd.ms-office.classificationlabels+xml"
	L.xml = ""
	L.props = J(0, 1, "")
	L.name = ""
	L.id = ""
	L.site = ""
	rc = 0
	rels = _dl_rd(root + "/_rels/.rels", ok1)
	ctx = _dl_rd(root + "/[Content_Types].xml", ok2)
	if (!ok1 | !ok2) {
		rc = 610
		_dl_fail(610, label + " is not a valid OOXML package (no _rels/.rels or [Content_Types].xml)")
		return
	}
	T = _dl_tags(rels, "<Relationship", P)
	for (i = 1; i <= rows(T); i++) {
		ty = _dl_attr(T[i], "Type", h1)
		tg = _dl_attr(T[i], "Target", h2)
		if (!h1 | !h2) continue
		if (_dl_ends(ty, "/custom-properties")) L.custom = _dl_norm(tg)
		else if (_dl_ends(ty, "/classificationlabels") & !L.haspart) {
			L.reltype = ty
			L.part = _dl_norm(tg)
			L.haspart = 1
		}
	}
	if (L.haspart) {
		x = _dl_rd(root + "/" + L.part, ok)
		if (!ok) {
			L.haspart = 0
			L.part = ""
		}
		else {
			L.xml = x
			c = _dl_overridect(ctx, L.part, h)
			if (h) L.ct = c
			rest = x
			while (ustrregexm(rest, "<(?:\w+:)?label\s[^>]*>")) {
				t = ustrregexs(0)
				rest = substr(rest, strpos(rest, t) + strlen(t), .)
				v = _dl_attr(t, "removed", h)
				if (h & (v == "1" | strlower(v) == "true")) continue
				v = _dl_attr(t, "id", h)
				if (h) L.id = v
				v = _dl_attr(t, "siteId", h)
				if (h) L.site = v
				break
			}
		}
	}
	cx = _dl_rd(root + "/" + L.custom, ok)
	if (ok) L.props = _dl_propblocks(cx, S)
	G = J(0, 1, "")
	En = J(0, 1, "")
	Nm = J(0, 1, "")
	Si = J(0, 1, "")
	for (i = 1; i <= rows(L.props); i++) {
		nm = _dl_attr(substr(L.props[i], 1, strpos(L.props[i], ">")), "name", h)
		if (!h | strlen(nm) < 49) continue
		guid = substr(nm, 12, 36)
		suf = substr(nm, 49, .)
		if (ustrregexm(L.props[i], ">([^<]*)</[^>]*>\s*</property>")) val = _dl_unesc(ustrregexs(1))
		else val = ""
		j = 0
		for (h = 1; h <= rows(G); h++) {
			if (G[h] == guid) {
				j = h
				break
			}
		}
		if (j == 0) {
			G = G \ guid
			En = En \ ""
			Nm = Nm \ ""
			Si = Si \ ""
			j = rows(G)
		}
		if (suf == "Enabled") En[j] = val
		else if (suf == "Name") Nm[j] = val
		else if (suf == "SiteId") Si[j] = val
	}
	pick = 0
	for (i = 1; i <= rows(G); i++) {
		if (strlower(En[i]) == "true") {
			pick = i
			break
		}
	}
	if (pick == 0 & rows(G)) pick = 1
	if (pick) {
		L.name = Nm[pick]
		if (L.id == "") L.id = G[pick]
		if (L.site == "") L.site = Si[pick]
	}
	L.id = strlower(subinstr(subinstr(L.id, "{", ""), "}", ""))
	L.site = strlower(subinstr(subinstr(L.site, "{", ""), "}", ""))
}

string scalar _dl_addprops(string scalar xml0, string colvector props, real scalar rc)
{
	string colvector T
	real colvector P
	string scalar xml, out, t2, q
	real scalar i, k, j, cur, pid
	q = char(34)
	xml = xml0
	i = strpos(xml, "<Properties")
	if (i == 0) {
		_dl_fail(610, "malformed custom properties part")
		rc = 610
		return(xml)
	}
	if (_dl_lastpos(xml, "</Properties>") == 0) {
		k = strpos(substr(xml, i, .), "/>")
		if (k == 0) {
			_dl_fail(610, "malformed custom properties part")
			rc = 610
			return(xml)
		}
		k = i + k - 1
		xml = substr(xml, 1, k - 1) + "></Properties>" + substr(xml, k + 2, .)
	}
	if (rows(props)) {
		j = i + strpos(substr(xml, i, .), ">") - 1
		if (strpos(substr(xml, i, j - i), "xmlns:vt=") == 0) {
			xml = substr(xml, 1, j - 1) + " xmlns:vt=" + q + "http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes" + q + substr(xml, j, .)
		}
		xml = _dl_insertbefore(xml, "</Properties>", invtokens(props', ""), rc)
		if (rc) return(xml)
	}
	T = _dl_tags(xml, "<property", P)
	out = ""
	cur = 1
	pid = 2
	for (i = 1; i <= rows(T); i++) {
		t2 = ustrregexrf(T[i], "\bpid\s*=\s*" + q + "[0-9]*" + q, "pid=" + q + strofreal(pid) + q)
		pid++
		out = out + substr(xml, cur, P[i] - cur) + t2
		cur = P[i] + strlen(T[i])
	}
	return(out + substr(xml, cur, .))
}

// relative paths of all files under root
string colvector _dl_files(string scalar root, string scalar rel)
{
	string colvector f, d, r
	string scalar here
	real scalar i
	here = (rel == "" ? root : root + "/" + rel)
	f = dir(here, "files", "*")
	r = J(0, 1, "")
	for (i = 1; i <= rows(f); i++) r = r \ (rel == "" ? f[i] : rel + "/" + f[i])
	d = dir(here, "dirs", "*")
	for (i = 1; i <= rows(d); i++) {
		if (d[i] == "." | d[i] == "..") continue
		r = r \ _dl_files(root, (rel == "" ? d[i] : rel + "/" + d[i]))
	}
	return(r)
}

void _dl_rmtree(string scalar d)
{
	string colvector f
	real scalar i
	if (!direxists(d)) return
	f = dir(d, "files", "*")
	for (i = 1; i <= rows(f); i++) (void) _unlink(d + "/" + f[i])
	f = dir(d, "dirs", "*")
	for (i = 1; i <= rows(f); i++) {
		if (f[i] != "." & f[i] != "..") _dl_rmtree(d + "/" + f[i])
	}
	(void) _rmdir(d)
}

// copy the label of the unpacked package sroot into the unpacked package troot
void _dl_copy(string scalar sroot, string scalar troot, string scalar slabel, string scalar tlabel, struct _dl_lab scalar L, real scalar rc)
{
	string scalar rels, ctx, ty, tg, o, newlabel, cpath, tcx, newc, tcustom, q
	string colvector T, old, B, F
	real colvector P, S
	real scalar ok1, ok2, ok, h1, h2, hc, h, i, j, newc_set
	q = char(34)
	_dl_readlabel(sroot, slabel, L, rc)
	if (rc) return
	if (!rows(L.props) & !L.haspart) {
		rc = 459
		_dl_fail(459, "no sensitivity label found in " + slabel)
		return
	}
	rels = _dl_rd(troot + "/_rels/.rels", ok1)
	ctx = _dl_rd(troot + "/[Content_Types].xml", ok2)
	if (!ok1 | !ok2) {
		rc = 610
		_dl_fail(610, tlabel + " is not a valid OOXML package (no _rels/.rels or [Content_Types].xml)")
		return
	}
	tcustom = ""
	hc = 0
	old = J(0, 1, "")
	T = _dl_tags(rels, "<Relationship", P)
	for (i = 1; i <= rows(T); i++) {
		ty = _dl_attr(T[i], "Type", h1)
		tg = _dl_attr(T[i], "Target", h2)
		if (!h1 | !h2) continue
		if (_dl_ends(ty, "/custom-properties")) {
			tcustom = _dl_norm(tg)
			hc = 1
		}
		else if (_dl_ends(ty, "/classificationlabels")) {
			o = strlower(_dl_norm(tg))
			h = 0
			for (j = 1; j <= rows(old); j++) {
				if (old[j] == o) h = 1
			}
			if (!h) old = old \ o
		}
	}
	rels = _dl_removelabelrels(rels)
	for (j = 1; j <= rows(old); j++) ctx = _dl_removeoverride(ctx, old[j])
	newlabel = ""
	if (L.haspart) {
		newlabel = L.part
		rels = _dl_insertbefore(rels, "</Relationships>", "<Relationship Id=" + q + _dl_newrelid(rels) + q + " Type=" + q + L.reltype + q + " Target=" + q + newlabel + q + "/>", rc)
		if (rc) return
		ctx = _dl_removeoverride(ctx, newlabel)
		ctx = _dl_insertbefore(ctx, "</Types>", "<Override PartName=" + q + "/" + newlabel + q + " ContentType=" + q + L.ct + q + "/>", rc)
		if (rc) return
	}
	cpath = (hc ? tcustom : "docProps/custom.xml")
	tcx = _dl_rd(troot + "/" + cpath, ok)
	newc = ""
	newc_set = 0
	if (ok) {
		B = _dl_propblocks(tcx, S)
		newc = _dl_addprops(_dl_dropblocks(tcx, B, S), L.props, rc)
		if (rc) return
		newc_set = 1
	}
	else if (rows(L.props)) {
		newc = _dl_addprops("<?xml version=" + q + "1.0" + q + " encoding=" + q + "UTF-8" + q + " standalone=" + q + "yes" + q + "?>" + char(13) + char(10) + "<Properties xmlns=" + q + "http://schemas.openxmlformats.org/officeDocument/2006/custom-properties" + q + " xmlns:vt=" + q + "http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes" + q + "></Properties>", L.props, rc)
		if (rc) return
		newc_set = 1
	}
	if (newc_set) {
		if (!hc) {
			rels = _dl_insertbefore(rels, "</Relationships>", "<Relationship Id=" + q + _dl_newrelid(rels) + q + " Type=" + q + "http://schemas.openxmlformats.org/officeDocument/2006/relationships/custom-properties" + q + " Target=" + q + cpath + q + "/>", rc)
			if (rc) return
		}
		(void) _dl_overridect(ctx, cpath, h)
		if (!h) {
			ctx = _dl_insertbefore(ctx, "</Types>", "<Override PartName=" + q + "/" + cpath + q + " ContentType=" + q + "application/vnd.openxmlformats-officedocument.custom-properties+xml" + q + "/>", rc)
			if (rc) return
		}
	}
	// write into troot: old label parts out, new parts in
	F = _dl_files(troot, "")
	for (i = 1; i <= rows(F); i++) {
		for (j = 1; j <= rows(old); j++) {
			if (strlower(F[i]) == old[j] & !(newlabel != "" & strlower(F[i]) == strlower(newlabel))) (void) _unlink(troot + "/" + F[i])
		}
	}
	_dl_wr(troot + "/_rels/.rels", rels)
	_dl_wr(troot + "/[Content_Types].xml", ctx)
	if (newc_set) _dl_wr(troot + "/" + cpath, newc)
	if (newlabel != "") _dl_wr(troot + "/" + newlabel, L.xml)
}

// 610 if the file is encrypted (OLE compound file) or not a zip file
void _dl_zipcheck(string scalar fn)
{
	real scalar fh
	string scalar h
	transmorphic r
	real rowvector a
	fh = fopen(fn, "r")
	r = fread(fh, 4)
	fclose(fh)
	h = (r == J(0, 0, "") ? "" : r)
	a = ascii(h)
	if (cols(a) == 4) {
		if (a == (208, 207, 17, 224)) {
			_dl_fail(610, fn + " is encrypted (password, or a sensitivity label with protection); only unencrypted files can be read or changed")
			return
		}
	}
	if (strlen(h) < 2 | substr(h, 1, 2) != "PK") _dl_fail(610, fn + " is not a docx/OOXML (zip) file")
}

void _dl_run(string scalar mode, string scalar sroot, string scalar troot, string scalar slabel, string scalar tlabel)
{
	struct _dl_lab scalar L
	real scalar rc
	rc = 0
	if (mode == "query") _dl_readlabel(troot, tlabel, L, rc)
	else _dl_copy(sroot, troot, slabel, tlabel, L, rc)
	if (rc) return
	st_local("dl_found", (rows(L.props) | L.haspart) ? "1" : "0")
	st_local("dl_name", L.name)
	st_local("dl_id", L.id)
	st_local("dl_site", L.site)
	st_local("dl_nprops", strofreal(rows(L.props)))
	st_local("dl_labelinfo", strofreal(L.haspart))
}

// quoted list of the top-level files and folders (for zipfile), [Content_Types].xml first
string scalar _dl_zipitems(string scalar root)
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

real scalar _dl_le(string scalar b)
{
	real rowvector a
	real scalar k, v
	a = ascii(b)
	v = 0
	for (k = cols(a); k >= 1; k--) v = v * 256 + a[k]
	return(v)
}

// zipfile on Windows stores entry names with backslashes; rewrite them to "/"
// in the central directory and the local headers (same length, in place).
// Returns the number of names fixed, -1 if fn is not a readable zip file
real scalar _dl_zipslash(string scalar fn)
{
	real scalar fh, e, k, lo, ncd, p, i, nl, loff, nfix
	string scalar z, c, nm
	fh = fopen(fn, "r")
	z = ""
	while ((c = fread(fh, 1048576)) != J(0, 0, "")) z = z + c
	fclose(fh)
	e = 0
	lo = max((1, strlen(z) - 65557))
	for (k = strlen(z) - 21; k >= lo; k--) {
		if (substr(z, k, 4) == "PK" + char((5, 6))) {
			e = k
			break
		}
	}
	if (e == 0) return(-1)
	ncd = _dl_le(substr(z, e + 10, 2))
	p = _dl_le(substr(z, e + 16, 4)) + 1
	nfix = 0
	for (i = 1; i <= ncd; i++) {
		if (substr(z, p, 4) != "PK" + char((1, 2))) return(-1)
		nl = _dl_le(substr(z, p + 28, 2))
		loff = _dl_le(substr(z, p + 42, 4)) + 1
		nm = substr(z, p + 46, nl)
		if (strpos(nm, char(92))) {
			nm = subinstr(nm, char(92), "/")
			z = substr(z, 1, p + 45) + nm + substr(z, p + 46 + nl, .)
			if (substr(z, loff, 4) != "PK" + char((3, 4))) return(-1)
			if (_dl_le(substr(z, loff + 26, 2)) == nl) z = substr(z, 1, loff + 29) + nm + substr(z, loff + 30 + nl, .)
			nfix++
		}
		p = p + 46 + nl + _dl_le(substr(z, p + 30, 2)) + _dl_le(substr(z, p + 32, 2))
	}
	if (nfix) {
		unlink(fn)
		fh = fopen(fn, "w")
		fwrite(fh, z)
		fclose(fh)
	}
	return(nfix)
}
end
