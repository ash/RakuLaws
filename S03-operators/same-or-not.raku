# Laws behind roast/S03-operators/equality.t, value_equivalence.t, eqv.t, identity.t and reduce-le1arg.t: what is the same is known from how it was made,
# each value twice over and no two kinds alike; and what an operator gives when it has fewer than two sides.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub is(Mu $got, $want) { same($got, ?$want) }
# Every two of a list of makers: the same place is the same value, made afresh; another place is another value.
sub each-two(@makers) { my @r; for @makers.kv -> $i, &p { for @makers.kv -> $j, &q { @r.push: (&p, &q, "$i" eq "$j") } }; @r.List }

my @values = { 0 }, { 1 }, { 2 }, { 42 }, { 1.0 }, { 1e0 }, { "1" }, { 4 }, { 5 }, { 4.0 }, { '4' }, { 'a' }, { "abc" }, { "ABC" }, { '' }, { 1/2 }, { 3/2 }, { 0.5e0 }, { 1.5e0 }, { True }, { False }, { Any }, { Int }, { Cool }, { <1> }, {; 1 => 2 }, { 1 .. 2 }, { 2 + 3i };
law 'two values are === and eqv when they are one value of one type, however they were made', each-two(@values), -> &p, &q, $one { my Mu $a = p(); my Mu $b = q(); my Mu $c = p();
    ('===' => is(p() === q(), $one), '!===' => is(p() !=== q(), !$one), 'eqv' => is(p() eqv q(), $one), '!eqv' => is(p() !eqv q(), !$one), '!=:=' => $one || p().WHAT !=== Int || q().WHAT !=== Int || !p().defined || !q().defined || is(p() !=:= q(), True), 'variables' => is($a === $b, $one) && is($a eqv $b, $one), 'with itself' => is($a === $a, True) && is($a eqv $a, True) && is($a === $c, True)) };
law 'a value that was worked out is === the one that was written', ((1, 1, 2), (2, 3, 5), (20, 22, 42), (0, 0, 0)).List, -> $a, $b, $sum { ('Int' => is($a + $b === $sum, True) && is($a + $b !=== $sum, False), 'Rat' => is($a / 2 + $b / 2 === $sum / 2, True), 'Str' => is(~($a + $b) === ~$sum, True), 'another' => is($a + $b === $sum + 1, False)) };

law 'type objects are the same when they have one name', each-two(({ Any }, { Mu }, { Cool }, { Int }, { Array }, { Any.new.WHAT })[^5]), -> &p, &q, $one { my Mu $a = p(); my Mu $b = q(); ('===' => is(p() === q(), $one) && is($a === $b, $one), '!===' => is(p() !=== q(), !$one), 'eqv' => is(p() eqv q(), $one)) };

my $kept = ["arr"];
my @structures = { [1, 2, 3] }, { (1, 2, 3) }, { [4, 5, 6] }, { [] }, { () }, { ().Seq }, { (1, 2) }, { (1, 2).Seq }, { [1, 2] }, { (0, 2) }, { %(a => 1) }, { %(a => 2) }, { %(a => 1, b => 2) }, { %(a => 2, b => 1) }, { %(x => [1, {y => 2}]) }, { [1, [2, 3]] }, { [[1, 2], 3] },
    { Set.new(42) }, { SetHash.new(42) }, { Set.new(<42>) }, { Set.new('42') }, { Bag.new(42) }, { Set.new(1, "a", Cool, $kept) }, {; a => 1 }, {; a => 2 }, { \(1, 2) }, { 1 .. 3 };
law 'two structures are eqv when they were written alike, and none is eqv to one of another kind', each-two(@structures), -> &p, &q, $one { ('eqv' => is(p() eqv q(), $one), '!eqv' => is(p() !eqv q(), !$one)) };
law 'the order in which a hash was filled does not count', (<a b>, <a b c>, <x y z w>, ('k',)).List, -> @k { my %p = @k.map({ $_ => .ord }); my %q = @k.reverse.map({ $_ => .ord }); ('eqv' => is(%p eqv %q, True), 'one value other' => do { %q{@k[0]} = 0; is(%p eqv %q, False) }) };
law 'an endless Seq is not eqv to the List of the same numbers', (1, 5, 0).List, -> $n { my $s = ($n … ∞); my $l = ($n … ∞).List; ('Seq first' => is($s eqv $l, False), 'List first' => is($l eqv ($n … ∞), False)) };
law 'references to arrays are eqv to themselves, and after binding one array to the other they are one', ((1, 2, 3), (), ('a',), (4, 5)).List, -> @l { my @a = @l; my @b = @l; no worries; my $own = (\@a eqv \@a) === True && (\@b eqv \@b) === True; @a := @b; ('own' => $own, 'bound' => is(\@a eqv \@b, True) && is(@a =:= @b, True)) };

# One container, or two.
my class Thing { has $!a }
law 'two names are =:= when one is bound to the other, whatever they hold', (1, 3, 42, 'a', Any, Int, Thing.new, [1, 2]).List, -> $v { my $foo = $v; my $bar = $v; my $copy = $foo; my $bound := $foo; my ($p, $q, $r); my @a = $v, $v; my @b = $v, $v; my $test = sub { $foo =:= @_[0] }; my $scalar = -> $arg is rw { $foo =:= $arg };
    ('itself' => is($foo =:= $foo, True) && is($bar =:= $bar, True), 'another with the same value' => is($foo =:= $bar, False) && is($foo =:= $copy, False) && is($foo !=:= $bar, True), 'bound' => is($foo =:= $bound, True) && is($bound =:= $foo, True) && is($bound =:= $bound, True),
     'nothing in them' => is($p =:= $q, False) && is($p =:= $r, False), 'elements' => is(@b[1] =:= @a[1], False) && is(@a[1] =:= @a[1], True) && is(@a[0] =:= @a[1], False), 'given to a sub' => is($test($bar), False) && is($scalar($bar), False) && is($scalar($foo), True) && is($scalar($bound), True),
     'bound later' => do { $bar := $foo; is($foo =:= $bar, True) && is($scalar($bar), True) }, 'the type' => is($foo =:= $foo || $foo.WHAT =:= $foo.WHAT, True)) };

# Fewer than two sides.
my @relations = '==', '!=', '===', 'eqv', 'eq', 'ne', 'before', 'after', '~~', '=:=', '<', '<=', '>', '>=', 'lt', 'le', 'gt', 'ge';
my %called = @relations Z=> EVAL('(' ~ @relations.map(-> $op { my $name = $op ~~ /<[<>]>/ ?? "infix:«$op»" !! "infix:<$op>"; "(\&$name, \&[$op]).item" }).join(', ') ~ ')');
my @all = |@relations, |<!== !eq !=== !eqv !=:= !~~>; my %reduced = @all Z=> EVAL('(' ~ @all.map(-> $op { "(-> \{ [$op] () }, -> \$x \{ [$op] \$x }).item" }).join(', ') ~ ')');
law 'a relation that has one side or none holds', (@relations X (0, 42, 3, False, 'a')).List, -> $op, $x { my (&f, &g) := %called{$op}.list;
    ('( )' => $op eq '~~' || is(f(), True), '( x )' => $op eq '~~' || is(f($x), True), '&[op]' => $op eq '~~' || is(g(), True) && is(g($x), True), 'reduced over nothing' => is(%reduced{$op}[0](), True), 'over one' => is(%reduced{$op}[1]($x), True)) };
law 'and so does its opposite', (<!== !eq !=== !eqv !=:= !~~> X (3, 'a')).List, -> $op, $x { ('over nothing' => is(%reduced{$op}[0](), True), 'over one' => is(%reduced{$op}[1]($x), True)) };
my @neutral = ('+', Int, 'r', (5, -3, 2.5, 10 ** 30)), ('-', Int, 'r', (5, -3, 2.5)), ('*', Int, 'r', (5, -3, 2.5)), ('**', Int, 'r', (5, -3, 2.5)), ('+&', Int, 'r', (5, -3, 2 ** 70)), ('+|', Int, 'r', (5, -3, 2 ** 70)), ('+^', Int, 'r', (5, -3)), ('~', Str, 'r', ('a', 'bc', '')), ('~|', Str, 'r', ('a', 'bc')), ('~^', Str, 'r', ('a', 'bc')),
    ('&&', Bool, 'l', (1, 0, 'a', Any)), ('||', Bool, 'l', (1, 0, 'a', Any)), ('^^', Bool, 'l', (1, 'a')), ('//', Any, 'l', (1, 0, 'a')), ('?&', Bool, 'r', (True, False)), ('?|', Bool, 'r', (True, False)), ('?^', Bool, 'r', (True, False)), ('min', Num, 'r', (5, -3, 'a')), ('max', Num, 'r', (5, -3)), (',', List, '', ());
law 'what an operator gives over nothing is its neutral element: beside it every value stays as it was', @neutral, -> $op, $type, $side, $samples { my Mu $e = EVAL "[$op] ()"; my &f = EVAL "\&[$op]"; my &b = EVAL "-> \\a, \\b \{ a $op b }";
    ('type' => $e.WHAT === $type.WHAT, 'called' => same-str(f().raku, $e<>.raku), 'value stays' => so($samples.map({ $side eq 'r' ?? b($_, $e) === $_ !! b($e, $_) === $_ }).all), 'the empty list' => $op ne ',' || $e.elems == 0) };
law 'an operator without a neutral element gives nothing defined', ('/', '%', 'x', 'xx', '+<', '+>', '~&').List, -> $op { my $r = try EVAL "[$op] ()"; is($r.defined, False) };
law 'an operator over one thing gives that thing', (('**', 2), ('*', 41), ('+', -7), ('-', 5), ('~', 'towel'), ('+&', 6), ('+|', 6), ('min', 3), ('max', 3), ('&&', 0), ('||', 0), ('//', 8), ('^^', 9)).List, -> $op, $x { same(EVAL("[$op] (my \$ = {$x.raku})"), $x) };
law 'a junction over nothing is that of no values', (('&', all()), ('|', any()), ('^', one())).List, -> $op, Mu $want { same-str(EVAL("[$op] ()").raku, $want.raku) };

done-laws;
