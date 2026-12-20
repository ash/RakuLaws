# Laws behind roast/S05-mass/stdrules.t, charsets.t, recursive.t, properties-block.t, properties-general.t and the patterns of rx.t
# that are no patterns: the cases of those files themselves, with what they ask.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @rules = (/^<.alpha>$/, "A", True), (/^<!alpha>.$/, "A", False), (/^<.alpha>$/, "\x07", False), (/^<!alpha>.$/, "\x07", True), (/^<.space>$/, "\x[9]", True), (/^<!space>.$/, "\x[9]", False), (/^<.space>$/, "(", False), (/^<!space>.$/, "(", True), (/^<.digit>$/, "0", True), (/^<!digit>.$/, "0", False), 
    (/^<.digit>$/, "\x[C]", False), (/^<!digit>.$/, "\x[C]", True), (/^<.alnum>$/, "n", True), (/^<!alnum>.$/, "n", False), (/^<.alnum>$/, '{', False), (/^<!alnum>.$/, '{', True), (/^<.blank>$/, "\x[9]", True), (/^<!blank>.$/, "\x[9]", False), (/^<.blank>$/, "&", False), (/^<!blank>.$/, "&", True), 
    (/^<.cntrl>$/, "\x[7F]", True), (/^<!cntrl>.$/, "\x[7F]", False), (/^<.cntrl>$/, "=", False), (/^<!cntrl>.$/, "=", True), (/^<.graph>$/, "V", True), (/^<!graph>.$/, "V", False), (/^<.lower>$/, "a", True), (/^<!lower>.$/, "a", False), (/^<.lower>$/, "\x[1E]", False), (/^<!lower>.$/, "\x[1E]", True), 
    (/^<.punct>$/, "F", False), (/^<!punct>.$/, "F", True), (/^<.upper>$/, "A", True), (/^<!upper>.$/, "A", False), (/^<.upper>$/, "\x[5F]", False), (/^<!upper>.$/, "\x[5F]", True), (/^<.xdigit>$/, "0", True), (/^<!xdigit>.$/, "0", False), (/^<.xdigit>$/, "}", False), (/^<!xdigit>.$/, "}", True);
law 'a class called as a rule, or looked for ahead, in a character that has it and in one that has not', @rules, -> $r, $s, $want { alike(so($s ~~ $r), $want) };

my @sets = (/^<-alpha>$/, "A", False), (/^<-alpha>$/, "\x07", True), (/^<+alpha>$/, "A", True), (/^<+alpha>$/, "\x07", False), (/<+alpha>/, "\x07A", True), (/^<-space>$/, "\x[9]", False), (/^<-space>$/, "(", True), (/^<+space>$/, "\x[9]", True), (/^<+space>$/, "(", False), (/<+space>/, "(\x[9]", True), 
    (/^<-digit>$/, "0", False), (/^<-digit>$/, "\x[C]", True), (/^<+digit>$/, "0", True), (/^<+digit>$/, "\x[C]", False), (/<+digit>/, "\x[C]0", True), (/^<-alnum>$/, "n", False), (/^<-alnum>$/, '{', True), (/^<+alnum>$/, "n", True), (/^<+alnum>$/, '{', False), (/<+alnum>/, '{n', True), 
    (/^<-blank>$/, "\x[9]", False), (/^<-blank>$/, "&", True), (/^<+blank>$/, "\x[9]", True), (/^<+blank>$/, "&", False), (/<+blank>/, "&\x[9]", True), (/^<-cntrl>$/, "\x[7F]", False), (/^<-cntrl>$/, "=", True), (/^<+cntrl>$/, "\x[7F]", True), (/^<+cntrl>$/, "=", False), (/<+cntrl>/, "=\x[7F]", True), 
    (/^<-graph>$/, "V", False), (/^<+graph>$/, "V", True), (/<+graph>/, "\x[7F]V", True), (/^<-lower>$/, "a", False), (/^<-lower>$/, "\x[1E]", True), (/^<+lower>$/, "a", True), (/^<+lower>$/, "\x[1E]", False), (/<+lower>/, "\x[1E]a", True), (/^<-punct>$/, "F", True), (/^<+punct>$/, "F", False), 
    (/^<-upper>$/, "A", False), (/^<-upper>$/, "\x[5F]", True), (/^<+upper>$/, "A", True), (/^<+upper>$/, "\x[5F]", False), (/<+upper>/, "\x[5F]A", True), (/^<-xdigit>$/, "0", False), (/^<-xdigit>$/, "}", True), (/^<+xdigit>$/, "0", True), (/^<+xdigit>$/, "}", False), (/<+xdigit>/, "}0", True), 
    (/^<+[A]+alpha>$/, "A", True), (/^<+[A]-alpha>$/, "A", False), (/^<+[A]+space>$/, "\x[9]", True), (/^<+[A]-space>$/, "\x[9]", False), (/^<+[A]+digit>$/, "0", True), (/^<+[A]-digit>$/, "0", False), (/^<+[A]+alnum>$/, "n", True), (/^<+[A]-alnum>$/, "n", False), (/^<+[A]+blank>$/, "\x[9]", True), 
    (/^<+[A]-blank>$/, "\x[9]", False), (/^<+[A]+cntrl>$/, "\x[7F]", True), (/^<+[A]-cntrl>$/, "\x[7F]", False), (/^<+[A]+graph>$/, "V", True), (/^<+[A]-graph>$/, "V", False), (/^<+[A]+lower>$/, "a", True), (/^<+[A]-lower>$/, "a", False), (/^<+[A]-print>$/, "M", False), (/^<+[A]-punct>$/, "[", False), 
    (/^<+[A]+upper>$/, "A", True), (/^<+[A]-upper>$/, "A", False), (/^<+[A]+xdigit>$/, "0", True), (/^<+[A]-xdigit>$/, "0", False);
law 'a class added, taken away and turned round in angle brackets, in a character that has it and in one that has not', @sets, -> $r, $s, $want { alike(so($s ~~ $r), $want) };

my @others = (/^ <ident> $/, "abc1_2", True), (/^ <.ident> $/, "abc1_2", True), (/^ <.ident> $/, "7abc1_2", False), (/^ <.ws> $/, "\t \n\t", True), (/^ <.ws> $/, "7abc1_2", False), (/^ (\h+) $/, " \t\t \t", True), (/^ (\h+) $/, " \t\n ", False), (/^ (\v+) $/, "\n\n", True), (/a <!>/, 'abc', False), 
    (/<!>/, '', False), (/a <[]>/, 'abc', False), (/<[]>/, '', False), (/^<at(0)>/, 'abc', True), (/^<at(1)>/, 'abc', False), (/<at(1)>/, 'abc', True), (/^a <?same>/, 'aac', True), (/<?same>/, 'abb', True);
law '<ident>, <ws>, \h, \v, <!>, <at( )> and <same>', @others, -> $r, $s, $want { alike(so($s ~~ $r), $want) };

my @properties = (/^<:InArrows>$/, "\c[LEFTWARDS ARROW]", True), (/^<:!InArrows>$/, "\c[LEFTWARDS ARROW]", False), (/^<-:InArrows>$/, "\c[LEFTWARDS ARROW]", False), (/^<:InArrows>$/, "\x[C401]", False), (/^<:!InArrows>$/, "\x[C401]", True), (/^<-:InArrows>$/, "\x[C401]", True), 
    (/<:InArrows>/, "\x[C401]\c[LEFTWARDS ARROW]", True), (/^<:InBasicLatin>$/, "\c[NULL]", True), (/^<:!InBasicLatin>$/, "\c[NULL]", False), (/^<-:InBasicLatin>$/, "\c[NULL]", False), (/^<:InBasicLatin>$/, "\x[46EA]", False), (/^<:!InBasicLatin>$/, "\x[46EA]", True), 
    (/^<-:InBasicLatin>$/, "\x[46EA]", True), (/<:InBasicLatin>/, "\x[46EA]\c[NULL]", True), (/^<:InCyrillic>$/, "\c[CYRILLIC CAPITAL LETTER IE WITH GRAVE]", True), (/^<:!InCyrillic>$/, "\c[CYRILLIC CAPITAL LETTER IE WITH GRAVE]", False), 
    (/^<-:InCyrillic>$/, "\c[CYRILLIC CAPITAL LETTER IE WITH GRAVE]", False), (/^<:InCyrillic>$/, "\x[51B2]", False), (/^<:!InCyrillic>$/, "\x[51B2]", True), (/^<-:InCyrillic>$/, "\x[51B2]", True), (/<:InCyrillic>/, "\x[51B2]\c[CYRILLIC CAPITAL LETTER IE WITH GRAVE]", True), 
    (/^<:InHebrew>$/, "\x[0777]", False), (/^<:!InHebrew>$/, "\x[0777]", True), (/^<-:InHebrew>$/, "\x[0777]", True), (/^<:InHiragana>$/, "\x[AC7C]", False), (/^<:!InHiragana>$/, "\x[AC7C]", True), (/^<-:InHiragana>$/, "\x[AC7C]", True), (/^<:InThai>$/, "\x[9395]", False), 
    (/^<:!InThai>$/, "\x[9395]", True), (/^<-:InThai>$/, "\x[9395]", True), (/^<:L>$/, "\x[FFFE]", False), (/^<:C>$/, "\x[FFFE]", True), (/<:C>/, "\x[6A3F]\x[FFFE]", True);
law 'a property of a block or a category, as it is and turned round', @properties, -> $r, $s, $want { alike(so($s ~~ $r), $want) };

my @no-patterns = ('/<-[d..b]>/', Exception), ('"foo" ~~ /<[d..b]>? foo/', Exception), ('/a[b}/', Exception), ('/b|/', X::Syntax::Regex::NullRegex), ('/|/', X::Syntax::Regex::NullRegex),
    ('/b&/', X::Syntax::Regex::NullRegex), ('/&/', X::Syntax::Regex::NullRegex), ('/a &| b/', X::Syntax::Regex::NullRegex), ('/\x[/', Exception), ('/\X[/', Exception),
    ('/\Aabc/', X::Obsolete), ('/abc\Z/', X::Obsolete), ('/abc\z/', X::Obsolete), ('/\pabc/', Exception), ('/\p{InConsonant}/', Exception),
    ('/* abc/', X::Syntax::Regex::SolitaryQuantifier), ('/  * abc/', X::Syntax::Regex::SolitaryQuantifier), ('/+ abc/', X::Syntax::Regex::SolitaryQuantifier), ('/  + abc/', X::Syntax::Regex::SolitaryQuantifier), ('/[a|+]/', X::Syntax::Regex::SolitaryQuantifier),
    ('/[a| +]/', X::Syntax::Regex::SolitaryQuantifier), ('/? abc/', X::Syntax::Regex::SolitaryQuantifier), ('/  ? abc/', X::Syntax::Regex::SolitaryQuantifier), ('//', X::Syntax::Regex::NullRegex), ('/  /', X::Syntax::Regex::NullRegex);
law 'these are no patterns, and say why', @no-patterns, -> $code, $type { throws-a({ EVAL $code }, $type) };
law 'a bracket or a block that is never closed is a group of troubles', (' /<[\]>/ ', '/{{/', '/ a \{\{ {{ /'), -> $code { my $e; { EVAL $code; CATCH { default { $e = $_ } } }; $e ~~ X::Comp::Group };
law 'and these are, though they look like that', ('/&b/', '/|b/', '/a || b/', '/<[b..d]>/', '/<[\\]]>/', '/[a|b+]/', '/ a \\* /'), -> $code { (EVAL $code) ~~ Regex };

# What the first of these rules takes: nothing unless there is an end to reach.
my regex first-empty { <?> || x <&first-empty> }
my regex longest { <?> | <&longest> x }
my sub seen($m) { $m ?? (~$m, $m.from, $m.to) !! 'no match' }
law 'a pattern that calls itself takes the empty string first, and more to reach the end', (0 .. 6).list, -> $n { my $s = 'x' x $n;
    ('from the first way' => alike(seen($s ~~ / <&first-empty> /), ('', 0, 0)), 'to the end' => alike(seen($s ~~ / <&first-empty>$ /), ($s, 0, $n))) };
law 'a pattern that begins by calling itself still reaches the end', (1 .. 4).list, -> $n { my $s = 'x' x $n; alike(seen($s ~~ / <&longest>$ /), ($s, 0, $n)) };

# What is left in $/ after a match.
law '<ident> is kept under its name, <.ident> and <.ws> are not', ('abc1_2', 'x', '_9', 'é2'), -> $s {
    my @seen; $s ~~ m/^ <ident> $/; @seen.push: ~($<ident> // 'none'); $s ~~ m/^ <.ident> $/; @seen.push: $<ident>.defined, ~$/; ("\t \n\t" ~~ m/^ <.ws> $/); @seen.push: $<ws>.defined, ~$/;
    alike(@seen.List, ($s, False, $s, False, "\t \n\t")) };
law '\h+ and \v+ take all the white space that is of their kind', ((" \t\t \t", 'h'), ("\t", 'h'), ("\x[A0] ", 'h'), ("\n\n", 'v'), ("\x[B]\x[C]", 'v'), (" \t\n ", 'no'), ("\n \n", 'no')), -> $s, $kind {
    ('\h' => alike(($s ~~ m/^ (\h+) $/) ?? (~$/, ~$0) !! 'no match', $kind eq 'h' ?? ($s, $s) !! 'no match'),
     '\v' => alike(($s ~~ m/^ (\v+) $/) ?? (~$/, ~$0) !! 'no match', $kind eq 'v' ?? ($s, $s) !! 'no match')) };

# The identifiers among the first 256 characters, one after the other: a digit can not begin one, a letter that follows goes on.
my $latin = [~] chr(0) .. chr(0xFF);
my @letters = flat 65 .. 90, 95, 97 .. 122, 0xAA, 0xB5, 0xBA, 0xC0 .. 0xD6, 0xD8 .. 0xF6, 0xF8 .. 0xFF;
my sub runs(@codes) { my @runs; for @codes { if @runs && @runs[*-1][*-1] == $_ - 1 { @runs[*-1].push($_) } else { @runs.push([$_,]) } }; @runs.map({ .map(*.chr).join }).List }
law 'the identifiers in the first 256 characters are their runs of letters', (0, 65, 91, 100, 0xAA, 0xC1, 0xF0), -> $from {
    alike($latin.substr($from).comb(/<ident>/).map(~*).List, runs(@letters.grep(* >= $from))) };
law 'and so the line is this one', ($latin,), { same-str(.comb(/<ident>/).join(' '), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ _ abcdefghijklmnopqrstuvwxyz ª µ º ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖ ØÙÚÛÜÝÞßàáâãäåæçèéêëìíîïðñòóôõö øùúûüýþÿ') };

# A pattern asked by .ACCEPTS leaves its match in $/ if it can; a $/ bound to a value it can not change is no reason to die.
law 'a pattern asked by .ACCEPTS takes a $/ that can not be set', (42, 'x', (1, 2)), -> $v { my $m; my $died = False;
    { $/ := $v; $m = /./.ACCEPTS('abc'); CATCH { default { $died = .^name } } }; ('lives' => alike($died, False), 'matches' => alike(~($m // 'none'), 'a')) };

done-laws;
