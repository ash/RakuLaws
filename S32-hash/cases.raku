# Laws behind roast/S32-hash/antipairs.t, delete-adverb.t, exists-adverb.t, exists.t, invert.t, keys_values.t, kv.t, map.t, perl.t,
# push.t and slice.t: what those ask of a hash once, gathered by kind.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A row is a name, what is done, and what comes of it.
sub comes-to($, &do, Mu $want) { my Mu $got := do(); alike($got, $want) }
my @keys = (|strings(:n(30)).grep(*.chars), 'a', '', '0', 'b c').unique.List;

# ---- a key made anew, keys fixed early, keys below keys ----

law 'what :delete gives can be put back under the same key in one statement', (@keys X ('b', 0, Any, [1, 2])).map({ (.[0], .[1]) }).List, -> $k, $v { my %h = $k => $v, 'other' => 1; %h{$k} = %h{$k} :delete; my $one = alike(%h, %( $k => $v, 'other' => 1 )); my %a = a => $v; %a{"a"} = %a{"a"} :delete; $one && alike(%a, %( a => $v )) };
BEGIN my %early = 1 => 0, 'x' => Any;
sub early-has($n) { %early{$n}:exists }
law 'a hash filled at BEGIN time tells the keys it has from those it has not', ((42, False), (1, True), ('x', True), ('1', True), (0, False), ('', False), (1.0, True)), -> $n, $in { same(early-has($n), $in) && same(%early{$n}:!exists, !$in) && equal(+%early, 2) };
law 'a path of numbers through hashes in hashes: there, or not from the first, the second or the third on', ((1, 2, 3, True), (1, 2, 4, False), (1, 9, 3, False), (9, 2, 3, False), ('1', '2', '3', True)), -> $x, $y, $z, $in { my %multi := { 1 => { 2 => { 3 => 42 } } }; same(%multi{$x;$y;$z}:exists, $in) && ($x ne '1' || $y ne '2' || $z ne '3' || same(%multi{1;2;3}:exists, True)) && alike(%multi, { 1 => { 2 => { 3 => 42 } } }) };
law 'a key stored with Mu, Any or a type is there, and its value is not defined; 0, 1 and "" are', ((Mu, False), (Any, False), (Int, False), (0, True), (1, True), ('', True)), -> Mu $v, $defined { my %h; %h<k> = $v; (%h<k>:exists) === True && same(defined(%h<k>), $defined) && same(%h<k>.defined, $defined) && %h<k> =:= $v || %h<k>.WHAT =:= $v.WHAT && same(defined(%h<k>), $defined) && (%h<k>:exists) };
law ':!exists of such a path is the opposite of :exists', ((1, 2, 3, True), (1, 2, 4, False), (9, 2, 3, False)), -> $x, $y, $z, $in { my %multi := { 1 => { 2 => { 3 => 42 } } }; same(%multi{$x;$y;$z}:!exists, !$in) };

# ---- slices ----

my %odd = 1 => 2, 3 => 4, 5 => 6; my @some = 3, 5;
law 'a slice by numbers, in each way to write them', (
    ('{1,3,5}', { %odd{1, 3, 5} }, (2, 4, 6)), ('{(1,3,5)}', { %odd{(1, 3, 5)} }, (2, 4, 6)), ('<1 3 5>', { %odd<1 3 5> }, (2, 4, 6)), ('{1,1,5,1,3}', { %odd{1, 1, 5, 1, 3} }, (2, 2, 6, 2, 4)), ('<1 1 5 1 3>', { %odd<1 1 5 1 3> }, (2, 2, 6, 2, 4)),
    ('{@some}', { %odd{@some} }, (4, 6)), ('{@some[1]}', { %odd{@some[1]} }, 6), ('{@some[0,1]}', { %odd{@some[0, 1]} }, (4, 6)), ('sorted keys', { %odd{%odd.keys.sort} }, (2, 4, 6)), ('sorted values', { %odd{%odd.keys}.sort.List }, (2, 4, 6)),
    ('hyper', { %odd{(1, 2, 3) >>+<< (0, 1, 2)} }, (2, 4, 6)), ('hyper, the other quotes', { %odd{(1, 2, 3) »+« (0, 1, 2)} }, (2, 4, 6)), ('literal', { {:a(1), :b(2), :c(3), :d(4)}<b c> }, (2, 3)), ('as a string', { ~({:a(1), :b(2), :c(3), :d(4)}<b c>) }, '2 3')), &comes-to;
my @ways = ('List', -> @k { @k.List }), ('Array.new', -> @k { Array.new(|@k) }), ('Seq', -> @k { @k.map(*.self) }), ('comb', -> @k { @k.join(' ').comb(/\S+/) }), ('gather', -> @k { gather .take for @k });
law 'a slice assigned to, its keys a List, an Array, a Seq, of a comb or of a gather', (@ways X ((1, 2), (1, 2, 3), <a b c d>, ('x', 7))).map({ (.[0][0], .[0][1], .[1].List) }).List, -> $, &keys-as, @k { my %h; %h{keys-as(@k)} = (10 ..^ 10 + @k); alike(%h, %( @k.kv.map(-> $i, $x { ~$x => 10 + $i }) )) };
law 'a bound slice and a Whatever take what is assigned, and the rest is dropped', (<b c>, <a d>, <a b c>), -> @k { my %h = :1a, :2b, :3c, :4d; my @slice := %h{@k}; (@slice, *) = <A B C D>; my $said = ~@slice; my %want = :1a, :2b, :3c, :4d; %want{@k[$_]} = <A B C D>[$_] for ^@k; same-str($said, <A B C D>.head(+@k).join(' ')) && alike(%h, %want) };
my @arrays = (|(^20).map({ (^(1 + rnd(4))).map({ $_ => (^3).map({ rnd(20) }).eager.Array }).eager.List }), (foo => [1, 2, 3], bar => [4, 5, 6])).List;
law 'every array of a hash indexed at once, through {*} and a hyper, with the dot or without', (@arrays X (0, 1, 2)).map({ (.[0], .[1]) }).List, -> @ps, $i { my %h = @ps; my @want = @ps.map({ .value[$i] }).sort; alike((%h{*}»[$i]).sort.List, @want.List) && alike((%h{*}».[$i]).sort.List, @want.List) && alike((%h{*}>>.[$i]).sort.List, @want.List) && alike(%h{*}»[$i].List, %h.keys.map({ %h{$_}[$i] }).List) };

# ---- keys, values, kv, antipairs, invert ----

law 'the keys, the values and the kv of a Pair are Seqs, also where one is Mu', (
    ('keys', { (4 => Mu).keys.raku }, '(4,).Seq'), ('keys Mu', { ((Mu) => 4).keys.raku }, '(Mu,).Seq'), ('keys Mu Mu', { ((Mu) => Mu).keys.raku }, '(Mu,).Seq'), ('values', { ((Mu) => 4).values.raku }, '(4,).Seq'), ('values Mu', { (4 => Mu).values.raku }, '(Mu,).Seq'), ('values Mu Mu', { ((Mu) => Mu).values.raku }, '(Mu,).Seq'),
    ('kv', { (4 => Mu).kv.raku }, '(4, Mu).Seq'), ('kv Mu', { ((Mu) => 4).kv.raku }, '(Mu, 4).Seq'), ('kv Mu Mu', { ((Mu) => Mu).kv.raku }, '(Mu, Mu).Seq'), ('kv plain', { (a => 1).kv.raku }, '("a", 1).Seq'), ('kv as a string', { ~(a => 1).kv }, 'a 1'), ('keys as a string', { ~(a => 42).keys }, 'a'), ('values as a string', { ~(a => 42).values }, '42')), &comes-to;
my @uneven = (|(^40).map({ (^(1 + rnd(4))).map({ <a b c d>[$_] => (rnd(3) ?? (^(1 + rnd(3))).map({ one-of(<p q r s t>) }).eager.List !! one-of(<p q r>)) }).eager.List }), (a => <b c>, d => 'e'), (a => 'b', c => 'd')).List;
law 'invert gives a pair for each element of a value, antipairs one with the whole value for its key; the hash stays', @uneven, -> @ps { my %h = @ps; my @inv = @ps.map({ my $k = .key; |.value.list.map({ $_ => $k }) }); my @anti = @ps.map({ Pair.new(.value, .key) }); my &key = { .key.raku, .value };
    ('invert' => alike(%h.invert.sort(&key).List, @inv.sort(&key).List) && %h.invert.WHAT === Seq, 'antipairs' => alike(%h.antipairs.sort(&key).List, @anti.sort(&key).List) && %h.antipairs.WHAT === Seq, 'stays' => alike(%h, %( @ps ))) };
law 'kv of a hash read by index, to its end, is the kv read through', @arrays, -> @ps { my %h = @ps; my @kv = %h.kv; equal(%h.kv.end, 2 * @ps - 1) && alike((0 .. %h.kv.end).map({ %h.kv[$_] }).List, @kv.List) && alike(@kv.List, %h.keys.map({ |($_, %h{$_}) }).List) && alike(gather { for %h.kv -> $key, $value { take $key; take $value } }.List, @kv.List) };

# ---- Map ----

my $var = 21; my $fixed := Map.new((foo => 42, bar => $var)); my %declared is Map = a => 42, b => 666;
law 'a Map takes no binding and no assignment, whether its value came from a variable or not', (('<foo> :=', { $fixed<foo> := 10 }, X::Bind), ('<bar> :=', { $fixed<bar> := 10 }, X::Bind), ('is Map, there', { %declared<a> = 666 }, Exception), ('is Map, not there', { %declared<c> = 666 }, Exception), ('is Map, again', { %declared = b => 666 }, Exception), ('map(Hash)', { (my % = :foo, :42bar).map(Hash) }, Exception)), -> $, &do, $type {
    throws-a(&do, $type) && alike($fixed, Map.new((foo => 42, bar => 21))) && alike(%declared.sort.List, (a => 42, b => 666)) };
law 'a hash in a Map is changed under a key it has or has not, and the Map is the same one', (<b c>.List X (666, 'x')).List, -> $k, $v { my %m is Map = a => { b => 42 }; my $which = %m.WHICH; %m<a>{$k} = $v; %m<a>{$k} === $v && %m.WHICH === $which && equal(+%m<a>, $k eq 'b' ?? 1 !! 2) };
law 'a Map of lists gives them to a constructor as they are', (((1, 2, 3), (4, 5, 6)), ((), (7,)), ((0,), (1, 2))), -> @x, @y { my class C { has Int @.a; has Int @.b }; my class Foo { has @.a }; my $c = C.new(|(a => @x, b => @y).Map); my %args = a => [@x]; alike($c.a.List, @x.List) && alike($c.b.List, @y.List) && alike(Foo.new(|%args.Map).a, [@x]) };
law 'a hash becomes a Map of the same pairs, with flags and numbers for values, and a Map a hash', (((:foo, :42bar).List), (:42a, :72b, "42" => "foo"), (:!x, y => Int)), -> @ps { my %h = @ps; %h.Map eqv Map.new(@ps) && Map.new(@ps).Hash eqv %h && same(Map.new(@ps).Int, +@ps) };

# ---- .raku, push ----

my @kinds = ('Hash', { Hash.new }), ('Hash k', { Hash.new(k => "v") }), ('Hash[Any]', { Hash[Any].new }), ('Hash[Any] k', { Hash[Any].new(k => "v") }), ('Hash[Int]', { Hash[Int].new }), ('Hash[Int] k', { Hash[Int].new('k', 1) }), ('Hash[Any,Any]', { Hash[Any, Any].new }), ('Hash[Any,Any] k', { Hash[Any, Any].new('k', "v") }), ('Hash[Int,Int]', { Hash[Int, Int].new }), ('Hash[Int,Int] 1', { Hash[Int, Int].new(1, 2) }), (':{ }', { :{ } }), (':{k}', { :{k => "v"} });
law 'a hash of any kind is written one way in a scalar and another out of it, and each is read back as written', @kinds, -> $, &made { my $a = made()<>; my $in = $a.raku; $a := made()<>; my $out = $a.raku; my Mu $back = EVAL $in; my Mu $bare := EVAL $out; $in ne $out && same-str($back.raku, $in) && same-str($bare.raku, $out) && alike($bare.pairs.List, made().pairs.List) && $bare.of =:= made().of && $bare.keyof =:= made().keyof };
law 'a Map in a scalar comes back from its .raku as one thing; a bare one is its pairs', ((:42a, :70b, :20c), (:42a,), ()), -> @ps { equal((($ = Map.new(@ps)).raku.EVAL,).flat.elems, 1) && equal((EVAL(Map.new(@ps).raku), 2, 3).flat.elems, 2 + @ps) };
law 'push and append onto a hash whose values are lists, arrays and single things', (
    ('append', { my %a = :a(1), :b(2, 3), :c[4, 5], :d(6); my %more = :a('X'), :b('Y'), :c('Z'); %a.append(%more); %a }, { :a[1, 'X'], :b[2, 3, 'Y'], :c[4, 5, 'Z'], :d(6) }), ('push an array', { my %p = :a[1, 2]; %p.push(%( :a[3, 4] )); %p }, { :a[1, 2, [3, 4]] }), ('append an array', { my %a = :a[1, 2]; %a.append(%( :a[3, 4] )); %a }, { :a[1, 2, 3, 4] }),
    ('alternating', { my %h; %h.push: 'b', 2, 'a', 1, 'c', 3; %h.push: (:a(4), :a(5)); %h }, { :a[1, 4, 5], :b(2), :c(3) }), ('pairs', { my %g; %g.push: (a => 1), (c => 3), (b => 2); %g.push: 'a', 4, 'a', 5; %g }, { :a[1, 4, 5], :b(2), :c(3) }), ('a number for a key', { my %h; %h.push: 5, 'bar'; %h }, { 5 => 'bar' }), ('a pair of a number', { my %h; %h.push: 5 => 'bar'; %h }, { 5 => 'bar' })), &comes-to;

done-laws;
