# Laws behind roast/S03-junctions/autothreading.t, boolean-context.t and misc.t:
# what is called, how often and with what, when a junction is an argument, an invocant, the thing called or a condition.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = (-5 .. 5).list;
my @ne = int-lists(:n(120), :max(5)).grep(*.elems).List;
my @kind = <any all one none>;
my @words = lists-of(<foo bar boo of f abcd qwebdd camel>, :n(60), :max(4)).grep(*.elems).List;
sub junction($kind, @v) { $kind eq 'any' ?? any(@v) !! $kind eq 'all' ?? all(@v) !! $kind eq 'one' ?? one(@v) !! none(@v) }
sub holds($kind, $hits, $n) { $kind eq 'any' ?? $hits > 0 !! $kind eq 'all' ?? $hits == $n !! $kind eq 'one' ?? $hits == 1 !! $hits == 0 }
# A nested junction described by a tree: a value, or a kind and its parts. The text is what .raku of the junction must be.
sub tree($depth, &leaf) { $depth && rnd(3) ?? (one-of(@kind), (^(1 + rnd(3))).map({ tree($depth - 1, &leaf) }).eager.List).item !! leaf() }
sub grow($t) { $t ~~ List ?? junction($t[0], $t[1].map({ my Mu $j = grow($_); $($j) }).List) !! $t }
sub text($t, &show = *.raku) { $t ~~ List ?? "$t[0]\(" ~ $t[1].map({ text($_, &show) }).join(', ') ~ ')' !! show($t) }
sub leaves($t) { $t ~~ List ?? $t[1].map({ |leaves($_) }).List !! ($t,) }
my @mixed = (^120).map({ my $t; repeat { $t = tree(2, { rnd(2) ?? rnd(9) !! one-of(<a b c>).Str }) } until $t ~~ List; $t }).List;

# Methods and candidates.
law 'a method called with a junction is called for every value, and the shape stays', @mixed, -> $t { my class Counter { has $.count = 0; method test($v) { $!count++; $v } }; my $o = Counter.new; my Mu $r = $o.test(grow($t)); equal($o.count, +leaves($t)) && same-str($r.raku, text($t)) };
law 'of a multi every value finds its own candidate', @mixed, -> $t { my %n = :0Int, :0Str, :0two; my multi pick-one(Int $v) { %n<Int>++; $v }; my multi pick-one(Str $v) { %n<Str>++; $v }; my multi pick-one(Str $v, Str $w) { %n<two>++; $v }
    my class Multi { multi method go(Int $v) { %n<Int>++; $v }; multi method go(Str $v) { %n<Str>++; $v }; multi method go(Str $v, Str $w) { %n<two>++; $v } }; my $ints = +leaves($t).grep(Int); my $strs = leaves($t) - $ints;
    my Mu $r = pick-one(grow($t)); my $sub = ($r.raku, %n.clone); %n = :0Int, :0Str, :0two; my Mu $s = Multi.new.go(grow($t)); my $method = ($s.raku, %n.clone); %n = :0Int, :0Str, :0two; my $plain = pick-one('a');
    ('sub' => same-str($sub[0], text($t)) && alike($sub[1], %(Int => $ints, Str => $strs, two => 0)), 'method' => same-str($method[0], text($t)) && alike($method[1], %(Int => $ints, Str => $strs, two => 0)), 'a plain value' => $plain eq 'a' && alike(%n, %(:0Int, :1Str, :0two))) };
law 'of a multi with two parameters every pair finds its candidate', pairs-of(@words, @words), -> $p, $q { my $n = 0; my $other = 0; my multi pair-up(Str $v, Str $w) { $n++; "$v $w" }; my multi pair-up($v) { $other++ }; my class Multi { multi method go(Str $v, Str $w) { $n++; "$v $w" }; multi method go($v) { $other++ } }
    pair-up(any($p.list), all($q.list)); my $subs = $n; Multi.new.go(any($p.list), all($q.list)); equal($subs, $p * $q) && equal($n, 2 * $p * $q) && equal($other, 0) };
law 'a method called on a junction of objects is called on each, whatever its class', @mixed, -> $t { my %n = :0Int, :0Str; my class OfInt { has $.v; method a($w = '') { %n<Int>++; $!v }; method twice { 2 * $!v } }; my class OfStr { has $.v; method a($w = '') { %n<Str>++; $!v }; method twice { $!v x 2 } }
    my &wrap = -> $u { $u ~~ List ?? ($u[0], $u[1].map({ wrap($_) }).List).item !! $u ~~ Int ?? OfInt.new(v => $u) !! OfStr.new(v => $u) }; my &twice = -> $u { $u ~~ List ?? ($u[0], $u[1].map({ twice($_) }).List).item !! $u ~~ Int ?? 2 * $u !! $u x 2 };
    my Mu $j = grow(wrap($t)); my Mu $r = $j.a; my $ints = +leaves($t).grep(Int); my $strs = leaves($t) - $ints; my $once = alike(%n, %(Int => $ints, Str => $strs)); $j.a(any('a', 'b', 'c'));
    ('each once' => $once && same-str($r.raku, text($t)), 'with a junction as argument' => alike(%n, %(Int => 4 * $ints, Str => 4 * $strs)), 'result' => same-str($j.twice.raku, text(twice($t)))) };

# Several arguments, by position and by name.
law 'three junctions: every combination once', triples-of(@ne, @ne, @ne, :n(100)), -> $p, $q, $r { my @seen; my &see = sub ($a, $b, $c) { @seen.push("$a $b $c"); $a * 100 + $b * 10 + $c }; my Mu $answer = see(any($p.list), any($q.list), any($r.list)); my @want = ($p.list X $q.list X $r.list).map(*.join(' '));
    alike(@seen.sort.List, @want.sort.List) && ?($answer == $p[0] * 100 + $q[*-1] * 10 + $r[0]) };
law 'a puzzle solved by trying everything: a + b = 10a + c', [1], -> $ { my $n = 0; my sub is-it($a, $b, $c) { $n++; $a != $b && $b != $c && $a != $c && $a * 10 + $c == $a + $b ?? "$a + $b = $a$c" !! () }; my Mu $r = is-it(any(1 .. 2), any(7 .. 9), any(0 .. 6)); equal($n, 42) && ?($r eq '1 + 9 = 10') && !($r eq '1 + 8 = 9') };
law 'junctions in named arguments: every combination once, of a sub, a multi and a method', triples-of(@ne, @ne, (1, 'a')), -> $p, $q, $first { my @seen; my $ints = 0; my $strs = 0; my &single = sub ($a, :$b, :$c) { @seen.push("$a $b $c") }; my multi named(Int $a, :$b, :$c) { $ints++; @seen.push("$a $b $c") }; my multi named(Str $a, :$b, :$c) { $strs++; @seen.push("$a $b $c") }
    my class Named { method go($a, :$b, :$c) { @seen.push("$a $b $c") } }; my @want = ($p.list X $q.list).map({ "$first $_.join(' ')" }).sort; single($first, c => any($q.list), b => any($p.list)); my $one = @seen.sort.List; @seen = (); Named.new.go($first, c => all($q.list), b => any($p.list)); my $two = @seen.sort.List; @seen = (); named(1 & 'a', c => any($q.list), b => $p[0]);
    ('sub' => alike($one, @want.List), 'method' => alike($two, @want.List), 'multi' => equal($ints, +$q) && equal($strs, +$q) && alike(@seen.sort.List, (<1 a> X $q.list).map({ "$_[0] $p[0] $_[1]" }).sort.List)) };
law 'a parameter with only a name threads too, and gives a junction', pairs-of(@kind, @ne), -> $k, $l { my sub foo(Int :$n) { $n }; my Mu $r = foo(n => junction($k, $l.list)); $r ~~ Junction && same-str($r.raku, text(($k, $l.list.List))) };
law 'an array parameter threads over a junction of arrays', (|(|@kind.map({ ($_, (2, 3), (4, 5, 6)) })), |triples-of(@kind, @ne, @ne)).List, -> $k, $p, $q { my sub my-elems(@a) { @a.elems }; my Mu $r = my-elems(junction($k, ([$p.list], [$q.list]))); same-str($r.raku, "$k\({+$p}, {+$q})") && (^7).map(-> $n { same(?($r == $n), holds($k, ($p == $n) + ($q == $n), 2)) }).all.so };
law 'a block with an Any parameter threads, one without a type does not', lists-of(@ne, :n(60), :max(4)), -> $l { my $any = 0; my $bare = 0; for $l.map({ any(.list) }) -> Any $x { $any++ }; for $l.map({ any(.list) }) -> $x { $bare++ }; equal($any, $l.map(*.elems).sum) && equal($bare, +$l) };
law 'an operator of one\'s own with Mu parameters gets the junction whole, others get every value', @ne, -> $l { my $n = 0; my $m = 0; sub infix:<whole>(Mu $a, Mu $b) { $n++; $b ~~ Junction }; sub infix:<each>($a, $b) { $m++; True }; my $r = 1 whole any($l.list); my Mu $s = 1 each any($l.list); same($r, True) && equal($n, 1) && equal($m, +$l) && same-str($s.raku, text(('any', (True xx $l).List))) };

# Calling a junction.
law 'calling a junction of subs calls each, with the arguments', (|(|@kind.map({ (($_, ('3', '2')), 1) }), (('any', (('all', ('3', '2')), ('one', ('4', '5')))), 1)), |pairs-of(@mixed, @x)).List, -> $t, $n { my $calls = 0; my &wrap = -> $u { $u ~~ List ?? ($u[0], $u[1].map({ wrap($_) }).List).item !! (sub ($v = '') { $calls++; "$u$v" }) }; my Mu $j = grow(wrap($t)); my Mu $bare = $j(); my $once = $calls; my Mu $with = $j($n); equal($once, +leaves($t)) && same-str($bare.raku, text($t, *.Str.raku)) && same-str($with.raku, text($t, { "$_$n".raku })) };

# Built-in routines, by junctions in any place.
my %routines = 'substr s' => (-> Mu $s { substr($s, 1, 2) }, @words), 'substr from' => (-> Mu $n { substr('abcdef', $n, 2) }, lists-of((0, 1, 2, 3), :n(20), :max(3)).grep(*.elems).List), 'substr chars' => (-> Mu $n { substr('abcdef', 1, $n) }, lists-of((0, 1, 2, 3), :n(20), :max(3)).grep(*.elems).List),
    'index in' => (-> Mu $s { index($s, 'b') }, @words), 'index of' => (-> Mu $s { index('qwebdd foo', $s) }, @words), '.starts-with' => (-> Mu $s { 'foo'.starts-with($s) }, @words), '.ends-with' => (-> Mu $s { 'foo'.ends-with($s) }, @words), '.contains' => (-> Mu $s { 'foo bar'.contains($s) }, @words), '.substr-eq' => (-> Mu $s { 'foo'.substr-eq($s) }, @words), '.uc' => (-> Mu $s { $s.uc }, @words), 'chars' => (-> Mu $s { chars($s) }, @words), 'abs' => (-> Mu $s { abs($s) }, @ne);
my %by-hand = 'substr s' => { .comb[1, 2].grep(*.defined).join }, 'substr from' => { 'abcdef'.comb[$_, $_ + 1].join }, 'substr chars' => { 'abcdef'.comb[1 .. $_].join }, 'index in' => { .comb.first('b', :k) // -1 }, 'index of' => { my $w = $_; (0 .. 10 - $w.chars).first(-> $i { 'qwebdd foo'.comb[$i ..^ $i + $w.chars].join eq $w }) // -1 }, '.starts-with' => { $_ eq 'f' | 'foo' }, '.ends-with' => { $_ eq 'foo' }, '.contains' => { $_ eq 'foo' | 'bar' | 'f' }, '.substr-eq' => { $_ eq 'f' | 'foo' }, '.uc' => { .comb.map({ chr(.ord - 32) }).join }, 'chars' => { +.comb }, 'abs' => { $_ < 0 ?? -$_ !! $_ };
my @routine-cases = (%routines.keys.sort.List X @kind).map(-> ($r, $k) { slip((^6).map({ ($r, $k, one-of(%routines{$r}[1]).list.List).item })) }).List;
law 'a built-in routine given a junction gives the junction of what it gives for each value', @routine-cases, -> $r, $k, $l { my Mu $j = %routines{$r}[0](junction($k, $l.list)); my $f = %by-hand{$r}; my @parts = $l.map({ my Mu $v = $f($_); $v ~~ Junction ?? ?$v !! $v }).map({ $r.starts-with('index') && $_ == -1 ?? 'Nil' !! .raku }); # -1 stands for not found
    $j ~~ Junction && same-str($j.raku, "$k\(@parts.join(', ')\)") };

# Conditions.
law 'an operand with a side effect is evaluated once', pairs-of(@kind, @ne), -> $k, $l { my $n = 0; my &tick = sub { $n++ }; my $r1 = ?(tick() == junction($k, $l.list)); my $n1 = $n; my $r2 = ?(junction($k, $l.list) == tick()); my $n2 = $n; my $r3 = do if tick() == 0 | 1 | 2 | 3 { 1 } else { 0 }; my $r4 = do if 1 | 2 | 3 | 4 == tick() { 1 } else { 0 };
    ('right' => same($r1, holds($k, +$l.grep(0), +$l)) && equal($n1, 1), 'left' => same($r2, holds($k, +$l.grep(1), +$l)) && equal($n2, 2), 'in an if' => equal($n, 4) && $r3 == 1 && $r4 == 1) };
law 'if, unless, while and given with a junction as condition run their block once, or not at all', (|(((1,), 1), ((1, 2), 1), ((1, 2, 3), 1), ((0, 1, 2, 3, 4), 0), ((1, 2, 3, 4, 5), 1)), |pairs-of(@ne, @x)).List, -> $l, $x { my $in = +$l.grep($x) > 0; my ($if, $mod, $un, $while, $given) = 0 xx 5; if $x == any($l.list) { $if++ }; $mod++ if $x == any($l.list); $un++ unless $x == any($l.list); while $x + $while == any($l.list) { $while++ }; given $x { when any($l.list) { $given++ }; when none($l.list) { $given-- } };
    ('if' => equal($if, +$in), 'modifier' => equal($mod, +$in), 'unless' => equal($un, +!$in), 'while' => equal($while, (0 .. 20).first({ !$l.grep($x + $_) })), 'given' => equal($given, $in ?? 1 !! -1)) };
law 'a chain of comparisons with a junction at one end', (|(((1, 2, 3), 3, 5), ((1, 2, 3), 3, 2), ((1, 2, 3, 4), 1, 4), ((1, 2, 3, 4), 1, 3)), |triples-of(@ne, @x, @x)).List, -> $l, $a, $b { my $n = +$l;
    ('left' => same(?(any($l.list) <= $a <= $b), $l.min <= $a && $a <= $b) && same(?(all($l.list) <= $a <= $b), $l.max <= $a && $a <= $b), 'middle' => same(?($a <= all($l.list) <= $b), $a <= $l.min && $l.max <= $b), 'right' => same(?($a <= $b <= any($l.list)), $a <= $b && $b <= $l.max), 'operators' => same(?(1 | 2 | 3 <= $a <= $b), 1 <= $a <= $b) && same(?($a <= 1 & 2 & 3 <= $b), $a <= 1 && 3 <= $b)) };
law 'ne and !eq of a junction are plain Bools, not eq', pairs-of(@words, <foo bar z>), -> $l, $s { my Mu $x = $s ne any($l.list); my Mu $y = $s !eq any($l.list); my Mu $z = 4 != any(1, 2, 3); my $none = !$l.grep($s); ('ne' => same($x, $none), '!eq' => same($y, $none), '!=' => same($z, True) && same(3 != any(1, 2, 3), False), 'not junctions' => !($x ~~ Junction) && !($y ~~ Junction)) };
law 'a number is prime if and only if none of 2 .. n times any of 2 .. n is it', (2 .. 40).list, -> $n { same(?(none(2 .. $n) * any(2 .. $n) == $n), !(2 .. $n - 1).grep({ $n % $_ == 0 })) };
law 'all(@x) == one(@x) if and only if no two elements are equal', lists-of((1 .. 12).list, :n(200), :max(6)), -> $l { same(?(all($l.list) == one($l.list)), +$l.unique == +$l) };

done-laws;
