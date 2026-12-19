# Laws behind roast/S03-operators/equality.t, eqv.t, identity.t and value_equivalence.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = flat ints(:n(80)), rats(:n(80));
my @f = finite-nums(:n(80));
my @s = strings(:n(80));
my @lists = int-lists;

# == and eq.
law '== is reflexive and symmetric',       pairs-of(@x, @x), -> $a, $b { $a == $a && same($a == $b, $b == $a) };
law '== is transitive',                    triples-of((-3 .. 3).list, (-3.0, -1.0, 0.0, 1.0, 2.0, 3.0), (-2e0, 0e0, 1e0, 3e0)), -> $a, $b, $c { !($a == $b && $b == $c) || $a == $c };
law 'a == b iff a - b == 0',               pairs-of(@x, @x), -> $a, $b { same($a == $b, $a - $b == 0) };
law '!= and !== are the negation of ==',   pairs-of((flat @x, @f, NaN), (flat @x, @f, NaN)), -> $a, $b { same($a != $b, !($a == $b)) && same($a !== $b, !($a == $b)) };
law 'eq is reflexive, symmetric, and is equality of code points', pairs-of(@s, @s), -> $a, $b {
    $a eq $a && same($a eq $b, $b eq $a) && same($a eq $b, $a.NFC.list eqv $b.NFC.list) };
law 'ne and !eq are the negation of eq',   pairs-of(@s, @s), -> $a, $b { same($a ne $b, !($a eq $b)) && same($a !eq $b, !($a eq $b)) };
law 'a copy of a string is eq to it',      @s, -> $a { my $b = $a.comb.join; $b eq $a && $a eq "$a" && $a eq $a ~ '' };
law 'numbers that are == can differ as strings; eq compares the strings', (-500 .. 500).list, -> $a {
    $a == $a.Rat && $a == $a.Num && $a eq ~$a && same($a eq $a.Rat, ~$a eq ~$a.Rat) };
law 'NaN is not == to itself',             [NaN], -> $a { !($a == $a) && $a != $a && $a === $a && $a eqv $a };

# ===: the same type and the same value.
law '=== holds for a value and itself',    (flat @x, @f, @s), -> $a { $a === $a };
law 'equal Ints, Rats, Nums and Strs made separately are ===', pairs-of((-300 .. 300).list, (1 .. 30).list), -> $a, $b {
    ('Int' => ($a + $b) === ($b + $a), 'Rat' => ($a / $b) === (($a * 3) / ($b * 3)), 'Num' => ($a.Num + 0.5e0) === (0.5e0 + $a.Num),
     'Str' => ($a ~ 'x' ~ $b) === ("$a" ~ "x$b")) };
law '=== agrees with == on values of one type', pairs-of((-5 .. 5).list, (-5 .. 5).list), -> $a, $b {
    same($a === $b, $a == $b) && same($a.Rat === $b.Rat, $a == $b) && same($a.Num === $b.Num, $a == $b) && same(~$a === ~$b, $a == $b) };
law '=== tells types apart',               (-300 .. 300).list, -> $a {
    !($a === $a.Rat) && !($a === $a.Num) && !($a === ~$a) && !($a.Rat === $a.Num) && $a !=== $a.Rat };
law '!=== is the negation of ===',         pairs-of((1, 1.0, 1e0, '1', True, Int, Any, 'a'), (1, 1.0, 1e0, '1', True, Int, Any, 'a')), -> $a, $b { same($a !=== $b, !($a === $b)) };
law 'two Arrays with the same elements are not ===, an Array is === itself', @lists, -> @a { my @b = @a.list; @a === @a && !(@a === @b) };
law 'type objects are === to themselves only', pairs-of((Int, Str, Any, Mu, Num, Rat, Array, Hash, Bool), (Int, Str, Any, Mu, Num, Rat, Array, Hash, Bool)), -> $a, $b {
    same($a === $b, $a.^name eq $b.^name) };
law 'Pairs and Sets and Ranges are values', pairs-of((1 .. 4).list, (1 .. 4).list), -> $a, $b {
    ('Pair' => same(($a => 1) === ($b => 1), $a == $b), 'Set' => same(set($a, 7) === set(7, $b), $a == $b), 'Range' => same((0 .. $a) === (0 .. $b), $a == $b)) };
law 'a === b iff a.WHICH eq b.WHICH',      pairs-of((1, 1.0, 1e0, '1', True, Int, 'a', 2, <1/2>, 0.5, (1 => 2), (1 => 2)), (1, 1.0, 1e0, '1', True, Int, 'a', 2, <1/2>, 0.5, (1 => 2))), -> $a, $b {
    same($a === $b, $a.WHICH eq $b.WHICH) };

# eqv: the same structure, types and values.
law 'eqv holds for a list and its copy',   @lists, -> @a { my @b = @a.list; @a eqv @b && @a.List eqv @b.List && @a eqv [|@a] };
law 'eqv is symmetric, and is equality of the elements', pairs-of(@lists, @lists), -> @a, @b {
    same(@a eqv @b, @b eqv @a) && same(@a eqv @b, +@a == +@b && so all(@a Z== @b)) };
law 'eqv tells a List from an Array, and types of numbers', @lists, -> @a { !(@a eqv @a.List) && !(@a.List eqv @a.Seq) && (@a.List eqv @a.List) };
law 'eqv on numbers and strings is ===',   pairs-of((1, 1.0, 1e0, '1', 2, 2.0, 'a', <1/2>, 0.5, 0.5e0, -0e0, 0e0, 0), (1, 1.0, 1e0, '1', 2, 2.0, 'a', <1/2>, 0.5, 0.5e0, -0e0, 0e0, 0)), -> $a, $b {
    same($a eqv $b, $a === $b) };
law 'values that are eqv write the same .raku', pairs-of(@lists, @lists), -> @a, @b { same(@a eqv @b, @a.raku eq @b.raku) };
law 'eqv on nested structures goes all the way down', pairs-of(@lists, @lists), -> @a, @b {
    my $p = [@a, { k => @b.List }, (1, [@a.elems])]; my $q = [[@a.list], { k => @b.List }, (1, [@a.elems])]; my $r = [[@a.list], { k => (|@b, 0) }, (1, [@a.elems])];
    $p eqv $q && !($p eqv $r) };
law 'eqv on Hashes ignores the order of insertion', @lists, -> @a { my %p; my %q; %p{$_} = $_ * 2 for @a; %q{$_} = $_ * 2 for @a.reverse; %p eqv %q };
law 'eqv on Pairs, Ranges and Sets',       pairs-of((1 .. 4).list, (1 .. 4).list), -> $a, $b {
    ('Pair' => same(($a => 'v') eqv ($b => 'v'), $a == $b), 'Range' => same((0 .. $a) eqv (0 .. $b), $a == $b), 'exclusive Range' => !((0 .. $a) eqv (0 ..^ $a)),
     'Set' => same(set($a, 9) eqv set(9, $b), $a == $b)) };
law '!eqv is the negation of eqv',         pairs-of(@lists, @lists), -> @a, @b { same(@a !eqv @b, !(@a eqv @b)) };
law 'a === b implies a eqv b implies a == b, for numbers', pairs-of((1, 1.0, 1e0, 2, 2.0, 2e0, 0.5, <1/2>), (1, 1.0, 1e0, 2, 2.0, 2e0, 0.5, <1/2>)), -> $a, $b {
    (!($a === $b) || $a eqv $b) && (!($a eqv $b) || $a == $b) };

# =:= : the same container.
law 'a variable is =:= itself, and not another with the same value', @x, -> $v { my $a = $v; my $b = $v; $a =:= $a && !($a =:= $b) };
law 'binding makes two names one container; assignment does not', @x, -> $v { my $a = $v; my $b := $a; my $c = $a;
    $b =:= $a && $a =:= $b && !($c =:= $a) && $b === $a };
law 'what is bound changes together',      pairs-of(@x, @x), -> $v, $w { my $a = $v; my $b := $a; $b = $w; $a === $w && $a =:= $b };
law 'array elements are containers of their own', @lists.grep(*.elems > 1).list, -> @a { my @b = @a.list;
    @b[0] =:= @b[0] && !(@b[0] =:= @b[1]) && !(@b[0] =:= @a[0]) && (my $e := @b[1]) =:= @b[1] };
law '!=:= is the negation of =:=',         @x, -> $v { my $a = $v; my $b := $a; my $c = $v; !($a !=:= $b) && $a !=:= $c };
law 'values without containers are =:= when they are the same object', (-5 .. 5).list, -> $v { my \a = $v; my \b = a; a =:= b && Int =:= Int && !(Int =:= Str) };

done-laws;
