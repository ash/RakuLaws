# Laws behind roast/S02-names-vars/perl.t and list_array_perl.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Data: scalars of every plain kind, and arrays, lists, hashes and pairs of them, nested.
# Rats that are written as decimals here; the <n/d> ones have laws of their own below.
my @leaves = flat ints(:n(15)), rats(:n(20)).grep({ !.raku.starts-with('<') }), finite-nums(:n(10)), strings(:n(25)), True, False, 'a "quoted" \'word\'', "back\\slash", '$sigil @ { }', "\0\t\r\n", -0.5e-3;
sub leaf() { one-of(@leaves) }
sub key()  { one-of(('a', 'b', 'key', 'two words', '1', '', 'é', 'x-y', 'Ключ')) }
sub data(Int $d) {
    return leaf() if $d == 0 || rnd(3) == 0;
    given rnd(6) {
        when 0  { [ (^rnd(4)).map({ data($d - 1) }) ] }
        when 1  { (^rnd(4)).map({ data($d - 1) }).List }
        when 2  { my %h; %h{key()} = data($d - 1) for ^(1 + rnd(3)); %h }
        when 3  { key() => data($d - 1) }
        when 4  { $[ (^rnd(3)).map({ data($d - 1) }) ] }
        default { [ leaf(), leaf() ] }
    }
}
my @data = (^200).map({ data(3).item }).list;
my @arrays = (^100).map({ [ (^rnd(5)).map({ data(1) }) ].item }).list;

law '.raku EVALs back to an equivalent value',        @data, -> $x { alike($x.raku.EVAL, $x) };
law '.raku of the EVALed value is the same text',     @data, -> $x { same-str($x.raku.EVAL.raku, $x.raku) };
law '.raku is a Str and the result has the type of the original', @data, -> $x { $x.raku.WHAT === Str && $x.raku.EVAL.WHAT === $x.WHAT };
law 'scalars round-trip to the identical value',      @leaves, -> $x { my $y = $x.raku.EVAL; $y.WHAT === $x.WHAT && $y === $x };

# ---- two shapes of text that have to be read back with care ----
my @fractions = flat rats(:n(60)).grep({ .raku.starts-with('<') }), complexes(:n(20));
law 'a Rat or Complex written <...> round-trips inside an array, a list, a hash and a pair', @fractions, -> $r {
    ('[r]' => alike([$r].raku.EVAL, [$r]), '[r, 1]' => alike([$r, 1].raku.EVAL, [$r, 1]), '[1, r]' => alike([1, $r].raku.EVAL, [1, $r]), '(r,)' => alike(($r,).raku.EVAL, ($r,)),
     'hash' => alike({ a => $r }.raku.EVAL, { a => $r }), 'pair' => alike((a => $r).raku.EVAL, (a => $r)), '[[r]]' => alike([[$r],].raku.EVAL, [[$r],])) };
law 'an empty array or hash held in a scalar round-trips wherever it stands', (1 .. 20).list, -> $n { my $h = {}; my $a = [];
    ('alone' => alike($h.raku.EVAL, {}), 'in array' => alike([$h, $n].raku.EVAL, [{}, $n]), 'last in array' => alike([$n, $h].raku.EVAL, [$n, {}]),
     'hash value' => alike({ a => $h, b => $n }.raku.EVAL, { a => {}, b => $n }), 'pair value' => alike((a => $h).raku.EVAL, (a => {})), 'only hash value' => alike(%(a => $h).raku.EVAL, %(a => {})),
     'attribute-like' => alike({ a => $a }.raku.EVAL, { a => [] }), 'item in item' => alike($[$h,].raku.EVAL, $[{},])) };

# ---- containers ----
law 'an array variable round-trips to an Array with the same elements', @arrays, -> $a { my @a = $a.list;
    my $back = @a.raku.EVAL; ('Array' => $back.WHAT === Array, 'eqv' => alike($back, @a), 'elems' => equal($back.elems, @a.elems)) };
law 'an itemized array keeps its $ and stays one item', @arrays, -> $a { my $item = $a.item; my @in = $item, 1;
    ('$' => $item.raku.starts-with('$['), 'one item' => equal(@in.raku.EVAL.elems, 2), 'list' => !$a.list.raku.starts-with('$')) };
law 'a List round-trips to a List, also with one element or none', @arrays, -> $a { my $l = $a.List;
    alike($l.raku.EVAL, $l) && alike(($l,).raku.EVAL, ($l,)) && ().raku.EVAL eqv () && (1,).raku.EVAL eqv (1,) };
law 'a hash variable round-trips to a Hash with the same pairs', @data.grep(Hash).list, -> $h { my %h = $h;
    my $back = %h.raku.EVAL; $back.WHAT === Hash && alike($back, %h) && $back.keys.sort eqv %h.keys.sort };
law 'nesting depth is kept: [[x]] is not [x]',        @leaves, -> $x {
    alike([[$x],].raku.EVAL, [[$x],]) && equal([[$x],].raku.EVAL[0].elems, 1) && alike([[[$x],],].raku.EVAL[0][0], [$x]) && alike((($x,),).raku.EVAL, (($x,),)) };
law 'typed arrays and hashes keep their type',        int-lists(:n(40)), -> $l { my Int @a = $l.list; my Int %h = $l.kv.map(-> $i, $v { "k$i" => $v });
    my $ra = @a.raku.EVAL; my $rh = %h.raku.EVAL;
    ('array of' => $ra.of === Int, 'array' => alike($ra, @a), 'hash of' => $rh.of === Int, 'hash' => alike($rh, %h)) };
law 'ranges, sets, bags and mixes round-trip',        int-lists(:n(60)), -> $l { my ($lo, $hi) = $l.min // 0, $l.max // 0;
    ('range' => alike(($lo .. $hi).raku.EVAL, $lo .. $hi), '^..^' => alike(($lo ^..^ $hi).raku.EVAL, $lo ^..^ $hi), 'set' => alike($l.Set.raku.EVAL, $l.Set),
     'bag' => alike($l.Bag.raku.EVAL, $l.Bag), 'mix' => alike($l.Mix.raku.EVAL, $l.Mix), 'SetHash' => alike($l.SetHash.raku.EVAL, $l.SetHash),
     'Seq' => alike($l.map(* + 1).raku.EVAL.List, $l.map(* + 1).List), 'Slip' => alike($l.List.Slip.raku.EVAL, $l.List.Slip)) };
law 'type objects, Nil and the booleans are written as their names', (Int, Str, Rat, Num, Complex, Bool, Array, List, Hash, Pair, Any, Mu, Nil, True, False, Order::Less, Endian::NativeEndian), -> \T {
    T.raku.EVAL === T && T.raku eq (T.defined ?? T.^name ~ '::' ~ T.key !! T.^name) };
law 'an object of a class round-trips through its public attributes', pairs-of(ints(:n(30)), strings(:n(30)), :n(100)), -> $n, $s {
    my class Point { has $.n; has $.s; has @.list }
    my $p = Point.new(:$n, :$s, list => ($n, $s)); my $q = $p.raku.EVAL;
    ('type' => $q.WHAT === Point, 'n' => $q.n === $n, 's' => $q.s eq $s, 'list' => alike($q.list, [$n, $s]), 'text' => same-str($q.raku, $p.raku), 'names' => $p.raku.contains('Point.new')) };
law 'changing an object changes its .raku',           pairs-of(ints(:n(30)), ints(:n(30)), :n(100)), -> $a, $b {
    my class Cell { has $.v is rw }; my $c = Cell.new(v => $a); my $before = $c.raku; $c.v = $b; ($c.raku eq $before) == ($a === $b) };
law 'a structure that holds itself can still be written', (1 .. 5).list, -> $n { my @a = 1 .. $n; @a.push(@a); my %h = a => 1; %h<self> = %h;
    @a.raku ~~ Str && @a.raku.chars > 0 && %h.raku ~~ Str && @a.gist ~~ Str && %h.gist ~~ Str };

table 'raku', ('[]', '$[]', '()', '$()', '{}', '${}', '(1,)', '[1,]', '$(1,)', '[[1],]', '[[1,2],[3]]', '(1,(2,3))', '(1,[2,3])', '[1,(2,3)]', '{a => [1,2]}', '%(a => 1)', '(a => 1)', '(a => 1, b => 2)',
    '[a => 1]', '("a" => (1,2))', '1..3', '1..^3', '1^..3', '^3', '(1..3).List', '(1,2,3).Seq', '<a b>', '<a b>.Array', 'my @a = 1,2; @a', 'my @a = 1,2; $@a', 'my $a = [1,2]; $a', 'my Int @a = 1,2; @a',
    'my %h = a => 1; %h', 'my %h{Int} = 1 => 2; %h', 'my Str %h = a => "b"; %h', 'set(1,2)', 'bag(1,1)', '(1 => 2).Mix', 'Nil', 'Any', 'Int', '(Int, Str)', '"a\tb"', '"\x[301]"', '"\$x"', '"\{"',
    '1.0', '1e0', '<1/3>', '1+0i', 'True', 'Less', '(1, 2).Slip', 'Empty', '\(1, :a)', ':(Int $a)', '-> $x { }.signature', '*', '* + 1', 'now.WHAT', 'v1.2', 'Date.new(2020,1,1)', 'Buf.new(1,2)',
    'Blob.new(255)', '"a".encode', '(1, 2).item', '[1, 2].item', '(my $ = (1, 2))', '[$(1, 2),]', '[(1, 2),]', '(1, 2).Array', '$[1, [2, $[3]]]'),
    -> $s { EVAL($s).raku };

done-laws;
