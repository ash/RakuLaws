# Laws behind roast/S02-types/pair.t, the parts pair.raku leaves out: the sub forms, keys that are containers,
# invert of lists, pairs of type objects, and what a pair matches.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @words  = (|words-domain(:n(40)), 'foo', 'bar', 'when').List;
my @values = (|small-ints(:max(9)), |@words.head(10), 2.5, 3e0, True, False, (1, 2), [3, 4]).List;
my @kv     = (|pairs-of(@words, @values, :n(120)), ('foo', 'bar')).List;
my @types  = (Any, Int, Str, Bool, Rat, Num, Numeric, Cool).List;

# Parts of a pair.
law 'key and value called with a colon after the pair', @kv, -> $k, $v { my $p = $k => $v; same(key($p:), $k) && same(value($p:), $v) };
law 'kv as a sub, with and without parentheses', @kv, -> $k, $v { my $p = $k => $v; my @a = kv($p); my @b = kv $p; @a == 2 && same(@a[0], $k) && same(@a[1], $v) && @b == 2 && same(@b[0], $k) && same(@b[1], $v) };
law 'the key of a pair cannot be assigned, and nothing changes when it is tried', (|(('key', 'value'),), |pairs-of(@words, @words)).List, -> $k, $v { my ($key, $val) = $k, $v; my $p = $key => $val; throws-a({ $p.key = 'KEY' }, X::Assignment::RO) && same($p.key, $k) && same($key, $k) && same($p.value, $v) };
law 'a pair subscripted by a key it does not have gives Nil, by [0] itself, by [1] a Failure', @kv, -> $k, $v { my $p = $k => $v; my $one = $p[1]; my $failed = $one ~~ Failure; $one.so; ('other key' => $p{$k ~ 'x'} === Nil && (:42a)<foo> === Nil, '[0]' => $p[0] === $p && $p[0] ~~ Pair, '[1]' => $failed) };
law 'the pairs of a hash, each subscripted as a list of one', lists-of(@words, :n(30)), -> $l { my %h = $l.map({ $_ => .chars }); my sub walk(%x) { my $n = 0; for %x.pairs -> $p { my $f = $p[1]; $n++ if $p ~~ Pair && $p[0] === $p && $f ~~ Failure; $f.so }; $n }; equal(walk(%h), $l.unique.elems) };
law '.Pair of a pair is that pair, of the type the type', @kv, -> $k, $v { my $p = $k => $v; $p.Pair === $p && Pair.Pair === Pair };
law 'a clone is another pair: its WHICH is its own, whatever happens to the value', @kv, -> $k, $v { my $x = $v; my $p = $k => $x; my $was = $p.WHICH; my $c = $p.clone; my $now = $c.WHICH; $x = 'other'; my $later = $c.WHICH; $now !=== $was && $later !=== $p.WHICH && $p.WHICH === $was && same($c.key, $k) };

# A pair in other forms.
law '%() makes a hash of one pair', @kv, -> $k, $v { my $p = $k => $v; %($p) ~~ Hash && alike(%($p), Hash.new(($k, $v))) && equal(%($p).elems, 1) };
law 'the string of a pair with a list for its value', (|(('a', (1, 2, 3)),), |pairs-of(@words, int-lists(:n(40)), :n(80))).List, -> $k, $l { my $p = $k => [|$l]; same-str(~$p, $k ~ "\t" ~ $l.join(' ')) && same-str("$p", $k ~ "\t" ~ $l.join(' ')) };
law 'a pair written out quotes a key that is not a name', ('$foo', '@a', 'a b', '1a', '', 'a"b', '%h<x>', '{x}', 'a\\b', '-', "a\nb").List, -> $k { my $s = ($k => 42).raku; my $quoted = $k.raku; same-str($s, $quoted ~ ' => 42') && alike(EVAL($s), $k => 42) };
law 'the gist of a pair is the gists of its parts', (|(@types X @types).map({ .[0], .[1] }), (Mu, Mu), (Junction, Junction), (Mu, Any), (2.5, True)).List, -> Mu $k, Mu $v { my $p := Pair.new($k, $v); same-str($p.gist, $k.gist ~ ' => ' ~ $v.gist) };
law 'Nil and junctions on both sides of =>', (1,), -> $ { ('Nil' => same-str(((Nil) => Nil).gist, 'Nil => Nil'), 'junctions' => same-str(((1|2|3) => 1&2&3).gist, 'any(1, 2, 3) => all(1, 2, 3)')) };
law 'a pair of type objects reads back', (@types X @types).map({ .[0], .[1] }).List, -> $k, $v { my $p = Pair.new($k, $v); alike(EVAL($p.raku), $p) };
law 'a pair with the type Bool for its value is not the pair with False', @words.grep(/^<[a .. z]>\w*$/).List, -> $k { my $back = EVAL(Pair.new($k, Bool).raku); !($back eqv ($k => False)) && !($back eqv ($k => True)) && $back.value === Bool };

# Precedence, and the colon forms.
law '=> is looser than arithmetic and than ?? !!', pairs-of(@words, (-9 .. 9).list), -> $k, $n { my $p = ($k => $n * 2 + 1); my %h = $k => $n > 0 ?? 1 !! 2, 'Other' => 42; my %g = $k => ($n > 0 ?? 1 !! 2), 'Other' => 42; my $q = (a => 25/1);
    ('sum' => $p ~~ Pair && same($p.value, $n * 2 + 1), 'quotient' => $q ~~ Pair && $q.value == 25, 'choice' => same(%h{$k}, $n > 0 ?? 1 !! 2) && same(%h<Other>, 42) && %h == 2, 'the same' => alike(%h, %g)) };
law 'the colon forms :@x, :%x, :&x and :$x name the pair after the variable', int-lists(:n(40)), -> $l { my @arr = |$l; my %hash = $l.map({ $_ => 1 }); my sub code { 42 }; my $y = $l.elems; my $p = (:$y); my $z := $y; $y := :$y;
    ('array' => alike((:@arr), (arr => @arr)) && (:@arr).value =:= @arr, 'hash' => alike((:%hash), (hash => %hash)), 'code' => alike((:&code), (code => &code)) && (:&code).value.() == 42, 'scalar' => alike($p, (y => $l.elems)), 'bound to its own pair' => alike($y, (y => $l.elems))) };
law 'colon pairs one after another are a list of pairs, or a hash', (|((2, 3, 4),), |triples-of(@values.grep(Int), @values.grep(Int), @values.grep(Int), :n(40))).List, -> $x, $y, $z { alike((:a($x) :b($y) :c($z)), (a => $x, b => $y, c => $z)) && alike({:a($x) :b($y) :c($z)}<a b c>, ($x, $y, $z)) && {:a($x) :b($y) :c($z)} ~~ Hash };
law '.= new with named arguments, inside another call', @kv, -> $k, $v { my Pair $p; alike(($p .= new :key($k) :value($v)), $k => $v) && alike($p, $k => $v) };

# A pair of containers.
law 'a key that is an array and a value that is a hash are kept as they are, in a sub too', int-lists(:n(40)), -> $l { my $array = [|$l]; my $hash = { :d(1), :e(2) }; my $p = $array => $hash; my sub key-of(Pair $q) { $q.key };
    my $same = $p.key =:= $array || $p.key === $array; my $first = ~key-of($p) eq $l.join(' '); push $p.key, 'd'; $p.value<f> = 3;
    ('the same array' => $same && $first, 'the key grew' => same-str(~$p.key, (|$l, 'd').join(' ')) && same-str(~$array, ~$p.key) && +$p.key == $l + 1 && +key-of($p) == $l + 1, 'the value grew' => +$p.value == 3 && $hash<f> == 3 && same-str(~$p.value, ~$hash)) };
law 'a pair built on a typed container keeps its type', ((Int, 42, 'bar'), (Str, 'x', 42), (Rat, 1.5, 2)).List, -> $T, $good, $bad { my $p = EVAL "Pair.new('foo', my {$T.^name} \$)"; my $was = $p.value; my $gave = ($p.value = $good); ('type' => $was === $T, 'gives' => same($gave, $good) && same($p.value, $good), 'refuses' => throws-a({ $p.value = $bad }, X::TypeCheck::Assignment) && same($p.value, $good)) };

# Invert.
law 'invert of a pair gives a pair for each element of its value, in order, as a Seq', pairs-of(@words, (|int-lists(:n(30)), |lists-of(@words, :n(20), :max(5)), (1, 2), (3, 4)).List, :n(100)), -> $k, $l { my $p = $k => $l.list; my $s = $p.invert; my $kind = $s.WHAT; my @p = $s.list;
    ('Seq' => $kind === Seq, 'pairs' => alike(@p.List, $l.map({ $_ => $k }).List), 'keys' => @p».key.join(' ') eq $l.join(' '), 'values' => @p».value.join(' ') eq ($k xx $l).join(' ')) };
law 'invert of a pair whose value is one thing, a pair too', (|pairs-of(@words, @words, :n(40)), |pairs-of(@values.grep(Int), @words, :n(20)), (42, 70), ('foo', 'bar' => 'meow' => 42)).List, -> $k, $v { alike(($k => $v).invert, ($v => $k,).Seq) };
law 'invert of a pair whose key and value are hashes gives a pair for each pair of the value', lists-of(@words, :n(30)), -> $l { my %v = $l.map({ $_ => .flip }); my %k = a => 'b', c => 'd'; my @p = (%k => %v).invert.list;
    @p == %v && so(@p.map({ .key ~~ Pair && .value eqv %k }).all) && alike(@p.map({ .key.key => .key.value }).sort.List, %v.pairs.sort.List) };
law 'invert of a pair of type objects, Any and Mu too', (|(@types X @types).map({ .[0], .[1] }), (Any, Mu), (Mu, Any)).List, -> Mu $k, Mu $v { my $s = Pair.new($k, $v).invert; my $kind = $s.WHAT; my @p := $s.cache; $kind === Seq && @p.elems == 1 && @p[0].key =:= $v.WHAT && @p[0].value =:= $k.WHAT };
law 'invert of a list of pairs', lists-of(@words, :n(40)), -> $l { my %h = $l.kv.map(-> $i, $w { $w => ($i, $i + 100) }); my %last; for $l.kv -> $i, $w { %last{$w} = $i };
    same-str(~$l.pairs.invert.map({ .key ~ '|' ~ .value }), $l.kv.map(-> $i, $w { "$w|$i" }).join(' ')) && alike(%h.pairs.invert.sort.List, %last.map({ |(.value => .key, .value + 100 => .key) }).sort.List) };
law 'invert of things that are not pairs throws', ((1, 2, 3), (42,), ('a', 'b')).List, -> $l { my $e = exception-of({ $l.list.invert.sink }); $e ~~ X::TypeCheck && $e.got ~~ $l[0].WHAT && $e.expected === Pair };

# What a pair matches.
my @counts = ((Bag, 1), (BagHash, 1), (Mix, 1), (MixHash, 1)).List;
law 'a pair accepts a Bag, Mix, Hash or Map that has its value under its key', triples-of(<a b z>, (0 .. 4).list, (0 .. 4).list), -> $k, $n, $want { my $p = $k => $want; my @l = |($k xx $n), |('q' xx 2); my %h = $k => $n, q => 2;
    ('Bag' => $p.ACCEPTS(@l.Bag) === ($n == $want), 'BagHash' => $p.ACCEPTS(@l.BagHash) === ($n == $want), 'Mix' => $p.ACCEPTS(@l.Mix) === ($n == $want), 'MixHash' => $p.ACCEPTS(@l.MixHash) === ($n == $want), 'Hash' => $p.ACCEPTS(%h) === ($n == $want), 'Map' => $p.ACCEPTS(Map.new((%h))) === ($n == $want), 'a pair' => $p.ACCEPTS($k => $n) === ($n == $want)) };
law 'a pair accepts a Set when its number is 1 for a key in the set, 0 for another; a Bool answers for itself', pairs-of(<a b z>, (True, False, 3, 1, 0)), -> $k, $v { my $p = $k => $v; my $want = $v ~~ Bool ?? $v !! $v == ($k eq 'b' ?? 0 !! 1); $p.ACCEPTS(<a z>.Set) === $want && $p.ACCEPTS(<a z>.SetHash) === $want };
law 'a pair with a number does not accept the same key with True', (|(2 .. 5)).List, -> $n { my $p = a => $n; so((<a z>.Bag, <a z>.Mix, <a z>.Set, <a z>.SetHash, %(:a, :z), Map.new((:a, :z)), :a.Pair, :z.Pair).map({ $p.ACCEPTS($_) === False }).all) };
law 'a pair asks an object for the method its key names, and compares truth', (42, 1, 0, '', 'x', True, False).List, -> $v { my class Foo { method foo { 42 }; method bar { False } }; (foo => $v).ACCEPTS(Foo) === ?$v && (bar => $v).ACCEPTS(Foo) === !$v && (foo => $v).ACCEPTS(Foo.new) === ?$v };

done-laws;
