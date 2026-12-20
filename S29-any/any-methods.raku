# Laws behind roast/S29-any/minpairs-maxpairs.t and deg-trans.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists.grep(*.elems).List;
my @one = 4, '5', 6e0, 7.0, Date.new(2026, 12, 19), Duration.new(42), '.'.IO, 2+3i, Version.new('1.2');

# minpairs and maxpairs
law 'minpairs are the pairs with the least value, maxpairs those with the greatest', @lists, -> $l {
    ('min' => alike($l.minpairs.List, $l.pairs.grep(*.value == $l.min).List), 'max' => alike($l.maxpairs.List, $l.pairs.grep(*.value == $l.max).List)) };
law 'for strings too',                             lists-of(words-domain(:n(20)), :n(80)).grep(*.elems).List, -> $l {
    ('min' => alike($l.minpairs.List, $l.pairs.grep({ .value eq $l.min }).List), 'max' => alike($l.maxpairs.List, $l.pairs.grep({ .value eq $l.max }).List)) };
law 'maxpairs are the minpairs of the negated list', @lists, -> $l { alike($l.maxpairs.map(*.key).List, $l.map(-*).List.minpairs.map(*.key).List) };
law 'the keys of minpairs lead back to the minimum', @lists, -> $l { so $l[$l.minpairs.map(*.key)].all == $l.min && $l.minpairs.elems == $l.grep($l.min).elems };
law 'an element that was never assigned is left out', ((['foo', 'bar', 'foo', 'bar'], 1), (['foo', 'foo'], 1), |pairs-of(@lists, (1 .. 4), :n(80))).List, -> $l, $gap { my @a; @a[$_ * ($gap + 1) + 1] = $l[$_] for ^$l; my $warned = False;
    my ($min, $max) = do { CONTROL { when CX::Warn { $warned = True; .resume } }; (@a.minpairs.List, @a.maxpairs.List) };
    ('min' => alike($min, $l.minpairs.map({ .key * ($gap + 1) + 1 => .value }).List), 'max' => alike($max, $l.maxpairs.map({ .key * ($gap + 1) + 1 => .value }).List), 'no warning' => !$warned) };
law 'a hash has them by its keys',                 @lists, -> $l { my %h = $l.pairs.map({ "k{.key}" => .value }); alike(%h.minpairs.map(*.key).sort.List, $l.minpairs.map({ "k{.key}" }).sort.List) };
law 'a single value is its own only pair',         @one, -> $x { my $want = (0 => $x,); ('min' => alike($x.minpairs.List, $want), 'max' => alike($x.maxpairs.List, $want)) };

# A value that is not a list behaves as a list of one
# (except a value of an enum, such as True: it has the keys and pairs of its enum).
law 'a single value has the methods of a list of one', @one, -> $x { my $l = ($x,);
    ('kv' => alike($x.kv.List, $l.kv.List), 'pairs' => alike($x.pairs.List, $l.pairs.List), 'keys' => alike($x.keys.List, $l.keys.List), 'values' => alike($x.values.List, $l.values.List), 'elems' => equal($x.elems, 1), 'end' => equal($x.end, 0),
     'list' => alike($x.list.List, $l), 'sort' => alike($x.sort.List, $l), 'map' => alike($x.map({ $_ }).List, $l), 'grep' => alike($x.grep({ True }).List, $l), '[0]' => $x[0] === $x, 'head' => $x.head === $x, 'tail' => $x.tail === $x) };
law 'antipairs of a single value',                 @one, -> $x { alike($x.antipairs.List, ($x => 0,)) };
law 'a type object has no keys, values or pairs',  (Any, Int, Str, Cool, Date), -> \T { ('kv' => alike(T.kv.List, ()), 'pairs' => alike(T.pairs.List, ()), 'antipairs' => alike(T.antipairs.List, ()), 'keys' => alike(T.keys.List, ()), 'values' => alike(T.values.List, ())) };

# An undefined variable becomes an array when something is added to it.
law 'push, unshift, append and prepend make an array of an undefined variable', (|int-lists(:n(60)), [1, 2, 'foo']).List, -> $l { my ($p, $u, $a, $r); $p.push: $l; $u.unshift: $l; $a.append: $l.List; $r.prepend: $l.List;
    ('push' => alike($p, [$l,]), 'unshift' => alike($u, [$l,]), 'append' => alike($a, [|$l]), 'prepend' => alike($r, [|$l])) };
law 'as they do of an empty array',                (|int-lists(:n(60)), [1, 2, 'foo']).List, -> $l { my (@p, @u, @a, @r); @p.push: $l; @u.unshift: $l; @a.append: $l.List; @r.prepend: $l.List;
    alike(@p, [$l,]) && alike(@u, [$l,]) && alike(@a, [|$l]) && alike(@r, [|$l]) };
law 'sum() of arguments is their sum, of none 0',  (|int-lists, (1, 2, 3)).List, -> $l { ('sub' => equal(sum(|$l), $l.sum), 'reduce' => equal($l.sum, [+] |$l)) };
law 'item of a value is that value',               @one, -> $x { item($x) === $x && $x.item === $x };
law 'a list of an even number of elements is a Map of them two by two, of an odd number an error', (|int-lists, [42, 'a'], [42, 'a', 1], (42, 'a'), (42, 'a', 1)).List, -> $l { my $e = exception-of({ $l.Map });
    $l %% 2 ?? alike($l.Map, Map.new($l.rotor(2).map({ ~.[0] => .[1] }))) !! ($e ~~ X::Hash::Store::OddNumber) };
law 'nl-out is a line end for any value',          @one, -> $x { same-str($x.nl-out, "\n") };

# Mixed and Setty ones.
my @mixed = <a b c>, 4e0, '5', 6.0, -1, 'zoo', 2.5;
law 'in a list of mixed values each is compared as it is, by cmp', (@mixed[^4], |(^40).map({ (^(1 + rnd(6))).map({ one-of(@mixed) }).eager.List })).List, -> $l { my $min = $l[0]; my $max = $l[0]; for $l.list { $min = $_ if ($_ cmp $min) == Less; $max = $_ if ($_ cmp $max) == More };
    ('min' => alike($l.minpairs.List, (^$l).grep({ ($l[$_] cmp $min) == Same }).map({ $_ => $l[$_] }).List), 'max' => alike($l.maxpairs.List, (^$l).grep({ ($l[$_] cmp $max) == Same }).map({ $_ => $l[$_] }).List)) };
class Odd does Setty { multi method pairs { 42 } }
law 'all the pairs of a Setty are its least and its greatest', (set(1, 2), set(), set('a'), SetHash.new(3, 4, 5), Odd.new), -> $s { my &in = { $_ ~~ Int ?? $_ !! .sort(*.key.Str).List }; ('min' => alike(in($s.minpairs), in($s.pairs)), 'max' => alike(in($s.maxpairs), in($s.pairs))) };

# More kinds of one value: times, an instance of a class of one's own, a type object, and a variable that takes anything.
class Foo { }
law 'a time, an instance of any class and a type object too', [DateTime.now, now, Date.today, Foo.new, Duration.new(42), '.'.IO, 4, '5', 6e0, 7.0], -> $x { my $want = (0 => $x,); ('minpairs' => alike($x.minpairs.List, $want), 'maxpairs' => alike($x.maxpairs.List, $want), 'nl-out' => same-str($x.nl-out, "\n"), 'item' => item($x) === $x) };
law 'a type object has a line end, and item of one is that one', (Any, Int, Str, Foo, List).map({ [$_] }).List, -> $box { my \T := $box[0]; my Mu $x; my Mu $y = T; ('nl-out' => same-str(T.nl-out, "\n"), 'item' => item(T) === T && ($y.item).WHICH === T.WHICH, 'Mu' => (item $x).WHICH === $x.WHICH) };

law 'one value is a list of an odd number: it is no Map', (42, 'a', 1.5, 2e0), -> $x { throws-a({ $x.Map }, X::Hash::Store::OddNumber) };

law 'minpairs and maxpairs of words, with holes between them: every place of the least and of the greatest, and no warning', ((<foo bar foo bar>, (2, 3, 4, 6)), (<a>, (3,)), (<b a b>, (0, 5, 6)), (<x x>, (1, 2))).List, -> $w, $at { my @a; @a[$at.list] = $w.list; my $warned = False; my ($min, $max);
    { CONTROL { when CX::Warn { $warned = True; .resume } }; $min = @a.minpairs; $max = @a.maxpairs }
    ('min' => alike($min.List, $at.kv.map(-> $i, $k { $k => $w[$i] }).grep(*.value eq $w.min).List), 'max' => alike($max.List, $at.kv.map(-> $i, $k { $k => $w[$i] }).grep(*.value eq $w.max).List), 'no warning' => !$warned) };
law 'cmp of small numbers and of letters, every pair of them', (((1, 2, 3, 4) X (1, 2, 3, 4)), (<a b c> X <a b c>)).map({ |$_ }).map({ (.[0], .[1]) }).List, -> $a, $b { ($a cmp $b) === ($a eqv $b ?? Same !! $a before $b ?? Less !! More) };

done-laws;
