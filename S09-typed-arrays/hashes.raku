# Laws behind roast/S09-typed-arrays/hashes.t
# Not covered: .of of a hash declared with a key type only (todo for Rakudo); S09-hashes/objecthash.raku has the laws about key types
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @words = <a b c d e f>;
my @maps  = (^100).map({ (^rnd(7)).map(-> $ { my $k = one-of(@words); $k => rnd(40) }).eager.List.item }).List;
my @wrong = ('x', 1.5, 2e0).List;

law 'with values of the right type, a typed hash is the plain hash', @maps, -> $m { my Int %t = $m.list; my %p = $m.list; %t<z> = 1; %p<z> = 1; %t{'a', 'b'} = 5, 6; %p{'a', 'b'} = 5, 6; %t<c>:delete; %p<c>:delete; %t<d>++; %p<d>++;
    alike(%t.Map, %p.Map) };
law 'of and keyof, however it was declared', [1], -> $ { my Int %h; my %g of Int; my %p; ('of' => %h.of === Int && %g.of === Int && %p.of === Mu, 'keyof' => %h.keyof.^name eq 'Str(Any)' && %p.keyof.^name eq 'Str(Any)', 'type' => %h ~~ Hash[Int] && %h ~~ Associative[Int]) };
law 'a value of another type is refused by every way in, and nothing is stored', @wrong, -> $x { my Int %h = a => 1;
    ('element' => throws-a({ %h<a> = $x }, X::TypeCheck), 'new key' => throws-a({ %h<n> = $x }, X::TypeCheck), 'slice' => throws-a({ %h{'p', 'q'} = $x, $x }, X::TypeCheck), 'bind' => throws-a({ %h<b> := $x }, X::TypeCheck), 'list' => throws-a({ my Int %g = a => $x }, X::TypeCheck),
     'kept' => %h<a> == 1, 'no new keys' => alike(%h.keys.List, ('a',)), 'another typed hash' => do { my Str %s = y => 'b'; throws-a({ my Int %i = %s }) }) };
law 'a typed value cannot be dug into: no path is made', @words, -> $k { my Int %h; my $e = exception-of { %h{$k}<t> = 3; 1 }; $e.defined && equal(%h.elems, 0) };
law 'a missing value is the type object, and ++ starts from 0', @maps, -> $m { my Int %h = $m.list; %h<z> === Int && !(%h<z>:exists) && do { %h<z>++; %h<z> === 1 } };
law 'assigned to a plain hash, the type is left behind; bound or cloned, it stays', @maps, -> $m { my Int %h = $m.list; my %a = %h; my %b := %h; my %c := %h.clone; my Int %t = %h;
    ('assigned' => %a.of === Mu && %a !~~ Hash[Int], 'bound' => %b ~~ Hash[Int] && %b =:= %h, 'clone' => %c ~~ Hash[Int], 'equal' => alike(%a.Map, %h.Map) && alike(%c.Map, %h.Map) && alike(%t.Map, %h.Map)) };
law 'antipairs turns pairs round; invert spreads lists first', @maps, -> $m { my Int %h = $m.list; my Any %l = $m.map({ .key => [.value, .value + 1] });
    ('antipairs' => alike(%h.antipairs.sort({ .value }).map({ .key => .value }).List, %h.sort(*.key).map({ .value => .key }).List), 'invert' => alike(%l.invert.map({ "{.key}{.value}" }).sort.List, %l.kv.map(-> $k, $v { |$v.map({ "$_$k" }) }).sort.List)) };

# A hash on both sides of its own assignment.
law 'h = h, g is g laid over h; h = g, h is h laid over g', pairs-of(@maps, @maps, :n(120)), -> $m, $n { my %h = $m.list; my %g = $n.list; my %x = $m.list; my %y = $m.list; %x = %x, %g; %y = %g, %y; my %hg = |$m.list, |$n.list; my %gh = |$n.list, |$m.list;
    ('h, g' => alike(%x.Map, %hg.Map), 'g, h' => alike(%y.Map, %gh.Map), 'h, h' => do { %h = %h, %h; alike(%h.Map, $m.Hash.Map) }, 'other unchanged' => alike(%g.Map, $n.Hash.Map)) };
law 'the assignment gives the hash itself', pairs-of(@maps, @maps, :n(40)), -> $m, $n { my %h = $m.list; my %g = $n.list; my $r := (%h = %h, %g); $r =:= %h || alike($r.Map, %h.Map) };

law 'the methods give what they give on the plain hash', @maps, -> $m { my Int %t = $m.list; my %p = $m.list; my sub texts($l) { $l.map(*.raku).sort.List }
    ('pairs' => alike(texts(%t.pairs), texts(%p.pairs)), 'keys' => alike(%t.keys.sort.List, %p.keys.sort.List), 'values' => alike(%t.values.sort.List, %p.values.sort.List), 'kv' => equal(%t.kv.elems, 2 * %p.elems), 'elems' => equal(%t.elems, %p.elems), 'antipairs' => alike(texts(%t.antipairs), texts(%p.antipairs)),
     'grep' => alike(texts(%t.grep(*.value > 20)), texts(%p.grep(*.value > 20))), 'sort' => alike(%t.sort.map(*.value).List, %p.sort.map(*.value).List), 'max' => !$m || equal(%t.values.max, %p.values.max)) };
my class Plain { }
my @values = 42, 'x', (1, 2), [3, 4, 5], { bers => 200, bars => 100 }, { one => 1 }, 7.5, ();
my @objects = (^60).map({ (^rnd(5)).map({ (('a', 'b', 1, 2.5, Plain, True)[rnd(6)], @values[rnd(+@values)].item) }).eager.List.item }).List;
law 'invert of an object hash gives one pair for a plain value, one for each item of a list and for each pair of a hash', @objects, -> $l { my %h{Any}; %h{.[0]} = .[1] for $l.list; my @want = %h.keys.map(-> $k { my $v = %h{$k}; $v ~~ Iterable ?? |$v.list.map({ ($_, $k).raku }) !! ($v, $k).raku }).sort; alike(%h.invert.map({ (.key, .value).raku }).sort.List, @want.List) };

# With the values of Roast, and what is stored looked at after each refusal.
law 'each way to fill a typed hash, declared with a type or with of', [1], -> $ { my Int %h; %h = (a => 3, b => 7); my $one = %h.Map; %h<foo> = 8; %h{'c', 'd'} = (3, 4); my Int %s = :a(3); my %o of Int = :a(3); my %t of Str; %t<a> = 'b'; my Int %g; %g = %h;
    ('list' => alike($one, Map.new((a => 3, b => 7))), 'element and slice' => equal(+%h, 5) && alike(%h.Map, Map.new((a => 3, b => 7, foo => 8, c => 3, d => 4))), 'declared' => alike(%s.Map, Map.new((a => 3))) && alike(%o.Map, Map.new((a => 3))), 'Str' => same-str(%t<a>, 'b'), 'one to another' => equal(+%g, 5) && same-str(%g.pairs.sort.join, "a\t3b\t7c\t3d\t4foo\t8"), 'of' => %h.of === Int && %t.of === Str) };
law 'keyof is the type Str(Any), whatever the values are', [1], -> $ { my Int %h; my %p; my Str %s; my %i{Int}; my Int %j{Date}; ('typed' => %h.keyof === Str(Any), 'plain' => %p.keyof === Str(Any), 'Str' => %s.keyof === Str(Any), 'with keys' => %i.keyof === Int && %j.keyof === Date, 'of' => %j.of === Int) };
law 'a refused value leaves no key behind, whichever way it came', (<d foo 2 b>.list X ('set', 'hash', 'pair', 'slice', 'deep')).map(*.List).List, -> $k, $way { my Int %h = a => 3, z => 1; my Str %s = $k => 'b';
    my $e = exception-of { given $way { when 'set' { %h{$k} = 'foo' }; when 'hash' { %h = %s }; when 'pair' { %h = $k => 'b' }; when 'slice' { %h{$k, 'q'} = <c d> }; when 'deep' { %h{$k}<t> = 3 } }; 1 }; ('refused' => $e.defined, 'the type' => $way eq 'deep' || $e ~~ X::TypeCheck, 'no key' => !(%h{$k}:exists)) };
law 'Hash[Int, Any] checks in .new, in = and in :=', ('b', 1.5, 'x'), -> $v { my %h := Hash[Int, Any].new; ('new' => throws-a({ Hash[Int, Any].new('a', $v) }), '=' => throws-a({ %h<a> = $v }), ':=' => throws-a({ %h<a> := $v }), 'a good one' => do { %h<a> = 5; Hash[Int, Any].new('a', 1)<a> === 1 && %h<a> === 5 }, 'of Str' => throws-a({ my %s of Int = :a("3") }) && throws-a({ my %s of Str; %s<a> = 1; 1 })) };
law 'bound or cloned, Hash[Int, Int] stays what it is; assigned, it becomes a plain hash', ((1 => 2, 3 => 4), (7 => 0,), ()), -> $l { my Int %h{Int} = $l.list; my %b := %h; my %a = %h; my %c := %h.clone; my %d = %h.clone; ('bound' => %b ~~ Hash[Int, Int], 'assigned' => %a !~~ Hash[Int, Int], 'clone bound' => %c ~~ Hash[Int, Int], 'clone assigned' => %d !~~ Hash[Int, Int], 'values' => equal(+%a, +$l) && equal(+%c, +$l) && equal(+%d, +$l)) };
law 'a hash declared with {Int} takes Int keys, alone or in a slice, with :exists and :delete, and no strings', ((1, (2, 3, 4)), (0, (5, -1)), (10, (2**70, 3))), -> $k, $many { my %h{Int}; my @v = <a b c d e>; %h{$k} = 'a'; %h{$many.List} = @v[1 .. $many.elems]; my $there = %h{$many[0]}:exists; my $n = %h.elems; my $gone = %h{$many[0]}:delete;
    ('one' => same-str(%h{$k}, 'a'), 'slice' => so((1 ..^ $many.elems).map({ %h{$many[$_]} eq @v[$_ + 1] }).all), ':exists' => $there === True, ':delete' => same-str($gone, 'b') && (%h{$many[0]}:!exists) === True && equal(%h.elems, $n - 1), 'a string' => throws-a({ %h<a> = 1 }), 'strings' => throws-a({ %h<a b c> = 1, 2, 3 }), 'keyof' => %h.keyof === Int, 'of' => (%h{$many[0]}:!exists) === True) };
law 'of a hash declared with {Int} and no type is Mu', [1], -> $ { my %h{Int}; %h.of === Mu };    # (todo on Rakudo)
law 'antipairs of an object hash, worked out key by key', @objects, -> $l { my %h{Any}; %h{.[0]} = .[1] for $l.list; my %want; for %h.keys -> $k { my \v = %h{$k}<>; %want{(~$k.WHICH, v.raku).raku}++ }; my %got; for %h.antipairs -> $p { my \v = $p.key<>; %got{(~$p.value.WHICH, v.raku).raku}++ }; equal(%h.antipairs.elems, %h.elems) && alike(%got.Map, %want.Map) };
law 'two hashes in one assignment, h itself among them: the later value of a key stays', (({ :a(1) }, { :b(2) }), ({ :a(1), :b(2) }, { :b(4), :c(3) }), ({ }, { :x(1) }), ({ :q(5) }, { :q(6) })), -> $m, $n { my sub lay(*@l) { my %r; for @l -> $h { for $h.keys.sort -> $k { %r{$k} = $h{$k} } }; %r }; my %x = $m.pairs; my %y = $m.pairs; my %z = $m.pairs; my %g = $n.pairs;
    my $rx = (%x = %x, %g).Hash; my $ry = (%y = %g, %y).Hash; my $rz = (%z = %z, %z).Hash; ('h, g' => alike($rx.Map, lay($m, $n).Map) && alike(%x.Map, lay($m, $n).Map), 'g, h' => alike($ry.Map, lay($n, $m).Map) && alike(%y.Map, lay($n, $m).Map), 'h, h' => alike($rz.Map, lay($m).Map) && alike(%z.Map, lay($m).Map)) };

done-laws;
