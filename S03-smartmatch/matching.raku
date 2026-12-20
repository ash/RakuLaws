# Laws behind roast/S03-smartmatch/00-sanity.t, any-any.t, any-bool.t, any-callable.t, any-complex.t, any-hash-pair.t, any-method.t, any-num.t, any-pair.t, any-str.t, any-sub.t,
# any-type.t, array-array.t, array-hash.t, array-map.t, capture-signature.t, disorganized.t, hash-hash.t, range-range.t, regex-hash.t and signature-signature.t:
# what ~~ and !~~ give, patterns with * and **, Mu and lazy lists on either side, and ranges and signatures against their like.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @i = (-12 .. 12).list;
my @texts = <123 abc a1b22 5 x-7 007 0>.map(*.Str).List;

# What the answer is.
sub matched(Mu \a, Mu \b) { a ~~ b }
sub unmatched(Mu \a, Mu \b) { a !~~ b }
law 'a regex gives a Match or Nil, m// a Match or False, s/// a Match or False; the negation a Bool', @texts, -> $s { my $digits = $s.comb.map({ '0' le $_ le '9' ?? $_ !! ' ' }).join.words.head; my $has = $digits.defined; my Mu $r := ($s ~~ /\d+/); my Mu $m := ($s ~~ m/\d+/); my $copy = $s; my Mu $u := ($copy ~~ s/\d+/_/); my Mu $t := matched($s, /\d+/);
    my &good = -> Mu \v, Mu \none { $has ?? v ~~ Match && v.Str eq $digits !! v === none }; ('/ /' => good($r, Nil), 'm/ /' => good($m, False), 's/ / /' => good($u, False), 'what s/ / / left' => same-str($copy, $has ?? $s.split($digits, 2).join('_') !! $s), 'through a sub' => good($t, Nil),
     '!~~' => same($s !~~ /\d+/, !$has) && same($s !~~ m/\d+/, !$has) && same(unmatched($s, /\d+/), !$has)) };
law 'a junction on either side gives one Bool', (|((1, 2, 1), (2, 1, 1)), |triples-of(@i, @i, @i)).List, -> $a, $b, $c { ('left' => same(any($a, $b) ~~ $c, $a == $c || $b == $c) && same(all($a, $b) ~~ $c, $a == $c && $b == $c), 'right' => same($c ~~ any($a, $b), $a == $c || $b == $c) && same($c ~~ none($a, $b), $a != $c && $b != $c),
    'negated' => same(any($a, $b) !~~ $c, $a != $c && $b != $c) && same($c !~~ any($a, $b), $a != $c && $b != $c), 'through a sub' => same(matched(any($a, $b), $c), $a == $c || $b == $c) && same(matched($c, any($a, $b)), $a == $c || $b == $c) && same(unmatched(any($a, $b), $c), $a != $c && $b != $c) && same(unmatched($c, any($a, $b)), $a != $c && $b != $c)) };
law 'a junction ~~ a block asks every value', pairs-of((1 .. 20).list, (0 .. 22).list), -> $n, $k { my @x = 1 .. $n; my $hits = min($n, $k - 1) max 0; same(?(all(@x) ~~ { $_ < $k }), $hits == $n) && same(!(all(@x) ~~ { $_ < $k }), $hits != $n) && same(?(any(@x) ~~ { $_ < $k }), $hits > 0) && same(?(one(@x) ~~ { $_ < $k }), $hits == 1) };
law 'a thing ~~ * gives code, ~~ a Whatever expression a Bool, and * ~~ a thing code that matches', pairs-of(@texts, @texts), -> $s, $t { ($s ~~ *) ~~ WhateverCode && ($s ~~ *.chars == 3) ~~ Bool && same($s ~~ (*.chars == 3), $s.chars == 3) && (* ~~ $t) ~~ WhateverCode && same((* ~~ $t)($s), $s eq $t) && same(($s ~~ *)($s), True) };
law '!~~ has the left side as topic too, and gives the old one back', pairs-of(@texts, @i), -> $s, $n { my $seen; my $neg; my $left = do given $n { $s ~~ ($seen = $_); $s !~~ ($neg = $_); $_ }; same($seen, $s) && same($neg, $s) && same($left, $n) };

# Values against values.
law 'an object matches itself and no other of its class', @i, -> $n { my class Plain { has $.v }; my $p = Plain.new(v => $n); my $q = Plain.new(v => $n); same($p ~~ $p, True) && same($p !~~ $p, False) && same($p ~~ $q, False) && same($p !~~ $q, True) };
law 'a string matches the number it is written as, with zeros before it or a fraction', triples-of((0 .. 30).list, (0 .. 30).list, <0 00 000>), -> $a, $b, $z { my $t = $a == $b;
    ('zeros' => same("$z$a" ~~ $b, $t) && same("$z$a" ~~ $b.Rat, $t) && same("$z$a" ~~ $b.Num, $t), 'fraction' => same("$a.2" ~~ ($b * 10 + 2) / 10, $t) && same("$a.2" ~~ (($b * 10 + 2) / 10).Num, $t) && same("$a.2" ~~ $b, False), 'Num' => same("{$a}e0" ~~ $b.Num, $t) && same("-{$a}e0" ~~ -$b.Num, $t) && same("−{$a}e0" ~~ -$b.Num, $t)) };
law 'zero has no sign, NaN is itself, and other strings match no Num', [1], -> $ { same('0e0' ~~ -0e0, True) && same('-0e0' ~~ 0e0, True) && same('−0e0' ~~ 0e0, True) && same('NaN' ~~ NaN, True) && same('NaN' ~~ 42e0, False) && same('x' ~~ 42e0, False) && same('42' ~~ 42e0, True) && same(num64 ~~ Num, True) };
law 'Mu matches no value',                   (0, 5, 2.3, 1e0, 'foo', '', '0'), -> $v { same(Mu ~~ $v, False) && same(Mu !~~ $v, True) };
law 'a Complex matches the real number it is, of any kind', triples-of((0 .. 4).list, (0, 0, 1, -2), (0 .. 4).list), -> $re, $im, $n { my $z = Complex.new($re, $im); my $t = $re == $n && $im == 0; ('left' => ($n, $n.Rat, $n.Num).map({ same($z ~~ $_, $t) && same($z !~~ $_, !$t) }).all.so, 'right' => ($n, $n.Rat, $n.Num).map({ same($_ ~~ $z, $t) && same($_ !~~ $z, !$t) }).all.so) };
law '!~~ between Complex numbers',           triples-of((0, 1, 2), (0, 1, 2), (0, 1, 2)), -> $a, $b, $c { same(Complex.new($a, $b) !~~ Complex.new($a, $c), $b != $c) && same(Complex.new($a, $b) !~~ Complex.new($c, $b), $a != $c) && same(Complex.new($a, $b) ~~ Complex.new($c, $b), $a == $c) };
law '!~~ between a number and a string',     pairs-of(@i, @i), -> $a, $b { same($a !~~ "$b", $a != $b) && same($a ~~ "$b", $a == $b) && same("$a" !~~ $b, $a != $b) };

# Methods and code on the right.
law 'the dotted forms ask the left side',    pairs-of(@texts, ('', 'a', '0', 'ab')), -> $s, $t { ('.so' => same($t ~~ .so, $t ne '') && same($s ~~ .so, True) && same(0 ~~ .so, False), '.not' => same($t ~~ .not, $t eq '') && same($s ~~ .not, False) && same(0 ~~ .not, True), '.defined' => same($s ~~ .defined, True) && same($s !~~ .defined, False) && same(Mu ~~ .defined, False) && same(Str ~~ .defined, False),
    'a string result' => same($s ~~ .substr(0), True) && same($s ~~ .substr(1), False) && same($s ~~ .substr(0, 1), $s.chars == 1)) };
law 'a sub ~~ .() is asked what it gives',   pairs-of(@i, @i), -> $a, $b { my $t = sub { $a == $a }; my $f = sub { $a > $a }; my $c = sub { $a == $b }; same($t ~~ .(), True) && same($f ~~ .(), False) && same($c ~~ .(), $a == $b) };
law 'routines, methods and roles against their types', [1], -> $ { my role Flying { }; my class Bird does Flying { our method fly { } }; &min ~~ Callable && &max ~~ Callable && &minmax ~~ Callable && &Bird::fly ~~ Method && same(&Bird::fly !~~ Method, False) && same(68762 ~~ Method, False) && same(68762 !~~ Method, True)
    && same(Bird.new ~~ Flying, True) && same(Bird.new !~~ Flying, False) && same(Bird !~~ Flying, False) && same(5 !~~ Flying, True) };
my %elements = 'Str' => Str, 'Str:D' => Str:D, 'Int' => Int, 'Int:D' => Int:D, 'Cool' => Cool, 'Any' => Any;
my %above = 'Str' => <Str Cool Any>, 'Str:D' => <Str Str:D Cool Any>, 'Int' => <Int Cool Any>, 'Int:D' => <Int Int:D Cool Any>, 'Cool' => <Cool Any>, 'Any' => <Any>;       # the types that hold all the values of the key
law 'an Array of a type is Positional of that type and of wider ones', pairs-of(%elements.keys.sort.grep(* ne 'Any').List, %elements.keys.sort.List), -> $a, $b { my $e := %elements{$a}; my $f := %elements{$b}; Array[$e] ~~ Positional && same(Array[$e] ~~ Positional[$f], %above{$a}.grep($b).elems == 1) && Array ~~ Positional };

# Hashes, Maps and objects.
my %store = a => 1, b => 'foo', c => Mu, e => 0, f => '';
my %truth = :a, :b, :!c, :!d, :!e, :!f;
law 'a hash matches a pair by what is under the key', %truth.keys.sort.List, -> $k { my $t = %truth{$k}; my $undefined = !*.defined;
    ('code' => same(?(%store ~~ ($k => $undefined)), so $k eq 'c' | 'd'), 'other' => same(?(%store ~~ ($k => 'ugh')), False), 'True' => same(?(%store ~~ ($k => { ?$_ })), $t)) };
law 'a hash matches a pair: numbers and strings as ~~ has them', [1], -> $ { ?(%store ~~ (b => 'foo')) && ?(%store ~~ :b<foo>) && !(%store ~~ (b => 'ugh')) && ?(%store ~~ (a => 1.0)) && ?(%store ~~ (a => 1e0)) && !(%store ~~ (a => 'foo')) && ?(%store ~~ (a => Int)) && !(%store ~~ (b => Int)) && same(?(%store !~~ (b => 'ugh')), True) };
my class Owner { has $.a = 4; has $.b = 'foo'; has $.c = Mu; has $.e = 0; has $.f = '' }
law 'an object matches a pair by the truth of its accessor and of the value', pairs-of(<a b c e f>, (4, 2, 0, 'foo', 'ugh', '', True, False, Int, Mu)), -> $k, Mu $v { my $o = Owner.new; my $t = %truth{$k} == ?$v; my Mu $value := $v; ('~~' => same($o ~~ ($k => $value), $t) && same($o !~~ ($k => $value), !$t), 'colon forms' => same($o ~~ Pair.new($k, True), %truth{$k}) && same($o ~~ Pair.new($k, False), !%truth{$k}),
    'as written' => same($o ~~ :b(0), False) && same($o ~~ :!b, False) && same($o ~~ :c(0), True) && same($o ~~ :c(Mu), True) && same($o ~~ :!c, True) && same($o !~~ :c, True) && same($o ~~ :b(Mu), False) && same($o !~~ :b<ugh>, False)) };
law 'a pair whose key is no method of the object dies', (Mu, 5, True, False), -> Mu $v { my Mu $value := $v; throws-a({ Owner.new ~~ (missing => $value) }, X::Method::NotFound) };
my %map is Map = a => 'b', c => Mu, g => 0;
my %hash = a => 'b', c => Mu, g => 0;
law 'a list matches a hash or a Map when one of its elements is a key, whatever is under it', lists-of(<a c d e g z>, :n(150), :max(4)), -> $l { my $t = so $l.first(* eq 'a' | 'c' | 'g').defined; same([$l.list] ~~ %map, $t) && same([$l.list] ~~ %hash, $t) && same($l.List ~~ %map, $t) && same($l.List !~~ %hash, !$t) };
law 'a regex looks at the keys of a hash only', [1], -> $ { my %h = bar => 'foo', baz => 'ugh'; same(/bar/ ~~ %h, True) && same(/ba/ ~~ %h, True) && same(/foo/ ~~ %h, False) && same(/ugh/ ~~ %h, False) && same(/foo/ !~~ %h, True) };
law 'a hash with Mu in it matches no other hash, and nothing dies', [1], -> $ { my %one = a => 1, b => 2; my %mu = a => Mu, b => Mu; my %few = c => Mu; my &evaled = { EVAL $_ }; my $n = same(%one ~~ %mu, False) && same(%one !~~ %mu, True) && same(%one ~~ %few, False) && same(%one !~~ %few, True) && same(%one ~~ %one, True);
    $n && same(EVAL('%one ~~ %mu'), False) && same(EVAL('%one !~~ %mu'), True) && same(EVAL('%one ~~ %few'), False) && same(EVAL('%one !~~ %few'), True) };

# Lists against patterns. An element of a pattern is a name; `accepts` says by hand what it takes of 1 .. 6.
my @names = '1', '2', '3', '4', '5', '*', '**', 'Numeric', 'Cool', 'Str', '/3/', '* > 1', '* == 5', '{ $_ > 3 }';
my \elements = (1, 2, 3, 4, 5, *, **, Numeric, Cool, Str, /3/, * > 1, * == 5, { $_ > 3 });
sub accepts($e, $v) { given $e { when '*' | 'Numeric' | 'Cool' { True }; when 'Str' { False }; when '/3/' { $v == 3 }; when '* > 1' { $v > 1 }; when '* == 5' { $v == 5 }; when '{ $_ > 3 }' { $v > 3 }; default { $e == $v } } }
sub fits(@v, @p) { !@p ?? !@v !! @p[0] eq '**' ?? fits(@v, @p.skip.List) || ?@v && fits(@v.skip.List, @p) !! ?@v && accepts(@p[0], @v[0]) && fits(@v.skip.List, @p.skip.List) }
# Half of the patterns are made from the list itself, so that they fit: a run becomes **, an element one of the names that take it.
sub pattern-for(@v) { my @p; for @v -> $v { given rnd(5) { when 0 { @p.push('**') }; when 1 { @p.append('**', '**', "$v") }; default { @p.push(one-of(@names.grep({ $_ ne '**' && accepts($_, $v) }).List)) } } }; @p.push('**') if !rnd(3); @p.List }
my @patterns = (|(^160).map({ my @v = (1 .. rnd(5)).map({ 1 + rnd(5) }); (@v.List, pattern-for(@v)).item }).eager, |(^160).map({ ((1 .. rnd(5)).map({ 1 + rnd(5) }).eager.List, (1 .. rnd(6)).map({ one-of((|@names.grep(* ne 'Str'), '**').List) }).eager.List).item }).eager).List;
sub values(@p) { @p.map({ my $n = $_; elements[@names.first($n, :k)] }).List }
law 'a list against a pattern with *, ** and things that match one element', @patterns, -> $v, $p { my $t = fits($v, $p); my \pat := values($p); ('List' => same($v.List ~~ pat, $t), 'Array' => same([$v.list] ~~ pat, $t), '!~~' => same($v.List !~~ pat, !$t)) };
law 'the same of 1, 2, 3, 4 as it is written', [1], -> $ { my \v = (1, 2, 3, 4); so ((v ~~ (*, **)), (v ~~ (**, *)), (v ~~ (1, **)), (v ~~ (1, **, **)), (v ~~ (**, 4)), (v ~~ (**, **, 4)), (v ~~ (1, **, **, 3, 4)), (v ~~ (**, * == 3, **)), (v ~~ (**, **, /3/, **, **)), (v ~~ (**, 1, |((* > 1) xx 3))), (v ~~ (1, 2, **, **, 3, 4)), (v ~~ (**, **, 1, 2, 3, 4)), (v ~~ (1, 2, 3, 4, **, **)), (v ~~ (1, **, **, 3, { $_ > 3 }))).all
    and so none((v ~~ (*, **, 3)), (v ~~ (**, * == 5)), (v ~~ (1, /3/, **)), (v ~~ (1, **, 3)), (v ~~ (**, 5)), (v ~~ (1, 3, **))) };
law 'what is no list matches no pattern of a list, but a Range or a Seq does', (1 .. 9).list, -> $n { same($n ~~ (**, $n, **), False) && same((1 .. 10) ~~ (**, $n, **), True) && same((1 .. 10) ~~ (**, $n + 10, **), False) && same((1 .. 10).map(* + 0) ~~ (**, $n, **), True) && same([1, $n, 3] ~~ [**, $n, **], True) };
law 'strings against patterns, and numbers against patterns of strings', pairs-of(<a b c>, <a b c>), -> $x, $y { same([$x, 'b', 'c'] ~~ [**, 'b', 'c'], True) && same([$x, $y] ~~ [**, 'b'], $y eq 'b') && same([1, 2, 3] ~~ [**, 'b', 'c'], False) && same(($x, $y) ~~ ($x, $y), True) && same(($x, $y) ~~ ($y, $x), $x eq $y) && same(($x, $y) ~~ ($x,), False) && same(($x,) ~~ ($x, $y), False) };
law 'regexes, types and an empty slip as elements', [1], -> $ { same(<blah blah> ~~ (/^bl/, /ah$/), True) && same(<blah blah> ~~ (/^ah/, /ah$/), False) && same(<blah blah> ~~ (Str, Cool), True) && same(<1 2.3 4.5e6 7+8i> ~~ (Int, Rat, Num, Complex), True) && same(<1 2.3 4.5e6 7+8i> ~~ (Str, Str, Str, Str), True) && same(<1 2.3> ~~ (Rat, Int), False)
    && same((1, 2) ~~ (*, 1), False) && same((1, 2, 3) ~~ (*, *), False) && same((1, 2) ~~ (*, *, 3), False) && same([] ~~ [*], False) && same([1] ~~ [*], True) && same([] ~~ [slip], True) && same([1] ~~ [slip], False) };
law 'a lazy list matches only itself, and nobody waits for its end', (1 .. 6).list, -> $n { my $same := [$n ... *]; my @l = 1 .. $n; ('arrays' => same([$n ... *] ~~ ($n ... *), False) && same([1, 2] ~~ [$n ... *], False) && same([$n ... *] ~~ [1, 2], False) && same($same ~~ $same, True),
    'Seqs' => same(@l.Seq ~~ @l.Seq, True) && same(@l.Seq ~~ (|@l, 0).Seq, False) && same(@l.Seq.lazy ~~ @l.Seq, False) && same(@l.Seq ~~ @l.Seq.lazy, False) && same(@l.Seq.lazy ~~ @l.Seq.lazy, False)) };

# Ranges against ranges. The left one lies inside the right one; a string on the right makes it an order of strings.
sub made($a, $b, $how) { $how eq '..' ?? ($a .. $b) !! $how eq '..^' ?? ($a ..^ $b) !! $how eq '^..' ?? ($a ^.. $b) !! ($a ^..^ $b) }
sub inside($a, $b, $f, $c, $d, $g) { ($c < $a || $c == $a && (!$g.starts-with('^') || $f.starts-with('^'))) && ($b < $d || $b == $d && (!$g.ends-with('^') || $f.ends-with('^'))) }
my @hows = <.. ..^ ^.. ^..^>;
my @kinds = ({ $_ }, *.Rat, *.Num, *.FatRat, *.Str);
law 'the excluded ends of both ranges count', (|(((2, 4), (1, 4), ('..^', '..')), ((2, 4), (1, 4), ('..', '..^')), ((2, 3), (2, 4), ('^..', '..')), ((2, 3), (2, 4), ('..', '^..')), ((2, 3), (2, 3), ('..', '^..^')), ((2, 3), (2, 3), ('^..^', '^..^'))), |triples-of(pairs-of((1 .. 3).list, (4 .. 6).list), pairs-of((1 .. 3).list, (4 .. 6).list), pairs-of(@hows, @hows))).List, -> ($a, $b), ($c, $d), ($f, $g) { same(made($a, $b, $f) ~~ made($c, $d, $g), inside($a, $b, $f, $c, $d, $g)) };
law 'ends of any kind of number, or written as strings on the left', triples-of(pairs-of((0 .. 10).list, (0 .. 10).list).grep(-> ($a, $b) { $a <= $b }).List, pairs-of((0 .. 10).list, (0 .. 10).list).grep(-> ($a, $b) { $a <= $b }).List, (^80).map({ (one-of(@kinds), one-of(@kinds), one-of(@kinds.head(4).List), one-of(@kinds.head(4).List), one-of(@hows)).item }).eager.List), -> ($a, $b), ($c, $d), ($p, $q, $r, $s, $f) {
    ($p(0) ~~ Str) != ($q(0) ~~ Str) || same(made($p($a), $q($b), $f) ~~ ($r($c) .. $s($d)), inside($a, $b, $f, $c, $d, '..')) };
law 'every range lies between -Inf and Inf; letters and NaN lie in no range of numbers', pairs-of(@i, @i), -> $a, $b { ('infinite' => same(($a .. $b) ~~ (-1/0 .. 1/0), True) && same((0/0 .. 0/0) ~~ (-1/0 .. 1/0), True), 'none' => $a > $b || same((0/0 .. 0/0) ~~ ($a .. $b), False) && same(('a' .. 'z') ~~ ($a .. $b), False), 'a number' => same((1 .. Inf) ~~ 1/0, True) && same((2 .. 4) ~~ 3, True) && same((5 .. 6) ~~ 5, False)) };
my @marks = <a b c z aa bb ♥ ♦ ♤ ♥0 ♦3 ♤0>;
law 'ranges of strings, by the order of strings', (|(|((<b c>, <a z>), (<aa bb>, <a z>), (<♥ ♦>, <♥ ♦>), (<♥0 ♦3>, <♥0 ♦3>), (<a z>, <b c>), (<aa bb>, <b z>), (<♤ ♦>, <♥ ♦>), (<♤0 ♦3>, <♥0 ♦3>)).map({ (|$_, 1) })), |triples-of(pairs-of(@marks, @marks).grep(-> ($a, $b) { $a le $b }).List, pairs-of(@marks, @marks).grep(-> ($a, $b) { $a le $b }).List, [1])).List, -> ($a, $b), ($c, $d), $ { same(($a .. $b) ~~ ($c .. $d), $c le $a && $b le $d) };
law 'a range of numbers against a range that starts with a string is compared as strings', (|(|((10, 30) X (({ $_ }, { $_ }), ({ $_ }, *.FatRat), ({ $_ }, *.Num), ({ $_ }, *.Rat), (*.Num, { $_ }), (*.FatRat, *.FatRat), (*.Rat, *.Num), (*.Num, *.Rat))).map(-> ($b, $k) { (0, $b, $k) })), |triples-of((0, 1, 2, 3, 10, 30), (0, 1, 2, 3, 10, 30), pairs-of(@kinds.head(4).List, @kinds.head(4).List))).List, -> $a, $b, ($p, $q) { $a > $b || same(($p($a) .. $q($b)) ~~ ('0' .. $q(3)), '0' le "$a" && "$b" le '3') };

# Signatures. One matches another when the other takes every call that it takes.
my @parameters = ('', 'Int', 'Str', 'Any', 'Int, Str', 'Int, Str $?', 'Int, Int', 'Any, Any', 'Any $x, Any $y?', '*@', 'Int, *@', 'Any, *@', '|', '$, |', 'Int @x, Any $b, Rat $n?, *@', 'Int @, Str $, Rat, Str', 'Str, Str', 'Str $a, Str $b?', ':$x', ':$x!', 'Int :$x!', ':$x, :$y', ':$x, *%', '*%', 'Int, *%', 'Int, Any :$x!, Str :$y', 'Int, :$x', '*@, *%', 'Any $x, :$foo!', 'Any $, :$foo').List;
my @signatures = EVAL '(' ~ @parameters.map({ ":($_)" }).join(', ') ~ ')';
my @takers = EVAL '(' ~ @parameters.map({ "(sub ($_) \{ 1 \})" }).join(', ') ~ ')';
my Int @ints = 1, 2;
my @calls = ((), (1,), ('a',), (1.5,), (1, 1), (1, 'a'), ('a', 'a'), ('a', 1), (1.5, 1.5), (1, 'a', 2), (@ints, 'a', 1.5, 'b'), (@ints, 'a', 1.5), (@ints, 1)).map(-> $p { slip(({}, { x => 1 }, { x => 'a' }, { y => 1 }, { x => 1, y => 'a' }, { x => 'a', y => 1 }, { z => 1.5 }, { foo => 1 }, { x => 1, z => 'q' }).map(-> $n { Capture.new(:list($p.List), :hash($n)) })) }).List;
my @taken = @takers.map(-> &f { @calls.map(-> $c { so try { f(|$c); True } }).List }).List;
# Two optional names that differ are left out: what one of them says of the other is not laid down.
my @sides = (^@parameters X ^@parameters).map(*.List).grep(-> ($i, $j) { !(@parameters[$i] eq 'Int, :$x' && @parameters[$j] eq 'Any $, :$foo') }).List;
law 'a signature matches another one that takes all its calls', @sides, -> $i, $j { my $t = !(^@calls).first({ @taken[$i][$_] && !@taken[$j][$_] }).defined; same(@signatures[$i] ~~ @signatures[$j], $t) && same(@signatures[$i] !~~ @signatures[$j], !$t) };
# Parameters with a signature of their own: the outer type, whether named, and what is inside. Wider ones on the right.
my @outer = ('', 'Int', 'Any');
my @inner = ('', '($, $)', '($y, Str $z)', '(Int $f, Any $k)', '(Str $f, Str $k)', '(Str $g, Any $i)', '($l, Int $r)');
my %in-types = '($, $)' => ('', ''), '($y, Str $z)' => ('', 'Str'), '(Int $f, Any $k)' => <Int Any>, '(Str $f, Str $k)' => <Str Str>, '(Str $g, Any $i)' => <Str Any>, '($l, Int $r)' => ('', 'Int');
sub wider($a, $b) { $b eq $a || $b eq '' || $b eq 'Any' && $a ne '' }                 # no type is Mu
my @nested = (@outer X @inner).map(*.List).List;
my %positional = @nested.map(-> ($o, $i) { "$o|$i" => EVAL ":($o \$x $i)" });
my %by-name = @nested.map(-> ($o, $i) { "$o|$i" => EVAL ":($o :\$x $i)" });
law 'a parameter with a signature of its own matches one that is wider outside and inside', pairs-of(@nested, @nested), -> ($o, $i), ($p, $j) { my $t = wider($o, $p) && ($j eq '' || $i ne '' && so (%in-types{$i}.list Z %in-types{$j}.list).map(-> ($x, $y) { wider($x, $y) }).all);
    ('positional' => same(%positional{"$o|$i"} ~~ %positional{"$p|$j"}, $t), 'named' => same(%by-name{"$o|$i"} ~~ %by-name{"$p|$j"}, $t), 'slurpies take both' => same(%positional{"$o|$i"} ~~ :(*@), True) && same(%positional{"$o|$i"} ~~ :(|), True) && same(%by-name{"$o|$i"} ~~ :(*%), True) && same(%by-name{"$o|$i"} ~~ :(|), True)) };
law 'names inside names, and an array parameter taken apart', [1], -> $ { same(:(:a($x), :b($y)) ~~ :(:a(:b(:c($x)))), False) && same(:(:a($x)) ~~ :(:a(:b(:c($x)))), True) && same(:(:$a ($, $)) ~~ :(:$b ($, $)), False) && same(:(@ (Complex, Str, Int)) ~~ :([Any, Str, Numeric]), True) && same(:(@ (Complex, Int, Int)) ~~ :([Any, Str, Numeric]), False) };
my %code = (<Str Int> X <Bool Str>).map(-> ($p, $r) { "$p $r" => EVAL ":(\&f:($p --> $r))" });
law 'a code parameter with a signature matches the same signature only', pairs-of(%code.keys.sort.List, %code.keys.sort.List), -> $a, $b { same(%code{$a} ~~ %code{$b}, $a eq $b) && same(:(&foo:(Str --> Bool)) ~~ :(&bar:(Str --> Bool)), True) };
law 'the empty signature matches no signature with a parameter, and is matched by none, optional or raw', (:(Int --> Int), :(Int), :($T? is raw), :($T? is raw = Mu), :($T? is raw where $T =:= $T.WHAT = Mu), :(:$T? is raw), :(:$T? is raw = Mu), :(:$T? is raw where $T =:= $T.WHAT = Mu)), -> $s { same($s ~~ :(), False) && same(:() ~~ :(), True) && same(:() ~~ :(Int), False) && same(:() ~~ :($x), False) };
law 'things that are no Capture match a signature by their parts', pairs-of((1, 2, 3), (2, 3, 5)), -> $n, $d { my $g = $n gcd $d; my $half = $n / $d; my %h = a => $n, b => 'meows';
    ('an Int' => same($n ~~ :(Int), False), 'a Set' => same(set(<a b>) ~~ :(:$a where .so, :$b where .so), True) && same(set(<a c>) ~~ :(:$a where .so, :$b! where .so), False), 'a List' => same(($n, $d, :42c) ~~ :($x where 1, $y where 2, :$c where 42), $n == 1 && $d == 2), 'a Hash' => same(%h ~~ :(Int :$a where 2, Str :$b where 'meows'), $n == 2) && same(%h ~~ :(Str :$a, Str :$b), False),
     'a Rat' => same($half ~~ :(Int :$numerator where 1, Int :$denominator where 2), $n div $g == 1 && $d div $g == 2)) };
law 'a hash picks its candidate by named parameters, their types and conditions', (42, 41, 'moja draha', 1.5), -> $v { my sub pick-drink($x) { given $x { when :(:$a! where 42) { 'pivo' }; when :(:$a! where 'moja draha') { 'slivovica' }; when :(Int :$a!) { 'voda' }; default { 'nic' } } }; my %h = a => $v; same-str(pick-drink(%h), $v eq '42' ?? 'pivo' !! $v eq '41' ?? 'voda' !! $v ~~ Str ?? 'slivovica' !! 'nic') };
law 'a signature with a slurpy hash matches a bare |', [1], -> $ { my sub f($a, *%_) { }; my sub g($a, :$b!) { }; same(&f.signature ~~ :($, |), True) && same(&g.signature ~~ :($, |), True) && same(&f.signature ~~ :($, $, |), False) };

done-laws;
