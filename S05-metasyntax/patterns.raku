# Laws behind roast/S05-metasyntax/angle-brackets.t, litvar.t, regex.t, repeat.t, changed.t and lookaround.t: what has no file of
# its own here.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;
no worries;

sub text($m) { $m ?? ~$m !! Nil }
sub place($m) { $m ?? ($m.from, ~$m) !! Nil }
my @mixed = (|('a.', '.a', 'é1', '...', ''), |(^60).map({ (^(1 + rnd(6))).map({ <a Z é 1 . _ ->[rnd(7)] }).join })).eager;
my @ab = (^80).map({ (^(1 + rnd(8))).map({ <a b>[rnd(2)] }).join }).eager;

# < > .
law '<x=:Property> and its opposites capture one character under x', @mixed, -> $s { my $in = $s.comb.first({ $_ eq any(<a Z é>) }, :k); my $out = $s.comb.first({ $_ eq none(<a Z é>) }, :k);
    my sub is($m, $at) { $at.defined ?? $m && same-str(~$m<x>, $s.substr($at, 1)) && equal($m<x>.from, $at) && same-str(~$m, ~$m<x>) !! !$m }
    ('=:' => is($s ~~ / <x=:Letter> /, $in), '=:!' => is($s ~~ / <x=:!Letter> /, $out), '=-:' => is($s ~~ / <x=-:Letter> /, $out), '=:L' => is($s ~~ / <x=:L> /, $in)) };
law 'a sign after a name in < > that can follow no name is refused', <test* test| test& test: test+ test? test! alpha* alpha| alpha&>.list, -> $name { throws-a({ EVAL "'foo' ~~ / <$name> /" }) };
my $asked = '';
my grammar Calls { token TOP { <as 3> ';' <named b> }; token as($n) { a ** {$n} }; token named(*@names) { { $asked = @names.join('|') } x } }
law '< > without a space after the < is a call with what follows, not a list of words', ('a aa', 'aa a aaaa', 'aaa b'), -> $words { throws-a({ EVAL "'aaaa' ~~ / <$words> /" }, X::Method::NotFound) && same-str(~('aaaaa' ~~ EVAL "/ < $words > /"), $words.words.grep({ 'aaaaa'.contains($_) }).max(*.chars)) };
law 'patterns in an array are used as they are, also in < >', (|('abc.**2def', 'abc..def', 'a.', "a.**2"), |(^40).map({ (^(1 + rnd(6))).map({ ('.', '.**2', 'a', '*')[rnd(4)] }).join })), -> $s { my @rx = rx/ \. ** 2 /, rx/ '.**2' /; my $want = so $s.contains('..' | '.**2');
    ('<@rx>' => alike(so($s ~~ / <@rx> /), $want), '@rx' => alike(so($s ~~ / @rx /), $want), 'texts in <@ >' => do { my @t = '\.**2', 'z+'; alike(so($s ~~ / <@t> /), so $s.contains('..')) }) };
law '<...> is refused and <???> is not', ('', 'a', 'foo', "'b'"), -> $before { throws-a({ EVAL "'foo' ~~ / $before <...> /" }) && !exception-of({ quietly EVAL "'foo' ~~ / $before <???> /" }).defined };
law '<~~> is the whole pattern again', (^60).map({ (^rnd(5)).map({ ('1.', '23.', '4', '.')[rnd(4)] }).join }).eager, -> $s { my $m = $s ~~ / ^ [ \d+\. <~~> | <?> ] /; same-str(~($s ~~ / \d+\. <~~> | <?> /), ~($s ~~ / [\d+\.]+ | <?> /)) };
law 'the last <( on the way counts, and going back forgets it', pairs-of(<foo foobar foo123 foo123bar foo123xyz foo123barxyz>.list, ('', '-', 'b'), :n(18)), -> $s, $before { my $t = $before ~ $s; my $n = $before.chars; my $has = $s.starts-with('foo123');
    ('two' => alike(place($t ~~ / foo <( 123 <( bar /), $s.starts-with('foo123bar') ?? ($n + 6, 'bar') !! Nil), 'one that may not be' => alike(place($t ~~ / foo <( 123 [ <( xyz ]? /), $s.starts-with('foo123xyz') ?? ($n + 6, 'xyz') !! $has ?? ($n + 3, '123') !! Nil),
     'before ||' => alike(place($t ~~ / foo <( bar || ^ .* /), $s.starts-with('foobar') && $n == 0 ?? (3, 'bar') !! (0, $t)), 'given up in ||' => alike(place($t ~~ / [ foo <( bar || foo ] /), $s.starts-with('foobar') ?? ($n + 3, 'bar') !! ($n, 'foo')), ')> alone' => alike(place($t ~~ / foo \d+ )> bar /), $s.starts-with('foo123bar') ?? ($n, 'foo123') !! Nil)) };
law 'an anchor in <?after > or <?before > holds where the anchor does', (|("abc\ndef", '', "\n", "a\n", "\na", "abc"), |(^40).map({ (^rnd(7)).map({ ('a', 'b', "\n")[rnd(3)] }).join })), -> $s { my sub at($rx) { (0 .. $s.chars).grep({ $s.match($rx, :pos($_)) }).List }
    ('^' => alike(at(/ <?after ^> /), at(/ ^ /)) && alike(at(/ ^ /), (0,)), '$' => alike(at(/ <?after $> /), at(/ $ /)) && alike(at(/ $ /), ($s.chars,)), '^^' => alike(at(/ <?after ^^> /), at(/ ^^ /)), '$$' => alike(at(/ <?after $$> /), at(/ $$ /)),
     'ahead' => alike(at(/ <?before ^^> /), at(/ ^^ /)) && alike(at(/ <?before $$> /), at(/ $$ /)), 'where ^^ is' => alike(at(/ ^^ /), (0 .. $s.chars).grep({ $_ == 0 || ($s.substr($_ - 1, 1) eq "\n" && $_ < $s.chars) }).List)) };

# Variables.
law 'in a pattern [0] after a variable is a group and not an index, for $x, @x and @$x', (|('a0', 'a b ab c0', 'bx0', 'c0', 'ab0', 'a', '0', 'a b0'), |(^60).map({ (^(1 + rnd(4))).map({ ('a', 'b', 'ab', 'c', 'x', '0', ' ', 'a b ab c')[rnd(8)] }).join })), -> $s { my $list = <a b ab c>; my @list = <a b ab c>;
    ('$list[0]' => alike(so($s ~~ / $list[0] /), $s.contains('a b ab c0')), '@$list[0]' => alike(so($s ~~ / @$list[0] /), so $s.contains('a0' | 'b0' | 'c0')), '@list[0]' => alike(so($s ~~ / @list[0] /), so $s.contains('a0' | 'b0' | 'c0')),
     '@$list.[0]' => alike(so($s ~~ / @$list.[0] /), (2 ..^ $s.chars).grep({ $s.substr($_, 1) eq '0' && $s.substr($_ - 2, 1) eq 'a' | 'b' | 'c' }).elems > 0)) };
my @subjects = flat <foo FOO Foo fo fOo föo FÖÖ f Föö oof $i f+o>, (^30).map({ (^(1 + rnd(4))).map({ <f F o O ö Ö>[rnd(6)] }).join });
law 'a text used as a pattern with <$text> follows the :i and :m around it', @subjects, -> $s { my $plain = 'fo+'; my $big = 'fO+'; my $mark = 'fö+'; my $both = 'fÖ+'; my sub unmarked($t) { $t.trans('öÖ' => 'oO') }
    ('none' => alike(place($s ~~ / <$plain> /), place($s ~~ / fo+ /)), ':i' => alike(place($s ~~ / :i <$big> /), place($s ~~ / <[fF]><[oO]>+ /)), 'm:i' => alike(place($s ~~ m:i/<$big>/), place($s ~~ / <[fF]><[oO]>+ /)), ':m' => alike(place($s ~~ / :m <$mark> /), place($s ~~ / f<[oö]>+ /)), ':i:m' => alike(place($s ~~ / :i:m <$both> /), place($s ~~ / <[fF]><[oOöÖ]>+ /)),
     'a word' => alike(so($s ~~ m:i/<$plain>/), so($s ~~ m:i/$plain/) || so($s.lc ~~ / fo /))) };
law 'a variable named in such a text is not a pattern once more', @subjects.grep(* ne 'f+o').eager, -> $s { no MONKEY-SEE-NO-EVAL; my $i = 'f+o'; my $name = '$i'; my $call = '<$i>'; ('$i' => !($s ~~ / <$name> /), '<$i>' => throws-a({ $s ~~ / <$call> / })) };
law '$<x> after $<x>=<rule> is the same text again', (^80).map({ (^(1 + rnd(6))).map({ <a b 1>[rnd(3)] }).join }).eager, -> $s { my $at = (^$s.chars).first({ $s.substr($_, 1) ~~ / <[ab]> / && $s.substr($_, 1) eq $s.substr($_ + 1, 1) });
    my sub is($m, @names) { $at.defined ?? $m && alike(($m.from, ~$m, ~$m<start>), ($at, $s.substr($at, 2), $s.substr($at, 1))) && alike($m.hash.keys.sort.List, @names.List) !! !$m }
    ('<.alpha>' => is($s ~~ / $<start>=<.alpha> $<start> /, ('start',)), '<alpha>' => is($s ~~ / $<start>=<alpha> $<start> /, ('alpha', 'start')), '[ ]' => is($s ~~ / $<start>=[<[ab]>] $<start> /, ('start',))) };

# Repetition.
law 'a : after an atom, or at the end, changes nothing when there is nothing to give back', @ab, -> $s { ('a:' => alike(place($s ~~ /a:/), place($s ~~ /a/)), 'a: ' => alike(place($s ~~ /a: /), place($s ~~ /a/)), 'a: b' => alike(place($s ~~ /a: b/), place($s ~~ /ab/))) };
law 'a : with nothing before it, is refused', (' : ', ' : a', ': a', 'a | : b', '[ : ]'), -> $p { throws-a({ EVAL "/$p/" }, X::Syntax::Regex::SolitaryBacktrackControl) };
law 'the count may leave out its first number, and have no last', (0 .. 9).list, -> $have { my $s = 'abc' x $have ~ 'd'; my sub is($m, $n) { $n.defined ?? $m && equal($m.chars, 3 * $n) !! !$m }
    ('**^5' => is($s ~~ m/^'abc'**^5/, min($have, 4)), '**^2' => is($s ~~ m/^'abc'**^2/, min($have, 1)), 'not at the start' => equal(('b' ~ $s ~~ m/'abc'**^2/).from, 0), '**1^..*' => is($s ~~ m/^'abc'**1^..*/, $have > 1 ?? $have !! Nil), '**2^..*' => is($s ~~ m/^'abc'**2^..*/, $have > 2 ?? $have !! Nil), '**2..*' => is($s ~~ m/^'abc'**2..*/, $have > 1 ?? $have !! Nil),
     '**1^..4' => is($s ~~ m/^'abc'**1^..4/, $have > 1 ?? min($have, 4) !! Nil), '**1^..^5' => is($s ~~ m/^'abc'**1^..^5/, $have > 1 ?? min($have, 4) !! Nil)) };
law 'with :s the separator of % may have white space around it where the pattern has', (^80).map({ my @g = (^4).map({ ('', ' ', '  ')[rnd(3)] }); my $n = 1 + rnd(4); (^$n).map({ <a b c>[rnd(3)] ~ ($_ < $n - 1 ?? @g[$_] ~ ',' ~ @g[$_ + 1] !! '') }).join }).eager, -> $s {
    ('no space around' => alike(so($s ~~ /:s^<alpha>+%\,$/), !$s.contains(' ')), 'spaces around' => so($s ~~ /:s^ <alpha> +% \, $/), 'without :s' => alike(so($s ~~ /^ <alpha> +% \, $/), !$s.contains(' '))) };
law 'the separator of % may be a character after a backslash or a class', (^60).map({ (^(1 + rnd(5))).map({ ('a', 'b1', 'cc')[rnd(3)] ~ (',', ';', ' ', '.')[rnd(4)] }).join }).eager, -> $s { my sub run(@sep) { my $n = 0; my @w = $s.match(/ (\w+) (\W) /, :g); my $t = ~@w[0][0]; for 1 ..^ @w -> $i { last unless ~@w[$i - 1][1] eq any(@sep); $t ~= @w[$i - 1][1] ~ @w[$i][0] }; $t }
    ('\,' => same-str(~($s ~~ token { [\w+]+ % \, }), run([','])), '\W' => same-str(~($s ~~ token { [\w+]+ % \W }), run([',', ';', ' ', '.'])), '\s' => same-str(~($s ~~ token { [\w+]+ % \s }), run([' '])), 'after other atoms' => so(('a b' ~ ',c' x $s.chars) ~~ token { ^ \w \s \w+ % \, $ })) };
law 'a frugal count in a block takes its least, and more when it must', pairs-of((1 .. 6).list, (1 .. 5).list, :n(30)), -> $have, $max { my $s = ('a' xx $have).join(','); my $k = $have;
    ('exactly' => alike(so($s ~~ /^ (a **? {$k} % ",") $/), True) && !($s ~~ /^ (a **? {$k + 1} % ",") $/), 'least' => same-str(~($s ~~ /^ a **? {1 .. $max} % "," /), 'a'), 'most' => alike(text(($s ~ ',c') ~~ /^ a **? {1 .. $max} % "," ",c" /), $have <= $max ?? $s ~ ',c' !! Nil), 'captured once' => equal(($s ~~ /^ (a **? {$k} % ",") $/).list.elems, 1)) };
law 'every way a count can match, with :ex', pairs-of((0 .. 6).list, (1 .. 3).list, :n(21)), -> $n, $min { my $s = 'abcdef'.substr(0, $n); my $max = $min + 1;
    alike($s.match(/ . ** {$min .. $max} /, :ex).map(~*).List, (^$n).map(-> $i { |($max ... $min).grep({ $i + $_ <= $n }).map({ $s.substr($i, $_) }) }).List) };

# What went away.
law 'what Perl wrote is refused by name', ('my $str = "a"; $str ~~ m/bc$/m', 'qr/foo/', '"a" ~~ m/bc/g', '"a" ~~ m/bc/i', '"a" ~~ m/bc/x', '"a" ~~ m/bc/s', 'my $str = "a"; $str =~ m/a/'), -> $code { throws-a({ EVAL $code }, X::Obsolete) };

done-laws;
