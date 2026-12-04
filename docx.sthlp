{smcl}
{* *! version 1.8.0  03dec2026}{...}
{findalias asfradohelp}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[RPT] putdocx" "help putdocx"}{...}
{vieweralsosee "[G-4] text" "help graph_text"}{...}
{vieweralsosee "docxlabel" "help docxlabel"}{...}
{viewerjumpto "Syntax" "docx##syntax"}{...}
{viewerjumpto "Description" "docx##description"}{...}
{viewerjumpto "SMCL markup" "docx##smcl"}{...}
{viewerjumpto "Limitations" "docx##limits"}{...}
{viewerjumpto "Examples" "docx##example"}{...}
{viewerjumpto "Stored results" "docx##results"}{...}
{viewerjumpto "Links in the table of contents" "docx##toclinks"}{...}
{viewerjumpto "Requirements and compatibility" "docx##compat"}{...}
{viewerjumpto "Author" "docx##author"}{...}
{title:Title}

{phang}
{bf:docx} {hline 2} Extended functions for putdocx


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:docx}
[{it:docx_spec}]
[{cmd:,} {it:options}]

{p 8 17 2}
{cmd:docx text} {cmd:"}{it:text}{cmd:"} | {cmd:(}{it:exp}{cmd:)}
[{cmd:,} {it:{help putdocx paragraph:putdocx text options}}]

{p 8 17 2}
{cmd:docx table} {it:tablename}{cmd:(}{it:i}{cmd:,}{it:j}{cmd:)} {cmd:=} {cmd:"}{it:text}{cmd:"} |
{cmd:(}{it:exp}{cmd:)}
[{cmd:,} {it:{help putdocx table:cell options}}]

{p 8 17 2}
{cmd:docx table} {it:tablename} {cmd:=} {it:content}
[{cmd:,} {it:{help putdocx table:table options}}]

{p 8 17 2}
{cmd:docx collect}
[{cmd:,} {it:{help putdocx collect:putdocx collect options}}]

{pstd}
{it:text} in the forms above, and in {opt text()} of {cmd:maintitle}, {cmd:author}, {cmd:title} and {cmd:subtitle}, may
contain {help docx##smcl:SMCL markup} such as {cmd:R{c -(}sup:2{c )-}} or {cmd:{c -(}it:P{c )-} < 0.001}.

{synoptset 23 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:docx_spec}
{synopt:{opt begin}}Initiates a new docx document with page numbers in the footer. The document font is Arial 11
unless {opt font()} is given; its font name is also used by the headings, the author line, the
date, {cmd:docx paragraph}
and the table of contents.{p_end}
{synopt:{opt start}}See {cmd:begin}{p_end}
{synopt:{opt open}}See {cmd:begin}{p_end}
{synopt:{opt maintitle}}Adds the specified text as main title to the current page.{p_end}
{synopt:{opt date}}Adds the current date in ISO format (YYYY-MM-DD), centred, in the document font name, size 16. Option
{opt sty:le}{cmd:(}{it:sname}{cmd:)} (as in {help putdocx paragraph}) applies a Word paragraph style
instead of these defaults.{p_end}
{synopt:{opt author}}Adds the author name.{p_end}
{synopt:{opt starttoc}}Adds table of contents at the current point, with within-document links to titles and
subtitles (set by {cmd:docx save}; see {help docx##toclinks:Links in the table of contents}). Table of
contents needs to be "started" before calling {cmd:docx title}
and {cmd:docx subtitle}.{p_end}
{synopt:{opt title}}Inserts the specified text as a title.{p_end}
{synopt:{opt subtitle}}Inserts the specified text as a subtitle.{p_end}
{synopt:{opt text}}Adds text with SMCL markup to the current paragraph; same syntax and options as
{help putdocx text}.{p_end}
{synopt:{opt table}}Same syntax as {help putdocx table}; SMCL markup in cell text and in the cells of tables filled from
{cmd:data()}, {cmd:matrix()}, {cmd:etable} or {cmd:mata()}.{p_end}
{synopt:{opt collect}}Same as {help putdocx collect}; SMCL markup in the cells (for example in variable labels) is
applied. Needs Stata 17 or later.{p_end}
{synopt:{opt paragraph}}Start a new paragraph with default settings
({it:halign(left) indent(left,0.5)}, the document font name, size 11). With options, such as
{opt sty:le}{cmd:(}{it:sname}{cmd:)}, it is {help putdocx paragraph} with exactly these options and none of the
defaults.{p_end}
{synopt:{opt emptylines}}Adds empty lines.{p_end}
{synopt:{opt tableshader}}Shades every other line in a table, to improve readability.{p_end}
{synopt:{opt checkpoint}}Stores the document as docx file, but without closing the putdocx session. Thus, you can
continue to edit the docx document in memory.{p_end}
{synopt:{opt save}}Stores the document as docx file, and closes the in-memory docx document. Two forms: {cmd:docx save}
{it:filename} [{cmd:,} {it:putdocx save options}]
saves to exactly {it:filename}, like {help putdocx save}; {cmd:docx save, path() filestub()} creates unique, numbered
file names. Both forms accept {opt senslabel()} and {opt rc}.{p_end}
{synopt:{opt label}}Copies (or reports) a Microsoft Purview sensitivity label; {cmd:docx label} {it:...} is the same as
{helpb docxlabel} {it:...}.{p_end}
{synopt:{it:everything else}}What is not defined above is passed forward to {cmd:putdocx} without change, thus
{cmd:docx} acts as an abbreviation to {cmd:putdocx}.{p_end}
{synoptline}
{syntab:begin options}
{synopt:{opt font}{cmd:(}{it:{help putdocx_paragraph##fspec:fspec}}{cmd:)}}The document font, as in
{help putdocx begin}; default {cmd:font("Arial", 11)}. The font name in {it:fspec} is the default font name of the
headings, the
author line, the date, {cmd:docx paragraph} and the table of contents.{p_end}
{synopt:{it:putdocx begin options}}All other options of {help putdocx begin}.{p_end}

{syntab:maintitle options}
{synopt:{opt text(string)}}The text to be added as main title, with SMCL markup. One pair of outer quotes is removed. By
default, this starts a new paragraph.{p_end}
{synopt:{opt newline}}Continue the last paragraph in a new line, without starting a new paragraph. Recommended if the
main title needs to have multiple rows.{p_end}
{synopt:{opt font}{cmd:(}{it:{help putdocx_paragraph##fspec:fspec}}{cmd:)}}Font of this main title. As in
{help putdocx paragraph}; replaces the default font of this paragraph (the document font name, size 24). With
{opt newline}, the font applies to the new
line only.{p_end}
{synopt:{opt sty:le}{cmd:(}{it:sname}{cmd:)}}Word paragraph style of the main title, as in
{help putdocx paragraph}, e.g. {cmd:style(Title)}. Without {opt style()}, the defaults of {cmd:docx} are centered, the
document font name, size 24, italic. These defaults are not applied when using {opt style()}, and only {opt font()}
and the switches given in the same call are added. With {opt newline}, the line continues the previous paragraph (its
alignment, font and size); only italic is applied by default, unless {opt noitalic} is given. For emphasis that is not a
default, use
{help docx##smcl:SMCL markup} in {opt text()}, such as {cmd:{c -(}bf:}...{cmd:{c )-}} or
{cmd:{c -(}it:}...{cmd:{c )-}}.{p_end}
{synopt:{opt bold}}Bold main title (default: not bold).{p_end}
{synopt:{opt noital:ic}}Main title not in italics (default: italics; no effect with {opt style()}).{p_end}

{syntab:author options}
{synopt:{opt text(string)}}The text to be added as author name, with SMCL markup. One pair of outer quotes is
removed.{p_end}
{synopt:{opt font}{cmd:(}{it:{help putdocx_paragraph##fspec:fspec}}{cmd:)}}Font of the author line. As in
{help putdocx paragraph}; replaces the default font of this paragraph (the document font name, size 16).{p_end}
{synopt:{opt sty:le}{cmd:(}{it:sname}{cmd:)}}Word paragraph style of the author line, as in
{help putdocx paragraph}, e.g. {cmd:style(Title)}. With {opt style()}, the defaults of {cmd:docx} (centred, the document
font name, size 16, italic) are not
applied, and only {opt font()} and the switches given in the same call are added; for emphasis that is not a
default, use
{help docx##smcl:SMCL markup} in {opt text()}, such as {cmd:{c -(}bf:}...{cmd:{c )-}} or
{cmd:{c -(}it:}...{cmd:{c )-}}.{p_end}
{synopt:{opt bold}}Bold author line (default: not bold).{p_end}
{synopt:{opt noital:ic}}Author line not in italics (default: italics; no effect with {opt style()}).{p_end}

{syntab:starttoc options}
{synopt:{opt nopage}}Do not fill the page column title in the table of contents. If you add titles and subtitles and
specify page numbers, these will still appear in the table of contents.{p_end}
{synopt:{opt font(fontname)}}Font name of the table of contents (default: the document font name); a name only, the
sizes are
set by {opt headsize()} and {opt rowsize()}. The {opt font()}
options of {cmd:title} and {cmd:subtitle} do not change the table of contents. Lines written with {opt nativelink}
show the document font and size instead, because {cmd:putdocx} drops the font of linked text in table cells.{p_end}
{synopt:{opt head:size(#)}}Font size of the header row ("Contents" and "Page"); default 13.{p_end}
{synopt:{opt row:size(#)}}Font size of the table-of-contents lines; default 11.{p_end}

{syntab:title options}
{synopt:{opt text(string)}}The text to be added as section title, with SMCL markup. One pair of outer quotes is
removed.{p_end}
{synopt:{opt toc}}Add the current title to the table of contents.{p_end}
{synopt:{opt nat:ivelink}}Requires {opt toc}. Link the table-of-contents line with {cmd:putdocx}'s own bookmarks
(Stata 18 or later) instead of the default whole-line link, so the document can also be saved with
{cmd:putdocx save}; see {help docx##toclinks:Links in the table of contents}.{p_end}
{synopt:{opt page:number(#)}}Add the specified number as page number to the table of contents. Page number needs to be
specified manually (at least up to Stata version 19.0).{p_end}
{synopt:{opt sty:le}{cmd:(}{it:sname}{cmd:)}}Word paragraph style of this
heading, as in {help putdocx paragraph}, e.g. {cmd:style(Heading1)}. With {opt style()}, the heading takes its
alignment, font, size, colour and bold or italic face from the style: the defaults of {cmd:docx} (left aligned, the
document font name, size 13, bold) are not applied, and only {opt font()} and the switches given in the same call are
added; for emphasis that is not a default, use
{help docx##smcl:SMCL markup} in {opt text()}, such as {cmd:{c -(}bf:}...{cmd:{c )-}} or
{cmd:{c -(}it:}...{cmd:{c )-}}. The table of contents keeps its own format (see {cmd:starttoc}).{p_end}
{synopt:{opt font}{cmd:(}{it:{help putdocx_paragraph##fspec:fspec}}{cmd:)}}Font of this heading. As in
{help putdocx paragraph}; replaces the default font of this paragraph (the document font name, size 13). The table of
contents keeps its own font
(see {cmd:starttoc}).{p_end}
{synopt:{opt nobold}}Heading not in bold (default: bold; no effect with {opt style()}).{p_end}
{synopt:{opt ital:ic}}Heading in italics (default: not italic).{p_end}

{syntab:subtitle options}
{synopt:{opt text(string)}}The text to be added as section subtitle, with SMCL markup. One pair of outer quotes is
removed.{p_end}
{synopt:{opt toc}}Add the current title to the table of contents.{p_end}
{synopt:{opt nat:ivelink}}Requires {opt toc}. Link the table-of-contents line with {cmd:putdocx}'s own bookmarks
(Stata 18 or later) instead of the default whole-line link, so the document can also be saved with
{cmd:putdocx save}; see {help docx##toclinks:Links in the table of contents}.{p_end}
{synopt:{opt page:number(#)}}Add the specified number as page number to the table of contents. Page number needs to be
specified manually (at least up to Stata version 19.0).{p_end}
{synopt:{opt indentation(#)}}In the table of contents, use extra indentation. # must be a nonnegative integer.{p_end}
{synopt:{opt sty:le}{cmd:(}{it:sname}{cmd:)}}Word paragraph style of this
heading, as in {help putdocx paragraph}, e.g. {cmd:style(Heading1)}. With {opt style()}, the heading takes its
alignment, font, size, colour and bold or italic face from the style: the defaults of {cmd:docx} (left aligned, the
document font name, size 11, bold) are not applied, and only {opt font()} and the switches given in the same call are
added; for emphasis that is not a default, use
{help docx##smcl:SMCL markup} in {opt text()}, such as {cmd:{c -(}bf:}...{cmd:{c )-}} or
{cmd:{c -(}it:}...{cmd:{c )-}}. The table of contents keeps its own format (see {cmd:starttoc}).{p_end}
{synopt:{opt font}{cmd:(}{it:{help putdocx_paragraph##fspec:fspec}}{cmd:)}}Font of this heading. As in
{help putdocx paragraph}; replaces the default font of this paragraph (the document font name, size 11). The table of
contents keeps its own font
(see {cmd:starttoc}).{p_end}
{synopt:{opt nobold}}Heading not in bold (default: bold; no effect with {opt style()}).{p_end}
{synopt:{opt ital:ic}}Heading in italics (default: not italic).{p_end}

{syntab:text options}
{synopt:{it:putdocx text options}}All options of
{help putdocx text}. {opt bold}, {opt italic}, {opt underline}[{cmd:()}] and {opt script()} act as if the whole text
were enclosed in the matching markup.{p_end}
{synopt:{opt bookmark()}}Goes on the first run of the text.{p_end}
{synopt:{opt linebreak}[{cmd:(}{it:#}{cmd:)}]}Goes on the last run of the text.{p_end}
{synopt:{opt trim}}Removes leading and trailing blanks of the whole text.{p_end}

{syntab:table options}
{synopt:{it:putdocx table options}}All options of {help putdocx table}. In a cell
({it:tablename}{cmd:(}{it:i}{cmd:,}{it:j}{cmd:)} {cmd:=} ...), cell options such as {opt colspan()}, {opt halign()} or
{opt shading()} are applied once, and font options to every run of the text.{p_end}

{syntab:emptylines options}
{synopt:{opt lines(#)}}The number of empty lines to be added.{p_end}

{syntab:tableshader options}
{synopt:{opt tbl(table_name)}}The name of the table to be colored.{p_end}
{synopt:{opt head:errow(#)}}The number of header rows. These are colored uniformly using color1. Specify it only if you
want to override the automatic obtainment of header row count.{p_end}
{synopt:{opt title}}Specify if the table contains a title (taking up the first row, that should not be colored).{p_end}
{synopt:{opt notes}}Specify if the table contains notes (taking up the last row, that should not be colored).{p_end}
{synopt:{opt color1(sspec)}}The color used in the header (see the {opt shader} option in {help putdocx table} for color
format details).{p_end}
{synopt:{opt color2(sspec)}}The color used in every other row of the body of the table (see the {opt shader} option in
{help putdocx table} for color format details).{p_end}

{syntab:checkpoint options}
{synopt:{opt name(string)}}The path and name of the document to be created. It needs to be enclosed in quotes or
compound double quotes.{p_end}
{synopt:{opt replace}}Allow to overwrite an existing file.{p_end}

{syntab:save options}
{synopt:{it:filename}}Path and name of the file to be created, as in {help putdocx save}; {cmd:.docx} is added if there
is no extension. Names with spaces must be in double quotes. Not allowed together 
with {opt path()} and {opt filestub()}. {opt replace} and {opt append}{cmd:[(}{it:...}{cmd:)]} are available only with
{it:filename}: all other options are passed to {help putdocx save} unchanged.{p_end}
{synopt:{opt path(string)}}The path of the document to be created. The path needs to be enclosed in quotes or compound
double quotes.{p_end}
{synopt:{opt filestub(string)}}The stub name for the output file. {cmd:docx save} automatically adds a rolling number to
the file name and avoids overwriting old
files. The filestub needs to be enclosed in quotes or compound double quotes.{p_end}
{synopt:{opt sens:label(string)}}The path and name of a document that is saved with a sensitivity label, that needs to
be cloned into the new docx.{p_end}
{synopt:{opt rc}}Display the return information from the sensitivity label copying subcommand.{p_end}

{syntab:label options}
{synopt:{it:target}}The file to be labelled (or queried, without {opt from()}). Names with spaces must be in double
quotes.{p_end}
{synopt:{opt from(source)}}Labelled file whose sensitivity label is copied.{p_end}
{synopt:{opt sav:ing(newfile)}}Write the result to {it:newfile} instead of changing {it:target} in place.{p_end}
{synopt:{opt replace}}Allow {opt saving()} to overwrite an existing file.{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:docx} simplifies the generation of output files in docx format. On top of simplified commands and standardized text
format, it allows to add a table of contents that is updated automatically when calling {cmd:docx title} or
{cmd:docx subtitle}. Currently (in Stata 19.0), page numbers need to be defined manually, but the TOC is created by
default with internal links to each section of the
document. {cmd:docx} also allows to copy a sensitivity label from an existing docx file to the one created by Stata.

{pstd}
Text written by {cmd:docx} may contain SMCL markup, as in Stata
graphs: bold, italic, underline, superscript, subscript, Greek letters and other symbols. The markup is applied in the
document in memory.

{pstd}
Regardless of SMCL formatting, the file saved by {cmd:docx save} and by a plain {cmd:putdocx save} is the same, unless
a table of contents (TOC) is used. When a TOC is used, the document must be saved with {cmd:docx save}, to avoid
placemarkers around the title and subtitle texts and to ensure that the TOC links are correct (see
{help docx##toclinks:Links in the table of contents}; with option {opt nativelink}, {cmd:putdocx save} also works).

{pstd}
The sensitivity label is copied by {helpb docxlabel}, which is part of this package. It can be called as
{cmd:docx label}
or on its own as {cmd:docxlabel}, also for .docx files not created by {cmd:docx}.


{marker smcl}{...}
{title:SMCL markup}

{pstd}
The markup follows the SMCL of graph text (see {help graph_text}):

{p2colset 9 36 38 2}{...}
{p2col:Markup}Result in Word{p_end}
{p2line}
{p2col:{cmd:{c -(}bf:}{it:text}{cmd:{c )-}}}bold{p_end}
{p2col:{cmd:{c -(}it:}{it:text}{cmd:{c )-}}}italic{p_end}
{p2col:{cmd:{c -(}ul:}{it:text}{cmd:{c )-}}}underline{p_end}
{p2col:{cmd:{c -(}sup:}{it:text}{cmd:{c )-}}}superscript (also {cmd:{c -(}superscript:}{it:text}{cmd:{c )-}}){p_end}
{p2col:{cmd:{c -(}sub:}{it:text}{cmd:{c )-}}}subscript (also {cmd:{c -(}subscript:}{it:text}{cmd:{c )-}}){p_end}
{p2col:{cmd:{c -(}sf:}{it:text}{cmd:{c )-}}, {cmd:{c -(}rm:}{it:text}{cmd:{c )-}}}regular (not bold, italic or
underlined){p_end}
{p2col:{cmd:{c -(}bf{c )-}}, {cmd:{c -(}it{c )-}}, {cmd:{c -(}ul{c )-}}}toggle: bold, italic, underline from here
on{p_end}
{p2col:{cmd:{c -(}sup{c )-}}, {cmd:{c -(}sub{c )-}}}toggle: superscript, subscript from here on (also
{cmd:{c -(}superscript{c )-}}, {cmd:{c -(}subscript{c )-}}){p_end}
{p2col:{cmd:{c -(}sf{c )-}}, {cmd:{c -(}rm{c )-}}}toggle: regular (ends bold, italic or underline) from here on{p_end}
{p2col:{cmd:{c -(}reset{c )-}}}toggle: regular and normal script (ends bold, italic, underline, superscript and
subscript){p_end}
{p2col:{cmd:{c -(}c -({c )-}}, {cmd:{c -(}c )-{c )-}}}literal {cmd:{c -(}} and {cmd:{c )-}}{p_end}
{p2col:{cmd:{c -(}&}{it:name}{cmd:{c )-}}}symbol, for example {cmd:{c -(}&alpha{c )-}} (α), {cmd:{c -(}&Delta{c )-}}
(Δ), {cmd:{c -(}&ge{c )-}} (≥), {cmd:{c -(}&le{c )-}} (≤), {cmd:{c -(}&plusminus{c )-}}
(±), {cmd:{c -(}&chi{c )-}} (χ), {cmd:{c -(}&degree{c )-}} (°){p_end}
{p2line}
{p2colreset}{...}

{pstd}
All 148 symbol names listed in {help graph_text} are supported (Greek letters and mathematical and other symbols); they
are written as Unicode characters.

{pstd}
Rules:

{phang2}o{space 2}Directives nest, for example {cmd:HR{c -(}sub:{c -(}it:adj{c )-}{c )-}} or
{cmd:{c -(}bf:R{c -(}sup:2{c )-}{c )-}}. Superscript and subscript cannot be combined in Word; the innermost one is
used.{p_end}
{phang2}o{space 2}Directive names are case-sensitive: {cmd:{c -(}BF:}...{cmd:{c )-}} and {cmd:{c -(}BF{c )-}} stay
literal. A blank before the closing brace of a toggle is allowed ({cmd:{c -(}bf {c )-}}).{p_end}
{phang2}o{space 2}{it:Toggles} work as in Stata graphs: a toggle sets its attribute for all following text, up to the
end of the text or of the
enclosing span of the same attribute. Repeating a toggle does not switch it off. Bold, italic and underline are one
attribute (the face): {cmd:{c -(}it{c )-}} after {cmd:{c -(}bf{c )-}} gives italic, not bold italic, and
{cmd:{c -(}ul{c )-}} after {cmd:{c -(}bf{c )-}} gives underline only; use {cmd:{c -(}sf{c )-}} or
{cmd:{c -(}rm{c )-}} to return to regular. Superscript and subscript are the other attribute: {cmd:{c -(}sub{c )-}}
after {cmd:{c -(}sup{c )-}} gives subscript, and only {cmd:{c -(}reset{c )-}} returns to normal script. For
example, {cmd:{c -(}bf{c )-}HR{c -(}sf{c )-} = 0.82, R{c -(}sup{c )-}2{c -(}reset{c )-} = 0.31} gives a bold HR and a
superscript
2.{p_end}
{phang2}o{space 2}A span ({cmd:{c -(}bf:}...{cmd:{c )-}} etc.) restores at its end only its own attribute: in
{cmd:{c -(}bf:a {c -(}it{c )-}b{c )-} c}, c is regular; in {cmd:{c -(}sup:2 {c -(}bf{c )-}x{c )-} y}, y is bold and in
normal script.{p_end}
{phang2}o{space 2}Spans add to each other: {cmd:{c -(}bf:a {c -(}it:b{c )-}{c )-}} gives a bold italic b (graphs would
show b in italic only), {cmd:{c -(}bf{c )-}a {c -(}ul:b{c )-}} a bold underlined b, and {cmd:{c -(}sf:}...{cmd:{c )-}}
makes its text regular.{p_end}
{phang2}o{space 2}Graphs have no underline; {cmd:{c -(}ul{c )-}} follows the rules of {cmd:{c -(}bf{c )-}} and
{cmd:{c -(}it{c )-}}.{p_end}
{phang2}o{space 2}Not supported, kept as literal text with a
note: {cmd:{c -(}reset:}...{cmd:{c )-}}, {cmd:{c -(}txt{c )-}}, and the graph font tags
{cmd:{c -(}stSans{c )-}}, {cmd:{c -(}stSerif{c )-}}, {cmd:{c -(}stMono{c )-}}, {cmd:{c -(}stSymbol{c )-}} and
{cmd:{c -(}fontface} ...{cmd:{c )-}}; use the {opt font()} option instead.{p_end}
{phang2}o{space 2}Unknown directives and unbalanced braces are kept as literal text, and a note is displayed. Text is
never dropped.{p_end}
{phang2}o{space 2}Text without any recognised directive gives exactly the same output as {cmd:putdocx text} or
{cmd:putdocx table}.{p_end}
{phang2}o{space 2}{opt bold}, {opt italic}, {opt underline}[{cmd:()}] and {opt script()} given as options act as if the
whole text were enclosed in that markup: {cmd:docx text "R{c -(}sup:2{c )-}", bold} gives a bold R and a bold
superscript 2. Markup inside the text wins: with {cmd:script(sub)}, a {cmd:{c -(}sup:}...{cmd:{c )-}} part is still
superscript, and with {cmd:underline(double)}, a
{cmd:{c -(}ul:}...{cmd:{c )-}} part has a single underline. Option formatting cannot be switched off by markup: with
{opt bold}, {cmd:{c -(}it{c )-}x} gives a bold italic x and
{cmd:{c -(}ul{c )-}x} a bold underlined x, and {cmd:{c -(}sf{c )-}} or {cmd:{c -(}reset{c )-}} leave the text
bold.{p_end}
{phang2}o{space 2}A numeric expression, or a string expression with {opt nformat()}, is passed to {cmd:putdocx}
unchanged.{p_end}
{phang2}o{space 2}Text may contain double quotes, backticks, {cmd:$} and Unicode characters; give such text as an
expression, for example a string scalar: after {cmd:scalar q = `"He said "hi""'}, type {cmd:docx text (q)}. Text in
compound double quotes, {cmd:docx text `"He said "hi""'}, also works.{p_end}

{pstd}
Where markup is applied:

{phang2}o{space 2}{cmd:docx text}, and the {opt text()} of {cmd:maintitle}, {cmd:author}, {cmd:title} and
{cmd:subtitle}, including their lines in the table of contents.{p_end}
{phang2}o{space 2}{cmd:docx table} {it:tablename}{cmd:(}{it:i}{cmd:,}{it:j}{cmd:)} {cmd:=} ...: the cell text.{p_end}
{phang2}o{space 2}{cmd:docx table} {it:tablename} {cmd:=} {cmd:data()}, {cmd:matrix()}, {cmd:etable} or
{cmd:mata()}, and {cmd:docx collect}: right after {cmd:putdocx} has created the table, {cmd:docx} finds the cells whose
text has markup and rewrites them. Cells without markup are not changed. Not done for
{cmd:= (}{it:r}{cmd:,}{it:c}{cmd:)} (empty table) and for tables with
{opt memtable}, {opt toheader()} or {opt tofooter()}.{p_end}

{pstd}
Markup is not applied in text written by {cmd:putdocx} commands directly
({cmd:putdocx text}, {cmd:putdocx table}, {cmd:putdocx collect}), nor in {cmd:putdocx textblock} ({cmd:docx textblock}
is passed to {cmd:putdocx textblock} unchanged, and the textblock
has to be ended by {cmd:putdocx textblock end}, not by {cmd:docx textblock end}).


{marker limits}{...}
{title:Limitations}

{phang2}o{space 2}{it:Tables filled by putdocx}
({cmd:data()}, {cmd:matrix()}, {cmd:etable}, {cmd:mata()}, {cmd:docx collect}): only cells holding one paragraph of
plain text are rewritten; cells with several paragraphs, line breaks, tabs, fields
or other content are left as they are, and a note lists them. A rewritten cell keeps its cell properties
(borders, vertical alignment, cell shading, merged cells), its horizontal
alignment, and the font, size, colour, bold, italic, underline and run shading of its first run. Other paragraph
formatting of the cell (spacing, indentation) is reset to the {cmd:putdocx} default.{p_end}
{phang2}o{space 2}{cmd:docx table} and {cmd:docx collect} save a temporary copy of the document in {cmd:c(tmpdir)} and
read it back, so they take longer than the {cmd:putdocx} commands for large documents.{p_end}
{phang2}o{space 2}{it:Links in cells}: {cmd:putdocx} drops the run formatting of linked text in table cells. In TOC
lines and in cells with {opt bookmarklink()} or {opt hyperlink()}, only the parts of the text without markup
formatting are clickable; the formatted parts keep their format. If the whole text is formatted, the link is kept and
the formatting is lost. TOC lines are not affected unless option {opt nativelink} is used; see
{help docx##toclinks:Links in the table of contents}.{p_end}
{phang2}o{space 2}A later {cmd:putdocx table} {it:tablename}{cmd:(}{it:i}{cmd:,}{it:j}{cmd:) =} ... writes its text as
it is; use {cmd:docx table} for cells that contain markup.{p_end}
{phang2}o{space 2}{cmd:docx table} {it:tablename} {cmd:= etable} (as {cmd:putdocx table = etable}) needs the estimation
results displayed immediately before: any {cmd:putdocx} or {cmd:docx} command in between gives error 111. Replay the
estimation command (for example
{cmd:regress} without arguments) just before it.{p_end}
{phang2}o{space 2}Line breaks: as in {cmd:putdocx}, {cmd:char(10)} in text is written as it is, and Word shows a
space. Use {opt linebreak} to start a new line. A directive cannot span a line break or a cell boundary.{p_end}
{phang2}o{space 2}A variable label with {cmd:char(10)} makes {cmd:putdocx collect} fail (error 132); this is a
{cmd:putdocx} limitation.{p_end}


{marker example}{...}
{title:Examples}

{pstd}Report skeleton{p_end}

{phang}{cmd:. docx open}{p_end}
{phang}{cmd:. docx paragraph}{p_end}
{phang}{cmd:. docx emptylines, lines(14)}{p_end}
{phang}{cmd:. docx maintitle, text(This is the main title)}{p_end}
{phang}{cmd:. docx date}{p_end}
{phang}{cmd:. docx author, text(This is the author's name)}{p_end}
{phang}{cmd:. docx pagebreak}{p_end}
{phang}{cmd:. docx starttoc}{p_end}
{phang}{cmd:. docx pagebreak}{p_end}
{phang}{cmd:. docx title, text(1 Caption number one) toc}{p_end}
{phang}{cmd:. docx subtitle, text(1.1 First subsection) toc}{p_end}
{phang}{cmd:. putdocx textblock begin, indent(left,0.5)}{p_end}
{phang}{cmd:.} {it:Text to be added to the paragraph...}{p_end}
{phang}{cmd:. putdocx textblock end}{p_end}
{phang}{cmd:. docx subtitle, text(1.2 Second subsection) toc}{p_end}
{phang}{cmd:. docx save, path("C:/Project1/Results") filestub("output")}{p_end}

{pstd}SMCL markup{p_end}

{phang}{cmd:. docx title, text(2 Effect of {c -(}it:x{c )-} on {c -(}&beta{c )-}{c -(}sub:2{c )-}) toc}{p_end}

{pstd}Fonts{p_end}

{phang}{cmd:. docx open, font("Calibri", 11)}{p_end}
{phang}{cmd:. docx starttoc, font("Cambria") headsize(12) rowsize(10)}{p_end}
{phang}{cmd:. docx maintitle, text(Annual report) font("Cambria", 28) bold noitalic}{p_end}
{phang}{cmd:. docx title, text(1 Results) toc font("Cambria", 14, darkblue)}{p_end}
{phang}{cmd:. docx subtitle, text(1.1 Survival) toc nobold italic}{p_end}
{phang}{cmd:. docx title, text(2 Methods) toc style(Heading1)}{p_end}
{phang}{cmd:. docx subtitle, text({c -(}bf:2.1 Data{c )-}) toc style(Heading2) italic}{p_end}
{phang}{cmd:. docx paragraph, style(Heading3)}{p_end}
{phang}{cmd:. docx paragraph}{p_end}
{phang}{cmd:. docx text "Adjusted {c -(}bf:HR{c )-}{c -(}sub:adj{c )-} = 0.82, R{c -(}sup:2{c )-} = 0.31, {c -(}it:P{c )-} {c -(}&lt{c )-} 0.001"}{p_end}
{phang}{cmd:. docx text (" (n {c -(}&ge{c )-} " + string(_N) + ")"), linebreak}{p_end}
{phang}{cmd:. docx table t = (2,2), border(all)}{p_end}
{phang}{cmd:. docx table t(1,1) = "{c -(}&chi{c )-}{c -(}sup:2{c )-}", bold halign(center)}{p_end}
{phang}{cmd:. docx table t(1,2) = "{c -(}it{c )-}P{c -(}sf{c )-} for trend"}{p_end}

{pstd}Markup in variable labels, applied in an {cmd:etable} table{p_end}

{phang}{cmd:. sysuse auto, clear}{p_end}
{phang}{cmd:. label variable weight "Weight ({c -(}it:lb{c )-})"}{p_end}
{phang}{cmd:. label variable mpg "Mileage{c -(}sup:2{c )-}"}{p_end}
{phang}{cmd:. regress price weight mpg}{p_end}
{phang}{cmd:. etable}{p_end}
{phang}{cmd:. docx collect}{p_end}

{pstd}Whole TOC lines as links, also with markup and in Stata 16 and 17 (set by {cmd:docx save}){p_end}

{phang}{cmd:. docx title, text(3 Effect of {c -(}it:x{c )-}) toc}{p_end}
{phang}{cmd:. docx subtitle, text(3.1 Results for {c -(}&beta{c )-}{c -(}sub:1{c )-}) toc}{p_end}
{phang}{cmd:. docx save "C:/Project1/Results/report.docx", replace}{p_end}

{pstd}Saving{p_end}

{phang}{cmd:. docx save "C:/Project1/Results/report.docx", replace senslabel("H:/templates/labelled.docx")}{p_end}
{phang}{cmd:. docx label "C:/Project1/Results/output1.docx", from("H:/templates/labelled.docx")}{p_end}
{phang}{cmd:. docx label "C:/Project1/Results/output1.docx"}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}{cmd:docx save} stores {cmd:r(fname)}, the full name of the saved file, and, when the document has
table-of-contents placemarkers, {cmd:r(toc_bookmarks)} and {cmd:r(toc_links)}, the number of bookmarks set and of TOC
lines linked. {cmd:docx checkpoint} stores the same two scalars when it sets
links in its copy.{p_end}

{pstd}{cmd:docx tableshader} stores {cmd:r(tablename)}, {cmd:r(title)} and {cmd:r(notes)} (yes/no), and the scalar
{cmd:r(header_rows)}.{p_end}

{pstd}{cmd:docx label} stores the results of {helpb docxlabel}.{p_end}


{title:AI disclosure}

{pstd}
This command was developed with substantial help from Claude AI Opus 5.5, with human supervision and thorough
testing.
{p_end}


{marker toclinks}{...}
{title:Links in the table of contents}

{pstd}
By default (since version 1.5.0), every table-of-contents line written by {cmd:docx title} or {cmd:docx subtitle}
with {opt toc} becomes one link to its title (a Word HYPERLINK field), blanks and formatted parts included, in every
Stata version. The link cannot be made by {cmd:putdocx}, so {cmd:docx} writes two visible
placemarkers, {cmd:@@DOCXBM}{it:#}{cmd:@@} at the start of the title and {cmd:@@DOCXLK}{it:#}{cmd:@@} at the end of the
TOC line, and {cmd:docx save} turns them into the bookmark and the link in the saved file. {cmd:docx checkpoint} does
the same
in its copy; the open document keeps the placemarkers until {cmd:docx save}.
{p_end}

{pstd}
{bf:Save such a document with} {cmd:docx save}. Saved with {cmd:putdocx save}, the file contains the placemarkers as
text and those TOC lines have no links. {cmd:docx save} sets the links with Stata's {helpb unzipfile} and
{helpb zipfile}, in every Stata version; if this fails, {cmd:docx save} stops with an error after saving, and
the file keeps the placemarkers.
{p_end}

{pstd}
With option {opt nativelink}, the line is linked with {cmd:putdocx}'s own bookmarks instead, without placemarkers, so
{cmd:putdocx save} works: this needs Stata 18 or later (in Stata 16 and 17 the line has no link), and only the
parts of the line without markup formatting are clickable; if the whole line is formatted, every part is clickable
but loses its formatting, and each part is a separate link (Word marks only the clicked part as visited). Titles
with and without {opt nativelink} can be mixed in one document.
{p_end}

{pstd}
{cmd:docx save} unpacks the saved file into a temporary folder, rewrites {cmd:word/document.xml}, packs the file
again and stores
{cmd:r(toc_bookmarks)} and {cmd:r(toc_links)}, the number of bookmarks set and of TOC lines linked.
{p_end}


{marker compat}{...}
{title:Requirements and compatibility}

{pstd}
{cmd:docx} requires Stata 16 or later. The default solution for the table of contents links to the titles should
work in every Stata version. The alternative, using {help docx##toclinks:nativelink}, has a simpler code but
requires Stata 18.0 or higher. {cmd:docx collect} and {cmd:etable} tables need Stata 17 ({cmd:docx collect} stops
with error 199 in Stata 16). TOC links and sensitivity labels are set by unpacking the saved file with
{helpb unzipfile} and packing it again with {helpb zipfile}.
{p_end}

{pstd}
{bf:So far, docx has been tested on Stata 19 and Stata 16.1 (Windows) only.} {cmd:docx} also uses two
undocumented parts of {cmd:putdocx}: its document handle (global {cmd:ST__DOCX_ID}, in {cmd:docx checkpoint})
and the Mata function {cmd:_docx_table_get_info()} (in the header-row detection of {cmd:docx tableshader} and when it
applies SMCL markup in tables). {cmd:docx} checks for both and stops
with a clear message if they are missing; markup in tables filled by {cmd:putdocx} is then left as it is, with a
note. They may also work differently in older versions. If you use Stata 16.0 to 18.x, please run the
compatibility test and report the result, so that the minimum version can be set as low as it really works. The test
is included in the package:
{p_end}

{phang}{cmd:. cd "}{it:an empty folder}{cmd:"}{p_end}
{phang}{cmd:. net get docx, from("https://raw.githubusercontent.com/szabobarnaKI/docx/main/")}{p_end}
{phang}{cmd:. do docx_compat_test.do}{p_end}

{pstd}
It writes {cmd:docx_compat_test.log} and a sample report {cmd:docx_compat_test.docx} in the current folder. Please
attach the log, and say whether the sample report opens in Word without an error message, in the {cmd:docx} thread
on Statalist or in an issue at {browse "https://github.com/szabobarnaKI/docx/issues"}. Reports that everything passed
are just as useful.
{p_end}


{marker author}{...}
{title:Author}

{pstd}
Barna Szabó-Söderberg{break}
{it:Karolinska Institutet}{break}
Source and issues: {browse "https://github.com/szabobarnaKI/docx"}
{p_end}
