# Laws behind roast/S03-metaops/infix.t: »[&op]« and »[&op=]«, where the operator is a sub, on single values, arrays and
# hashes of every kind (plain, typed, with keys of any type, SetHash, BagHash, MixHash), and where they must refuse.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub cst(\a, \b)  { 'foo' }
sub csta(\a, \b) { a = 'foo' }
# Each operator: its name, its sub and the sub that assigns. Those in @whole give whole numbers for whole numbers.
my @whole = ('+', &[+], &[+=]), ('-', &[-], &[-=]), ('*', &[*], &[*=]), ('×', &[×], &[×=]), ('÷', &[÷], &[÷=]), ('**', &[**], &[**=]), ('%', &[%], &[%=]), ('max', &[max], &[max=]), ('min', &[min], &[min=]),
            ('mod', &[mod], &[mod=]), ('gcd', &[gcd], &[gcd=]), ('lcm', &[lcm], &[lcm=]), ('+|', &[+|], &[+|=]), ('+&', &[+&], &[+&=]), ('+^', &[+^], &[+^=]);
my @every = |@whole, ('/', &[/], &[/=]), ('div', &[div], &[div=]), ('~', &[~], &[~=]), ('x', &[x], &[x=]), ('cst', &cst, &csta), ('~|', &[~|], &[~|=]), ('~&', &[~&], &[~&=]), ('~^', &[~^], &[~^=]);
my @one = (|((1, 6), (5, 10), (3, 3)), |(^60).map({ (1 + rnd(9), 1 + rnd(9)) })).List;
# Two lists of one length, the first ones Roast's own.
my @two = (((1 .. 5).List, (6 .. 10).List), |(^60).map({ my $n = 1 + rnd(5); ((^$n).map({ 1 + rnd(9) }).eager.List, (^$n).map({ 1 + rnd(9) }).eager.List) })).List;
sub dies(&code) { throws-a(&code) }

law 'on two single values: the result, and the left one assigned', (|pairs-of(@every, @one), |@every.map({ ($_, @one[0]) })).List, -> ($name, &op, &assign), ($a, $b) { my $want = op($a, $b);
    my ($p, $q, $r, $s) = $a xx 4; my @got = ($p »[&assign]« $b), ($q «[&assign]» $b), ($r «[&assign]« $b), ($s »[&assign]» $b);
    ('results' => alike(@got, [$want xx 4]), 'assigned' => alike([$p, $q, $r, $s], [$want xx 4]), 'plain' => alike([($a »[&op]« $b), ($a «[&op]» $b), ($a «[&op]« $b), ($a »[&op]» $b)], [$want xx 4])) };

# The kinds of array and of hash.
my %array = plain => -> @v { my @a = @v; @a }, typed => -> @v { my Cool @a = @v; @a };
my %hash  = plain => -> @p { my %h = @p; %h }, typed => -> @p { my Cool %h = @p; %h }, 'any keys' => -> @p { my %h{Any} = @p; %h },
            SetHash => -> @p { @p.SetHash }, BagHash => -> @p { @p.BagHash }, MixHash => -> @p { @p.MixHash };

# The first of some results that is not the one wanted, else True.
sub every-one(@got, $want) { @got.map({ alike($_<>, $want<>) }).first({ !$_ }) // True }
# The same rules for an array and for a hash: $make gives a new one, $want the one expected for a function of both sides' values.
sub on-both($a, $b, &op, &assign, &fresh, $want) {
    my ($p, $q, $r, $s) = fresh(), fresh(), fresh(), fresh();
    my @got = ($p »[&assign]« $b).item, ($q «[&assign]« $b).item, ($r «[&assign]» $b).item, ($s »[&assign]» $b).item;
    ('op' => alike(($a »[&op]« $b), $want) && alike(($a «[&op]« $b), $want) && alike(($a «[&op]» $b), $want) && alike(($a »[&op]» $b), $want), 'op= gives' => every-one(@got, $want),
     'op= assigns' => every-one(($p, $q, $r, $s), $want))
}
sub with-three($a, &op, &assign, &fresh, $want, $turned) {
    my ($p, $q, $r, $s) = fresh(), fresh(), fresh(), fresh(); my @got = ($p «[&assign]» 3).item, ($q »[&assign]» 3).item;
    ('a op 3' => alike($a «[&op]» 3, $want) && alike($a »[&op]» 3, $want), '3 op a' => alike(3 «[&op]» $a, $turned) && alike(3 «[&op]« $a, $turned), 'a op= 3' => alike(@got[0]<>, $want<>) && alike(@got[1]<>, $want<>) && alike($p, $want) && alike($q, $want),
     '3 on the side that does not fit itself' => dies({ $a »[&op]« 3 }) && dies({ $a «[&op]« 3 }) && dies({ 3 »[&op]« $a }) && dies({ 3 »[&op]» $a }), 'the same, assigning' => dies({ $r »[&assign]« 3 }) && dies({ $s «[&assign]« 3 }),
     '3 cannot be assigned to' => dies({ 3 »[&assign]« $a }) && dies({ 3 »[&assign]» $a }) && dies({ 3 «[&assign]» $a }) && dies({ 3 «[&assign]« $a }))
}
my @arrays = |triples-of(@every, @two.grep(*[0].elems > 1).List, %array.keys.sort.List, :n(120)), |@every.map(-> $o { |<plain typed>.map(-> $k { ($o, @two[0], $k) }) });       # and Roast's own lists for every operator
law 'on two arrays, plain or typed, it is the operator on each pair, in an array of the same type', @arrays, -> ($name, &op, &assign), ($a, $b), $kind { my &make = %array{$kind};
    on-both(make($a), make($b), &op, &assign, { make($a) }, make((^$a).map({ op($a[$_], $b[$_]) }))) };
law 'on an array and a single value: the value fits itself only where the operator points at it', @arrays, -> ($name, &op, &assign), ($a, $b), $kind { my &make = %array{$kind};
    with-three(make($a), &op, &assign, { make($a) }, make($a.map({ op($_, 3) })), make($a.map({ op(3, $_) }))) };
my @plain-hashes = triples-of(@every, @two, ('plain', 'typed', 'any keys'), :n(150));
my @weighed = triples-of(@whole, @two, <SetHash BagHash MixHash>, :n(150));
sub keyed($v) { (('a' .. 'e') Z=> $v.list).List }
# What each kind keeps for a value: a SetHash only that the key is there.
sub kept($kind, $v) { $kind eq 'SetHash' ?? ?$v !! $v }
sub both-hashes(($name, &op, &assign), ($a, $b), $kind) { my &make = %hash{$kind};
    on-both(make(keyed($a)), make(keyed($b)), &op, &assign, { make(keyed($a)) }, make(keyed((^$a).map({ op(kept($kind, $a[$_]), kept($kind, $b[$_])) })))) }
sub hash-and-three(($name, &op, &assign), ($a, $b), $kind) { my &make = %hash{$kind};
    with-three(make(keyed($a)), &op, &assign, { make(keyed($a)) }, make(keyed($a.map({ op(kept($kind, $_), 3) }))), make(keyed($a.map({ op(3, kept($kind, $_)) })))) }
law 'on two hashes, plain, typed or with keys of any type, it works key by key and keeps the type', @plain-hashes, &both-hashes;
# A hash of one value is as long as a single value, so nothing is refused there: these two take two values and more.
law 'on a hash and a single value: every value, on the side that may fit itself', @plain-hashes.grep(*[1][0].elems > 1).List, &hash-and-three;
law 'on two SetHashes, BagHashes or MixHashes it works on the weights and gives the same type', @weighed, &both-hashes;
law 'on a SetHash, BagHash or MixHash and a single value: every weight', @weighed.grep(*[1][0].elems > 1).List, &hash-and-three;

law 'a hyper operator in brackets is tighter than the comma, like the operator in it', @two, -> ($a, $b) { my &op = &infix:<+>; my @r = $a »[&op]« $b, $b »[&op]« $a, 7; equal(+@r, 3) && alike(@r[0].List, ($a.list Z+ $b.list).List) && same(@r[2], 7) };

done-laws;
