# Laws behind roast/S05-modifier/*.t: the texts and patterns of those files, counted, continued, anchored, exhausted and
# overlapped, with the values computed here from the positions in the text.
# Not covered: s:pos, m:g:p and :let (unimplemented in Rakudo, todo in Roast).
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

constant none = 'no match';
sub text($m) { $m ?? ~$m !! none }
sub texts($m) { $m.list.map(~*).List }
sub found($r, $s, $want) { my $m = $s ~~ $r; $want ~~ Positional ?? alike((text($m), |$m.list.map(~*)), $want.List) !! same-str(text($m), $want) }
sub message($code) { my $e = exception-of({ EVAL $code }); $e.defined && $e.message }

# counted.t, counted-match.t .
my $data = 'f fo foo fooo foooo fooooo foooooo'; my @fo = (1 .. 6).map({ 'f' ~ 'o' x $_ });
law 'a :nth below 1 is an error that speaks of nth', ('my $d = "f fo"; $d ~~ m:nth(0)/fo+/', 'my $d = "f fo"; $d ~~ m:nth(-1)/fo+/', 'my $d = "f fo"; $d ~~ m:nth(-Inf)/fo+/', '"f fo".match(/fo+/, :nth(0))', '"f fo".match(/fo+/, :nth(-1))', '"f fo".match(/fo+/, :nth(-2))', 'my $d = "f fo"; $d ~~ s:0th{fo+}=q{bar}', 'my $d = "f fo"; $d ~~ s:th(-1){fo+}=q{bar}', 'my $d = "f fo"; $d ~~ s:th(-Inf){fo+}=q{bar}'), -> $code { my $m = message($code); ('dies' => so($m), 'says nth' => so($m && $m ~~ /nth/)) };
law 'and a substitution that dies so changes nothing', (0, -1, -Inf), -> $n { my $d = $data; my $e = exception-of({ $d ~~ s:th($n){fo+}=q{bar} }); $e.defined && same-str($d, $data) };
law ':nth(n) with m// and with .match, the truth and the value', (1 .. 8).list, -> $n { my $want = @fo[$n - 1] // none; my $/; my $ok = $data ~~ m:nth($n)/fo+/; my $m = $data.match(/fo+/, :nth($n)); ('m' => alike(so($ok), $n <= 6) && same-str(text($/), $want), '.match' => alike(so($m), $n <= 6) && same-str(text($m), $want)) };
my @ordinals = (1 .. 7 X <st nd rd th>).map({ ($_[0], $_[1], EVAL "my sub (\$s) \{ (so(\$s ~~ m:$_[0]$_[1]/fo+/), text(\$/)) }").List }).eager;
law 'm:1st to m:7th with every ending', @ordinals, -> $n, $suffix, &m { alike(m($data).List, ($n <= 6, @fo[$n - 1] // none)) };
law 's:1st to s:7th change one word, or none', ((1, sub (\x) { my $d = x; my $ok = so($d ~~ s:1st{fo+}=q{bar}); ($ok, $d) }), (2, sub (\x) { my $d = x; my $ok = so($d ~~ s:2nd{fo+}=q{bar}); ($ok, $d) }), (3, sub (\x) { my $d = x; my $ok = so($d ~~ s:3rd{fo+}=q{bar}); ($ok, $d) }), (4, sub (\x) { my $d = x; my $ok = so($d ~~ s:4th{fo+}=q{bar}); ($ok, $d) }), (5, sub (\x) { my $d = x; my $ok = so($d ~~ s:5th{fo+}=q{bar}); ($ok, $d) }), (6, sub (\x) { my $d = x; my $ok = so($d ~~ s:6th{fo+}=q{bar}); ($ok, $d) }), (7, sub (\x) { my $d = x; my $ok = so($d ~~ s:7th{fo+}=q{bar}); ($ok, $d) })), -> $n, &s { alike(s($data).List, ($n <= 6, ('f', |(1 .. 6).map({ $_ == $n ?? 'bar' !! @fo[$_ - 1] })).join(' '))) };

law 's:0x to s:7x change that many words, or none', ((0, sub (\x) { my $d = x; my $ok = so($d ~~ s:0x{fo+}=q{bar}); ($ok, $d) }), (1, sub (\x) { my $d = x; my $ok = so($d ~~ s:1x{fo+}=q{bar}); ($ok, $d) }), (2, sub (\x) { my $d = x; my $ok = so($d ~~ s:2x{fo+}=q{bar}); ($ok, $d) }), (3, sub (\x) { my $d = x; my $ok = so($d ~~ s:3x{fo+}=q{bar}); ($ok, $d) }), (4, sub (\x) { my $d = x; my $ok = so($d ~~ s:4x{fo+}=q{bar}); ($ok, $d) }), (5, sub (\x) { my $d = x; my $ok = so($d ~~ s:5x{fo+}=q{bar}); ($ok, $d) }), (6, sub (\x) { my $d = x; my $ok = so($d ~~ s:6x{fo+}=q{bar}); ($ok, $d) }), (7, sub (\x) { my $d = x; my $ok = so($d ~~ s:7x{fo+}=q{bar}); ($ok, $d) })), -> $n, &s { my $does = 0 < $n <= 6; alike(s($data).List, ($does, ('f', |(1 .. 6).map({ $does && $_ <= $n ?? 'bar' !! @fo[$_ - 1] })).join(' '))) };
law ':nth with a list, a range and a sequence', (((2, 3), (2, 3)), (2 .. 4, (2, 3, 4)), (2 .. Inf, (2 .. 6).List), ((2, 4 ... *), (2, 4, 6)), ((1, 3 ... *), (1, 3, 5)), ((5, 9), (5,))), -> $nth, @n { my @want = @n.map({ @fo[$_ - 1] }); my @m = $data.match(/fo+/, :nth($nth)).list; ('how many' => equal(+@m, +@want), 'which' => alike(@m.map(~*).List, @want.List)) };
law 'm:nth(2,3):global', ((2, 3), (1, 6), (4, 5)), -> $a, $b { my $/; my $ok = $data ~~ m:nth($a, $b):global/(fo+)/; ('true' => so($ok), 'which' => alike($/.list.map(~*).List, (@fo[$a - 1], @fo[$b - 1]))) };
law ':nth(*) and :nth(*-1)', <ABCDE AB xyz>.list, -> $s { ('*' => same-str(~($s ~~ m:nth(*)/\w/), $s.comb[*-1]), '*-1' => same-str(~($s ~~ m:nth(*-1)/\w/), $s.comb[*-2])) };
law 'm:3rd with other patterns', ((/ f [\d|\w+]/, 'fooo', { $^d ~~ m:3rd/ f [\d|\w+]/ }), (/ <ident> /, 'foo', { $^d ~~ m:3rd/ <ident> / }), (/ « <ident> /, 'foo', { $^d ~~ m:3rd/ « <ident> / })), -> $r, $want, &m { ('m:3rd' => same-str(text(m($data)), $want), ':nth(3)' => same-str(text($data.match($r, :nth(3))), $want)) };
law ':x with :nth, and :overlap with them', [1], -> $ { ('two of 1, 3, 5' => same-str('abecidofug'.match(/<[aeiou]>./, :nth(1,3,5), :x(2)).join('|'), 'ab|id'), 'six of five' => !'abecidofug'.match(/<[aeiou]>./, :nth(1,3,5,7,9), :x(6)), 'overlapping' => same-str('abcdefg'.match(/.*/, :nth(2,4,6,7), :x(2..3), :overlap).join('|'), 'bcdefg|defg|fg'), 'not enough' => !'abcdefg'.match(/.+/, :nth(2,4,6,7), :x(6..8), :overlap)) };
law ':nth numbers that go back are an error', ((2, 1, 4), (2, -1, 4), (2, 0, 4)), -> $a, $b, $c { throws-a({ 'abacadaeaf'.match(/a./, :nth($a, $b, $c)).join }) };
law ':nth with a junction is the junction of the matches, and the truth of it', [1], -> $ { my sub t($m) { alike($m, True) }; my $/; my $any = 'aa' ~~ m:nth(1|2)/a/; my $one = 'aa' ~~ m:nth(1^2)/a/; my $all = 'aa' ~~ m:nth(1&4)/a/; my $some = 'aa' ~~ m:nth(1|4)/a/; 'abc' ~~ m:nth(1|3)/./;
    ('1|2' => $any === True, '1^2' => $one === False, '1&4' => $all === False, '1|4' => $some === True, '$/' => $/ ~~ Junction, 'a' => so($/ eq 'a'), 'c' => so($/ eq 'c'), 'not b' => !($/ eq 'b')) };

# continue.t, pos.t .
my regex simple { . a };
law 'm:c goes on behind the last match until there is none', (('1a2a3a', <1a 2a 3a>), ('1a--2a', <1a 2a>), ('xyz', ())), -> $s, @want { my $string = $s; my $/; my @got = (^(@want + 1)).map({ $string ~~ m:c/<&simple>/; ~($/ // '') }); alike(@got.List, (|@want, '')) };
law '.match with :c(n) and :continue(n) takes the first from n on', (0 .. 6).list, -> $n { my $want = ($n .. 4).first({ $_ %% 2 }); my sub is($m) { $want.defined ?? same-str(~$m, '1a2a3a'.substr($want, 2)) && equal($m.from, $want) !! !$m }; ('without' => same-str(~'1a2a3a'.match(/.a/), '1a'), ':c' => is('1a2a3a'.match(/.a/, :c($n))), ':continue' => is('1a2a3a'.match(/.a/, :continue($n)))) };
law 'a .match in a for loop sets $/ of the block around it', ('foo', 'bar foo'), -> $s { my $/; for 42 { $s.match(/foo/) }; same-str(text($/), 'foo') };
law '.match with :p(n) and :pos(n) matches at n or not at all', (0 .. 10).list, -> $n { my $want = $n %% 3 && $n < 9; ('abcabcabc'.match(/abc/, :p($n)), 'abcabcabc'.match(/abc/, :pos($n))).map({ alike($_.Bool, $want) && (!$want || equal(.from, $n) && same-str(~$_, 'abc')) }).all.so };
law 'm:pos and m:p go on where the last match ended', [1], -> $ { my $/; $_ = 'abcdef'; my @got; @got.push: (so(m:pos/abc/), $/.to); @got.push: (so(m:pos/ghi|def/), $/.to); my $str = 'abcabcabc'; $/ = Nil; my @p;
    { my $/; @p.push: (so($str ~~ m:p/abc/), $/.to); $str = 'abcabcabc'; @p.push: (so($str ~~ m:i:p/abc/), $/.to); @p.push: (so($str ~~ m:i:p/abc/), $/.to); @p.push: so($str ~~ m:i:p/abc/) }; ('m:pos' => alike(@got.List, ((True, 3), (True, 6))), 'm:p' => alike(@p.List, ((True, 3), (True, 6), (True, 9), False))) };
law 'm:i:g:p matches, ends at the end, and no more after it', [1], -> $ { my $/; my $str = 'abcabcabc'; my @x = $str ~~ m:i:g:p/abc/; ('all three' => same-str(~@x, 'abc abc abc'), '$/.to' => equal($/.to, 9)) };

# exhaustive.t, overlapping.t, repetition.t, repetition-exhaustive.t, global.t .
my $str = 'abrAcadAbbra';
# every (from, to) with an a at both ends and something between, the longest first
sub every($s) { my $l = $s.lc; my @a = $l.indices('a'); @a.map(-> $f { |@a.reverse.grep(* > $f + 1).map(-> $t { $s.substr($f, $t + 1 - $f) }) }).List }
sub each-start($s) { my $l = $s.lc; my @a = $l.indices('a'); @a.grep({ $_ + 1 < @a.tail }).map({ $s.substr($_, @a.tail + 1 - $_) }).List }
law 'm:ex:i finds every way, with its captures, twice', ($str, 'abcdefgh', 'aa', 'aAa'), -> $s { my @want = every($s); (^2).map({ my $/; my $ok = $s ~~ m:ex:i/ a (.+) a /; alike(so($ok), so(@want)) && alike(texts($/), @want.List) && alike($/.list.map({ ~.[0] }).List, @want.map({ .substr(1, .chars - 2) }).List) && alike($/.list.map({ $s.substr(.from, .to - .from) }).List, @want.List) && alike($/.list.map(*.from).List, $s.lc.indices('a').map(-> $f { |($f xx $s.lc.indices('a').grep(* > $f + 1)) }).List) }).all.so };
law 'no way, and $/ is empty', ('abcdefgh', 'fooooo'), -> $s { my $/; my $a = $s ~~ m:exhaustive/ a .+ a /; my $n = +@$/; my $b = $s ~~ m:exhaustive { s o+ }; ('a .+ a' => !$a && $n == 0, 's o+' => !$b && +@$/ == 0) };
law 'm:i:overlap finds one from each place, twice', ($str, 'abcdefgh', 'aAbAa'), -> $s { my @want = each-start($s); (^2).map({ my $/; my $ok = $s ~~ m:i:overlap/ a (.+) a /; alike(so($ok), so(@want)) && alike(texts($/), @want.List) && alike($/.list.map({ ~.[0] }).List, @want.map({ .substr(1, .chars - 2) }).List) && alike($/.list.map({ $s.substr(.from) }).List, @want.map({ $s.substr($s.chars - .chars - ($s.chars - 1 - $s.lc.rindex('a'))) }).List) }).all.so };
law '.match with :ov and :overlap', (($str, /a .* a/, ('abrAcadAbbra', 'adAbbra')), ('aababcabcd', /a .*/, <aababcabcd ababcabcd abcabcd abcd>), ('xyz', /a .*/, ())), -> $s, $r, @want { (':ov' => alike($s.match($r, :ov).list.map(~*).List, @want.List), ':overlap' => alike($s.match($r, :overlap).list.map(~*).List, @want.List)) };
my @adj = <time>; my @noun = <time flies arrow>; my @verb = <time flies like>; my @art = <an>; my @prep = <like>;
my regex noun { time | flies | arrow }
my regex subj { <noun> }
my regex obj { <noun> }
my regex verb { flies | like | time }
my regex adj { time }
my regex art { an? }
my regex prep { like }
law 'm:s:ex reads a sentence in three ways, with arrays and with rules', ('time flies like an arrow', 'time   flies   like    an     arrow'), -> $s { my $/; my $ok = $s ~~ m:s:ex/^ [ $<adj>=(@adj) $<subj>=(@noun) $<verb>=(@verb) $<art>=(@art) $<obj>=(@noun) | $<subj>=(@noun) $<verb>=(@verb) $<prep>=(@prep) $<art>=(@art) $<obj>=(@noun) | $<verb>=(@verb) $<obj>=(@noun) $<prep>=(@prep) $<art>=(@art) $<noun>=(@noun) ]/;
    my @a = $/.list.map({ my $m = $_; <adj subj verb obj prep art noun>.grep({ $m{$_} }).map({ "$_=$m{$_}" }).join(' ') }); my $two = $s ~~ m:s:ex/^[<adj>   <subj>   <verb>    <art>     <obj>|<subj>   <verb>   <prep>    <art>     <noun>|<verb>   <obj>   <prep>    <art>     <noun>]/; my @b = $/.list.map({ my $m = $_; <adj subj verb obj prep art noun>.grep({ $m{$_} }).map({ "$_=$m{$_}" }).join(' ') });
    ('arrays' => $ok && alike(@a.List, ('adj=time subj=flies verb=like obj=arrow art=an', 'subj=time verb=flies obj=arrow prep=like art=an', 'verb=time obj=flies prep=like art=an noun=arrow')), 'rules' => $two && alike(@b.List, ('adj=time subj=flies verb=like obj=arrow art=an', 'subj=time verb=flies prep=like art=an noun=arrow', 'verb=time obj=flies prep=like art=an noun=arrow'))) };
law ':2x and :x(2), and .match with :x', <abab ab ababc abc ababab>.list, -> $s { my $two = $s.indices('ab') >= 2; ('m:2x' => alike(so($s ~~ m:2x/ab/), $two), 'm:x(2)' => alike(so($s ~~ m:x(2)/ab/), $two), '.match' => alike(so($s.match(rx/ab/, :x(2))), $two), ':x(3)' => alike($s.match(rx/./, :x(3)).map(~*).join('|'), $s.chars >= 3 ?? $s.comb.head(3).join('|') !! '')) };
law ':x with a range', (('abacad', 1..3), ('abcabc', 3..4), ('abacadae', 1..3), ('abacad', 2..5)), -> $s, $x { my @all = $s.comb(2).grep(*.starts-with('a')); my $m = $s.match(rx/a./, :x($x)); alike(so($m), $x.min <= $s.indices('a')) && same-str($m.list.map(~*).join('|'), $s.indices('a') < $x.min ?? '' !! $s.indices('a').map({ $s.substr($_, 2) }).head($x.max).join('|')) };
my regex a-bs { a b+ };
law 'm:ex:x(n) is true when there are so many ways', (2, 3, 4), -> $x { my $/; my $ok = 'abbb' ~~ m:ex:x($x)/<a-bs>/; ('true' => alike(so($ok), $x <= 3), 'two' => $x > 3 || same-str(~$/[1], 'abb')) };
law '.match with :g and :global', (('hello world', /.o/, <lo wo>), ('hello world', /foo/, ()), ('hello world', /<[aeiou]>./, ('el', 'o ', 'or')), ('test1 test2 test3 test4', / (\w+) {} /, <test1 test2 test3 test4>)), -> $s, $r, @want { (':g' => alike($s.match($r, :g).list.map(~*).List, @want.List), ':global' => alike($s.match($r, :global).list.map(~*).List, @want.List), 'm:g' => alike(($s ~~ m:g/<$r>/).list.map(~*).List, @want.List)) };

# ignorecase.t, ignoremark.t, ignorecase-and-ignoremark.t .
my regex mixedcase { Hello };
my $matcher = 'aA'; my $fi = 'fi'; my $fi-d = 'ﬁ';
my @letters = (/abc (:i def) ghi/, 'abcDEFghi', ('abcDEFghi', 'DEF')), (/abc (:i def) ghi/, 'abcDEFGHI', none), (/<&mixedcase>/, 'Hello', 'Hello'), (/Hello/, 'Hello', 'Hello'), (/<&mixedcase>/, 'hello', none), (/Hello/, 'hello', none), (/:i <&mixedcase>/, 'hello', none), (/:i Hello/, 'hello', 'hello'), (/:ignorecase <&mixedcase>/, 'hello', none), (/:ignorecase Hello/, 'hello', 'hello'),
    (/:i δ/, 'Δ', 'Δ'), (/:i SS/, 'ß', 'ß'), (/:i ''/, '', ''), (/:i 'A'/, 'a', 'a'), (/   $matcher/, 'aa', none), (/:i $matcher/, 'aa', 'aa'), (/:i A|B /, 'a', 'a'), (/:i < A B > /, 'a', 'a'), (/:i a[3|4|5] | b[3|4] /, 'A4', 'A4'), (/:ignorecase [blar | blubb]/, 'BLAR', 'BLAR'), (/:ignorecase [blar || blubb]/, 'BluBb', 'BluBb'),
    (/:i <[M]>/, 'm', 'm'), (/<[M]>/, 'm', none), (/:i <[M]>/, 'n', none), (/:i <[ \x[4D] ]>/, 'm', 'm'), (/:i <[ \c[LATIN CAPITAL LETTER M] ]>/, 'm', 'm'), (/:i <-[ \x[4D] ]>/, 'm', none), (/:i <-[ \x[4D] ]>/, 'n', 'n'), (/:i st/, 'ﬆ', 'ﬆ'), (/:i abcd111111/, 'aaaaaaaabcd', none), (/:i fi /, 'ﬁ', 'ﬁ'), (/:i fi /, 'fi', 'fi'),
    (/:ignoremark a/, 'ä', 'ä'), (/:m a+ b/, 'fooäàaáâåbar', 'äàaáâåb'), (/:m <[ab]>+/, 'fooäàaáâåbar', 'äàaáâåba'), (/:m <-[a]>+/, 'fooäàaáâåbar', 'foo'), (/:m <[a..b]>+/, 'fooäàaáâåbar', 'äàaáâåba'), (/:m ''/, '', ''), (/:ignoremark 'u'/, 'ü', 'ü'), (/ :ignoremark <[ a b c ]> /, "a\x[300]", 'à'),
    (/:m:i A+ b/, 'fooäàAÁâåbar', 'äàAÁâåb'), (/:m:i <[aB]>+/, 'fooäàAÁâåbar', 'äàAÁâåba'), (/:m:i <-[A]>+/, 'fooäàAÁâåbar', 'foo'), (/:m:i <[a..b]>+/, 'fooäàAÁâåbar', 'äàAÁâåba');
law 'ignorecase.t, ignoremark.t: a pattern and what it matches', @letters, -> $r, $s, $want { found($r, $s, $want) };
law 'm:i and m:ignorecase before the slash', (('hello', 'hello'), ('HeLLo', 'HeLLo'), ('hell', none)), -> $s, $want { ('m:i' => same-str(text($s ~~ m:i/Hello/), $want), 'm:ignorecase' => same-str(text($s ~~ m:ignorecase/Hello/), $want), 'subrule' => !($s ~~ m:i/<&mixedcase>/), 'subrule, long' => !($s ~~ m:ignorecase/<&mixedcase>/)) };
law 'a modifier needs a space after it', ('"ABC" ~~ /:iabc/', '"ABC" ~~ /:ignorecasex/'), -> $code { throws-a({ EVAL $code }) };
law ':i st finds the ligature wherever it is', (('a'..'z').grep(* ne 's').sort({ rnd(1000) }).head(10).eager.List, ('a'..'z').grep(* ne 't').sort({ rnd(1000) }).head(4).eager.List, ()), -> @before { my $s = @before.join ~ 'ﬆ'; ('st' => same-str(text($s ~~ /:i st/), 'ﬆ') || $s.contains('st')) };
law 'm:i with a letter more than the text has', ('a' .. 'z').eager.List, -> $a { my @other = ('a' .. 'z').grep(* ne $a); ('variable' => !@other.first({ my $r = "$_$a"; so($a ~~ m:i/$r/) }), 'both letters' => !@other.first({ my $b = $_; so($a ~~ m:i/$b$a/) }), 'literal' => (my $o = @other[$a.ord * 7 % 25]) && !(EVAL "'$a' ~~ m:i/$o$a/")) };
# text, pattern, the same without its mark: only a letter with a mark of its own (ƌ) stays what it is
my @marks = (('ä', 'a', True), ('a', 'ä', True), ('à', 'a', True), ('á', 'a', True), ('â', 'a', True), ('å', 'a', True), ('ƌ', 'd', False), ('å', 'ä', True), ('Á', 'À', True), ('b', 'ä', False));
law ':m with a variable, and the other case on either side does not match', @marks, -> $s, $n, $want { my $up = $s.uc; my $un = $n.uc; my $same = $s.uc eq $s; ('as it is' => alike(so($s ~~ /:m $n /), $want), 'text in capitals' => $same || !($up ~~ /:m $n /), 'pattern in capitals' => $same || !($s ~~ /:m $un /), ':m:i' => alike(so($up ~~ /:m:i $n /), $want) && alike(so($s ~~ /:m:i $un /), $want), 'm:ignoremark' => alike(so($s ~~ m:ignoremark/$n/), $want), 'm:ignoremark:ignorecase' => alike(so($s ~~ m:ignoremark:ignorecase/$un/), $want), 'without' => alike(so($s ~~ m/$n/), $s eq $n)) };
law ':i:m with a pattern longer than the text, and one that fits at one letter only', ('Bruce Gray', 'All hell is breaking loose', 'Āll hell is breakinġ loose', 'wordAll hell is breaking loose', 'wordĀll hell is breakinġ loose'), -> $s { $_ = $s; my $x = 'Andrew Egeler'; my $var = 'All is fine, I am sure of it'; ('Nil' => (m:i:m/$x/) === Nil, 'variable' => ($s ~~ m:i:m/$var/) === False, 'literal' => ($s ~~ m:i:m/"All is fine, I am sure of it"/) === False) };

# ii.t, samemark.t .
sub cased($s, $by, :$sigspace) { my $d = $s; $sigspace ?? ($d ~~ s:i:ii:sigspace/.*/$by/) !! ($d ~~ s:i:ii/ .* /$by/); $d }
law 's:ii takes the case letter by letter', (<Hello foo Foo>, <hEllo foo fOo>, <A foo FOO>, <AA foo FOO>, ('a b', 'FOO', 'fOo'), ('a b', 'FOOB', 'fOob'), ('Ab ', 'ABCDE', 'AbCDE'), ('aB ', 'abcde', 'aBcde'), ('aB ', 'ABCDE', 'aBCDE')), -> $s, $by, $want { same-str(cased($s, $by), $want) };
law 's:ii:sigspace takes it word by word', (<HELLO foo FOO>, <hello fOo foo>, ('he lo', 'FOOOoO', 'fooooo'), ('He lo', 'FOOO', 'Fooo'), ('hE LO', 'fooo', 'fOOO'), ('hE LO', 'foobar', 'fOOBAR'), ('HE LO', 'foo', 'FOO')), -> $s, $by, $want { same-str(cased($s, $by, :sigspace), $want) };
law ':ii goes with :i, and :i may be said twice', (('Abc', 'Xyc'), ('ABc', 'XYc'), ('abc', 'xyc')), -> $s, $want { $_ = $s; s:ii/ab/xy/; ('s:ii' => same-str($_, $want), 'm:i/:i/' => so('a' ~~ m:i/:i A/), 'm:i:i' => so('a' ~~ m:i:i/A/), '/:i:i/' => so('a' ~~ m/:i:i A/)) };
law 's:mm takes the marks', (('äaä', 'öoö', sub (\x) { my $d = x; my $ok = so($d ~~ s:mm/aaa/ooo/); ($ok, $d) }), ('äa', 'öooo', sub (\x) { my $d = x; my $ok = so($d ~~ s:mm/a+/oooo/); ($ok, $d) }), ("aa\x[20E8]", "oo\x[20E8]o\x[20E8]o\x[20E8]", sub (\x) { my $d = x; my $ok = so($d ~~ s:mm/a+/oooo/); ($ok, $d) }), ('aääa öoöö', 'OÖÖOO ÜUÜ', sub (\x) { my $d = x; my $ok = so($d ~~ s:mm:s/a+ o+/OOOOO UUU/); ($ok, $d) })), -> $s, $want, &s { my ($ok, $d) = s($s); ('true' => so($ok), 'text' => same-str($d, $want)) };

# my.t, ratchet.t, sigspace.t .
my token hasconstant { :constant $x = 'foo'; a $x }
my token hasmy { :my $y = ' yack'; b $y $y }
my regex aplus { a+ };
my @scopes = (/<hasconstant>/, 'afoo', 'afoo'), (/<hasconstant>/, 'abar', none), (/<hasmy>/, 'b yack yack', 'b yack yack'), (/<hasmy>/, 'b yack shaving', none),
    (/ ^ <aplus> a $ /, 'aaaa', 'aaaa'), (/ :ratchet ^ <aplus> a $ /, 'aaaa', none), (/ :ratchet ^ [ :!ratchet <aplus> a ]  /, 'aaaa', 'aaaa'), (/ ^ :!ratchet <aplus> :ratchet a  /, 'aaaa', 'aaaa'),
    (/abc  def/, 'abc  def', none), (/abc  def/, 'abcdef', 'abcdef'), (/:s abc  def/, 'abc  def', 'abc  def'), (/:sigspace abc  def/, "abc\ndef", "abc\ndef"), (/:sigspace abc  def/, 'abcdef', none), (/:sigspace abc <.ws> def/, 'abc  def', 'abc  def'), (/:s abc def/, 'abc def', 'abc def'), (/:s'abc' def/, 'zabc def', 'abc def'), (/:s abc def/, 'zabc def', 'abc def'), (/:s abc def  /, 'zabc def  ', 'abc def  '), (/:s abc def  /, 'zabc defmef', none);
law 'my.t, ratchet.t, sigspace.t: a pattern and what it matches', @scopes, -> $r, $s, $want { found($r, $s, $want) };

law 'ms// and m:s', (('abc  def', True), ("abc\ndef", True), ('abcdef', False), ('zabc def', True)), -> $s, $want { ('ms' => alike(so($s ~~ ms/abc def/), $want), 'ms inside' => alike(so($s ~~ ms/c d/), $want), 'm:s' => alike(so($s ~~ m:s/abc  def/), $want), 'm:sigspace' => alike(so($s ~~ m:sigspace/abc  def/), $want), 'at the start' => same-str(text('  a' ~~ m:s/       a/), 'a')) };
law 'm:g with :r and a capture inside lives and finds the first', ('a', 'ab c', 'b'), -> $s { my $m = $s ~~ m:g/ :r (\w) /; same-str(~$m.list[0], $s.substr(0, 1)) };
law 'rx with tokens of its own, each ended by the end of its line', (('+123.456e10', '+123.456e10'), ('.5E-3', '.5E-3'), ('x12.', '12.'), ('e', none)), -> $s, $want { found(rx {
    :my token SIGN { <[+-]> }
    :my token MANTISSA { \d+ '.'? \d* | '.' \d+ }
    :my token EXPONENT { <[eE]> <SIGN>? \d+ }
    <SIGN>? <MANTISSA> <EXPONENT>?
}, $s, $want) };

# Broken somewhere when written.
law 'a token smartmatched by its name and the $/ after it', ('afoo', 'abar', 'b yack yack'), -> $s { my $a = so($s ~~ &hasconstant); my $t = text($/); my $b = so($s ~~ &hasmy); ('constant' => alike($a, $s eq 'afoo') && same-str($t, $s eq 'afoo' ?? 'afoo' !! none), 'my' => alike($b, $s eq 'b yack yack') && same-str(text($/), $b ?? $s !! none)) };
law 'a regex declared with tokens of its own', ('+12', '-7', '5'), -> $s { my $a = EVAL 'my regex num { :my token SIGN { <[+-]> }; <SIGN>? \d+ }; &num'; my $b = EVAL "my regex num \{ :my token SIGN \{ <[+-]> }\n <SIGN>? \\d+ }; \&num"; same-str(text($s ~~ $a), $s) && same-str(text($s ~~ $b), $s) };
law ':i and a letter that folds to two: the two are matched', (('SS', /:i ß/, 'SS'), ('ss', /:i ß/, 'ss'), ('fi', /:i ﬁ /, 'fi'), ('afix', /:i $fi-d /, 'fi'), ('_ﬁ_', /:i fi /, 'ﬁ')), -> $s, $r, $want { ('true' => so($s ~~ $r), 'text' => found($r, $s, $want)) };
law 'it is true at least', (('SS', /:i ß/), ('ss', /:i ß/), ('fi', /:i ﬁ /), ('afix', /:i $fi-d /), ('fi', /:i $fi-d /)), -> $s, $r { so($s ~~ $r) };
law 'm:g with :r and a capture inside finds them all', ('ab', 'ab c', 'abc'), -> $s { alike(($s ~~ m:g/ :r (\w) /).list.map(~*).List, $s.comb.grep(* ne ' ').List) };
law ':r with a capture right behind it', ('ab', 'ab c', 'abc'), -> $s { alike($s.match((EVAL '/:r (\w)/'), :g).list.map(~*).List, $s.comb.grep(* ne ' ').List) };
law 'm:i:p after m:i:g:p finds no more', ('abcabcabc', 'abc'), -> $s { my $str = $s; my @x = $str ~~ m:i:g:p/abc/; $str !~~ m:i:p/abc/ };
law 'a group with :!ratchet gives nothing back once it is left', ('aaaa', 'aa'), -> $s { ('outside' => so($s !~~ m/ :ratchet ^ [ :!ratchet <aplus> ] a /), 'inside' => so($s ~~ m/ :ratchet ^ [ :!ratchet <aplus> a ] /)) };
law ':let keeps its value after a match and gives it back after none', (('55', True), ('23', False), ('11', False)), -> $s, $matches { my $a = 1; my regex lma { $a $a }; my regex la { :let $a = 5; <&lma> }; my $ok = so($s ~~ m/ ^ <la> $ /); ('matches' => alike($ok, $matches), 'value' => equal($a, $matches ?? 5 !! 1)) };

law 'a match against a token held in a variable leaves its match in the $/ of the sub it is in', ('afoo', 'an afoo', 'foo'), -> $s {
    my token hc { afoo }; my sub f($t) { my $ok = so($t ~~ &hc); ($ok, $ok ?? ~($/ // 'no') !! 'none') }; alike(f($s), $s.contains('afoo') ?? (True, 'afoo') !! (False, 'none')) };

done-laws;
