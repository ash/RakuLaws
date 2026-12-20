# Laws behind roast/S05-metasyntax/charset.t: classes as assertions, the ends of ranges, and classes under :i and :m.
# What a class holds is computed with sets from what was written into it; charset.raku has the laws of the classes themselves.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @chars = flat <a b c d e x y z A B _ - . 0 1 9>, ' ', "\t", "\n", 'é', '日';
# Patterns from their sources, compiled together; if that fails, one by one, and one that is refused dies where it is used.
sub compiled(@sources) {
    (try { (EVAL 'no worries; [' ~ @sources.map({ "rx/ $_ /, " }).join ~ ']').List }) //
        @sources.map(-> $s { (try { EVAL "no worries; rx/ $s /" }) // rx/ { die 'this pattern was refused' } / }).List
}
sub text($m) { $m ?? ~$m !! Nil }

# Parts of a class, with what each holds of @chars.
my @parts = ('[a]', 'a'), ('[a..d]', 'abcd'), ('[b]', 'b'), ('[x y z]', 'xyz'), ('[a 1]', 'a1'), ('[]', ''), ('[\s a]', " \t\na"), ('[a \s]', " \t\na"), ('[\s b]', " \t\nb"),
    ('[\w]', @chars.grep({ $_ ne '-' | '.' | ' ' | "\t" | "\n" }).join), ('[\d _]', '019_'), ('[\S]', @chars.grep({ $_ ne ' ' | "\t" | "\n" }).join), ('[\N a]', @chars.grep(* ne "\n").join), ('digit', '019'),
    ('alpha', <a b c d e x y z A B _ é 日>.join), ('[. _ \-]', '._-');
my @sums = (|(([0, '-', 2],), ([0, '+', 11],), ([0, '-', 5],), ([0, '-', 8],), ([9, '-', 10],), ([4, '-', 13],), ([5, '+', 0],), ([0, '+', 5],)).map({ .[0] }),
    |(^40).map({ [ rnd(+@parts), one-of(('+', '-')), rnd(+@parts) ] }).eager, |(^20).map({ [ rnd(+@parts), one-of(('+', '-')), rnd(+@parts), one-of(('+', '-')), rnd(+@parts) ] }).eager).map(-> @s {
        my $set = @parts[@s[0]][1].comb.Set; my $source = @parts[@s[0]][0];
        for @s.skip(1) -> $sign, $n { $source ~= " $sign @parts[$n][0]"; $set = $sign eq '+' ?? $set (|) @parts[$n][1].comb.Set !! $set (-) @parts[$n][1].comb.Set }
        ($source, $set.keys.sort.join) }).eager;
my @written = |@parts.map({ (.[0], .[1].comb.sort.join) }), |@sums;
sub named($source) { $source.starts-with('[') ?? $source !! "+$source" }
my @rx = compiled(@written.map({ my $s = .[0]; |("<{ named($s) }>", "^ <?{ named($s) }> .", "^ <!{ named($s) }> .", "^ <?{ named($s) }>", "^ . <!{ named($s) }> \$", "^ . <?{ named($s) }>") }));
law 'a look at a sum, a difference or an empty class holds where the class does, and takes nothing', (^@written).map({ ($_, @written[$_][0]) }).eager, -> $n, $source { my $in = @written[$n][1]; my @r = @rx[6 * $n .. 6 * $n + 5]; my $not = @chars.grep({ !$in.contains($_) }).sort.join;
    my sub holds($r) { @chars.grep({ .match($r) }).sort.join }; my @two = @chars.map(* ~ 'x');
    ('< >' => same-str(holds(@r[0]), $in), '<? > .' => same-str(holds(@r[1]), $in), '<! > .' => same-str(holds(@r[2]), $not), 'one character' => @two.map({ (.match(@r[1]) // '').chars | (.match(@r[2]) // '').chars }).all.so && @two.map({ .match(@r[1]) // .match(@r[2]) }).map(*.chars).all == 1,
     'nothing taken' => so($in eq '' || $in.substr(0, 1).match(@r[3]).chars == 0), 'the end' => equal(@chars.grep({ .match(@r[4]) }).elems, +@chars) && !@chars.first({ .match(@r[5]) }).defined) };

my @any = flat <a b c A B C z Z 1 é É>, ' ';
my @folded = ('[\s a]', ' a'), ('[a..c]', 'abc'), ('[A..C]', 'abc'), ('[a..c] - [b]', 'ac'), ('[a..c] - [B]', 'ac'), ('[é 1]', 'é1'), ('[É]', 'é');
my @folded-rx = compiled(@folded.map({ |(":i <?$_[0]> .", ":i <!$_[0]> .", ":i [x | <?$_[0]> .]") }));
law 'under :i a look at a class holds for either case', (^@folded).map({ ($_, @folded[$_][0]) }).eager, -> $n, $source { my $in = @folded[$n][1]; my ($yes, $no, $or) = @folded-rx[3 * $n .. 3 * $n + 2];
    ('<? >' => alike(@any.grep({ .match($yes) }).List, @any.grep({ $in.contains(.lc) }).List), '<! >' => alike(@any.grep({ .match($no) }).List, @any.grep({ !$in.contains(.lc) }).List), 'in an alternative' => alike(@any.grep({ .match($or) }).List, @any.grep({ $in.contains(.lc) }).List)) };

# Such a look as part of something larger.
my @strings = (|('xyz', 'xyz a', 'aaa', 'ab', 'aab', '', 'a a', ' a'), |(^80).map({ (^(1 + rnd(7))).map({ ('a', 'b', 'x', ' ', 'a')[rnd(5)] }).join })).eager;
sub run-of($s, $in) { $s.comb.first({ so($in.contains($_)) != True }, :k) // $s.chars }
law 'a look at a class repeated with what it looks at', @strings, -> $s { my $none = $s.comb.first({ ' a'.contains($_) }, :k) // $s.chars; my $some = run-of($s, ' a');
    ('[<![ ]> .]+' => alike(text($s ~~ / ^ [<![\s a]> .]+ /), $none ?? $s.substr(0, $none) !! Nil), '** 2' => alike(text($s ~~ / ^ [<![\s a]> .] ** 2 /), $none >= 2 ?? $s.substr(0, 2) !! Nil),
     '[<?[ ]> .]+' => alike(text($s ~~ / ^ [<?[\s a]> .]+ /), $some ?? $s.substr(0, $some) !! Nil), 'gives back whole turns' => do { my $last = $s.substr(0, $some).rindex('a') // 0; my $m = $s ~~ / ^ [<?[\s a]> (.)]+ a /; $last ?? $m && equal($m[0].elems, $last) !! !$m }) };
law 'when what follows a look at a class fails, the next alternative is tried', @strings, -> $s { my $at = $s.index('a');
    ('|' => alike(text($s ~~ / ^ [<?[\s a]> b | a] /), $s.starts-with('a') ?? 'a' !! Nil), '||' => alike(text($s ~~ / [<?[\s a]> b || a] /), $at.defined ?? 'a' !! Nil),
     '<! > .' => alike(text($s ~~ / ^ a [<![\s a]> . | a] /), $s ~~ /^ a ./ && $s.substr(1, 1) ne ' ' ?? $s.substr(0, 2) !! Nil), 'captured' => ($s ~~ / ^ (<?[\s a]>) (.) /) ?? so(~$0 eq '' && ~$1 eq $s.substr(0, 1) && ' a'.contains(~$1)) !! !($s ~~ / ^ <[\s a]> /)) };
my grammar Turns { token TOP { [<?[\s a]> .]+ } }
my grammar Two { token TOP { <a> | <b> }; token a { <?[a] - [b]> . b }; token b { . bb } }
law 'a look at a class counts for nothing in the length of an alternative, and the next one is tried when it fails', @strings, -> $s {
    my $ab = $s.starts-with('ab'); my $bb = $s.chars > 2 && $s.substr(1, 2) eq 'bb'; my $m = $s ~~ / ^ [ $<x>=[<?[a] - [b]> . b] | $<y>=[. bb] ] /; my $g = Two.subparse($s);
    ('in one pattern' => $bb ?? so($m<y>) && equal($m.chars, 3) !! $ab ?? so($m<x>) && equal($m.chars, 2) !! !$m, 'in tokens' => $bb ?? so($g<b>) && equal($g.chars, 3) !! $ab ?? so($g<a>) && equal($g.chars, 2) !! !$g,
     'one against two' => $s.chars < 2 || ($s ~~ / ^ [ $<x>=[<?[\s a]> .] | $<y>=[..] ] /)<y>.defined, 'a token of turns' => alike(so(Turns.parse($s)), so($s.chars && run-of($s, ' a') == $s.chars))) };
law 'a line end of two codes is one character to a look ahead', ("\r\n", "\n", "\r"), -> $end { my $m = ($end ~ 'a') ~~ / <?[\n \r]> . a /; ('all of it' => $m && same-str(~$m, $end ~ 'a'), 'quoted' => $end ne "\r\n" || same-str(~("\r\na" ~~ / <?[\n]>"\r\na" /), "\r\na")) };
law '<?name> looks for a character of the class and takes nothing', (^60).map({ (^(1 + rnd(8))).map({ <1 2 a b>[rnd(4)] }).join }).eager, -> $s { my $at = (1 ..^ $s.chars).first({ $s.substr($_, 1) eq 'a' | 'b' });
    ('<?alpha>' => alike(text($s ~~ / (.+? <?alpha>) /), $at.defined ?? $s.substr(0, $at) !! Nil), '<!alpha>' => alike(so($s ~~ / ^ <!alpha> . /), $s.starts-with('1' | '2'))) };

# The ends of a range.
my @ends = ('\[', '['), ('\]', ']'), ('.', '.'), ('\.', '.'), ('b', 'b'), ('\/', '/'), ('\-', '-'), ('\\\\', '\\'), ('_', '_'), ('0', '0'), ('\x[7e]', '~'), ('\#', '#'), ('\>', '>');
my @ranges = (@ends X @ends).grep({ .[0][1].ord <= .[1][1].ord }).map({ .List }).eager;
my @range-rx = compiled(@ranges.map({ "<[ $_[0][0] .. $_[1][0] ]>" })); my @run-rx = compiled(@ranges.map({ "^ <[$_[0][0] .. $_[1][0]]>+ \$" }));
law 'a range may start and end with a dot or with a sign after a backslash', (^@ranges).map({ ($_, "@ranges[$_][0][0] .. @ranges[$_][1][0]") }).eager, -> $n, $source { my ($from, $to) = @ranges[$n].map(*[1].ord);
    ('what it holds' => alike((32 .. 126).grep({ .chr.match(@range-rx[$n]) }).List, ($from .. $to).List), 'a run' => so(($from .. $to).map(*.chr).join ~~ @run-rx[$n])) };
law 'two classes need a + or a - between them', ('<[abc] [def]>', '<:Kata :Hira>', '<:Kata :Hira]>', '<+alpha digit]>', '<+alpha digit>', '<[a] [b]>', '<-[a] [b]>', '<[a] digit>'), -> $c { throws-a({ EVAL "'x' ~~ / {$c}? RT /" }) };
law '\b in quotes or in a class is the character backspace', ("\b", 'b', 'a', ' ', '\\'), -> $c { my $is = $c.ord == 8;
    ('"\b"' => alike(so($c ~~ / "\b" /), $is), '<[\b]>' => alike(so($c ~~ / <[\b]> /), $is), '<[\B]>' => alike(so($c ~~ / <[\B]> /), !$is), 'all the others' => same-str(("a{$c}c" ~~ m:g/<[\B]>/).join, $is ?? 'ac' !! "a{$c}c")) };

# Letters with a mark, and the letter each one stands on.
my %base = flat <Ä A ä a Á A á a Ö O ö o É E é e Č C č c A A a a O O o o E E e e C C c c x x X X 1 1>;
my @marked = %base.keys.sort.eager;
law ':m and :i reach the ranges of a class, alone and in an alternative', @marked, -> $c { my $b = %base{$c}; my $up = so 'A' le $b le 'F'; my $low = so 'a' le $b le 'f';
    (':m <[A..F]>' => alike(so($c ~~ / :m <[A..F]> /), $up), ':m (<[A..F]>|x)' => alike(so($c ~~ / :ignoremark (<[A..F]>|x) /), $up || $c eq 'x'), ':m :i (<[a..f]>|x)' => alike(so($c ~~ / :ignoremark :ignorecase (<[a..f]>|x) /), $up || $low || $b.lc eq 'x'),
     ':i (<[a..f]>|x)' => alike(so($c ~~ / :i (<[a..f]>|x) /), so($b eq $c && ($up || $low || $b.lc eq 'x'))), 'neither' => alike(so($c ~~ / (<[a..f]>|x) /), so($b eq $c && ($low || $c eq 'x')))) };
law 'under :i a run of ranges and letters in an alternative', (^60).map({ (^(1 + rnd(3))).map({ '%' ~ (^2).map({ <a f A F 0 9 8 x X>[rnd(9)] }).join }).join }).eager, -> $s { same-str(~($s ~~ / :ignorecase ['%' (<[a..f0..9]>|x)**2]+ /), $s) };
law 'under :m a mark in the class is nothing too', (('a', 'á'), ('á', 'a'), |pairs-of(@marked, @marked, :n(60))).List, -> $c, $d { my $rx = EVAL "[rx:m/<[$d]>/, rx/<[$d]>/, rx:i:m/<[$d]>/]"; my ($b, $e) = %base{$c, $d};
    (':m' => alike(so($c ~~ $rx[0]), $b eq $e), 'without' => alike(so($c ~~ $rx[1]), $c eq $d), ':i:m' => alike(so($c ~~ $rx[2]), $b.lc eq $e.lc), ':g:ignoremark' => alike(so($c ~~ m:g:ignoremark/<[á]>/), $b eq 'a')) };

done-laws;
