# Laws behind roast/S02-types/capture.t, the parts capture.raku leaves out: what becomes a Capture and what refuses,
# wrong numbers of arguments, and names given twice.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @lists = (|int-lists(:n(50)), (42, 70)).List;
my @words = (|words-domain(:n(20)).grep(*.chars), 'a', 'b', 'c').List;

# Calling with a Capture.
law 'a Capture with too many or too few arguments is refused, however it was made', (0 .. 6).list, -> $n { my sub three($a, $b, $c) { "$a!$b!$c" }; my sub pass(|args) { three(|args) }; my sub names($a, $b, :$foo, :$baz) { "$a!$b!$foo!$baz" }; my @a = 1 .. $n; my $c = \(|@a); my $d = \(:foo<bar>, :baz<grtz>);
    ('|capture' => $n == 3 ?? three(|$c) eq '1!2!3' !! throws-a({ three(|$c) }), '|args' => $n == 3 ?? pass(|@a) eq '1!2!3' !! throws-a({ pass(|@a) }), 'names alone' => throws-a({ names(|$d) }), 'names and values' => names(1, 2, |$d) eq '1!2!bar!grtz') };
law 'a Capture matches the signature of a method when its arguments fit it', (0, 42, -7).List, -> $x { my class C { method foo(Int) { } }; my $s = C.^find_method('foo').signature; my @a = $x; my @b = $x, $x; ('a value' => ?(\(C, $x) ~~ $s), 'an array' => !(\(C, @a) ~~ $s), 'an array flattened' => ?(\(C, |@a) ~~ $s), 'two' => !(\(C, |@b) ~~ $s), 'a string' => !(\(C, ~$x) ~~ $s)) };
law 'each call has a Capture of its own', (0 .. 20).list, -> $n { my $kept; my sub keep(|args) { $kept = args }; keep($n, $n + 1); my $old = $kept; keep($n + 2, $n, 1); ?$kept && ?$old && !($kept === $old) && alike($old, \($n, $n + 1)) && alike($kept, \($n + 2, $n, 1)) };
law 'captures of a value and of a variable with that value are eqv, not the same', (0 .. 20).list, -> $n { my $a = $n; my $c1 = \(42); my $v = 42; my $c2 = \($v); my $c3 = \($a); ($c1 eqv $c2) && !($c1 === $c2) && ($c3 eqv \($n)) };
law 'what is not in a Capture is undefined', (0 .. 5).list, -> $i { my $c = \(|()); !defined(\()[$i]) && !defined($c[$i]) && !defined(\(|(1 xx $i))[$i]) && !defined(\()<a>) };
law 'a Capture of one array has one element, the array', @lists, -> $l { my @array = |$l; my $c = \(@array); equal(+$c, 1) && equal(+$c[0], $l.elems) && $c[0] =:= @array };
law 'a hash passed as an argument stays one positional', lists-of(@words, :n(30)), -> $l { my %h = $l.map({ $_ => True }); my sub f(|all) { (all.list.elems, all.hash.elems, all.raku) }; my ($p, $n, $s) = f(%h); $p == 1 && $n == 0 && ?($s ~~ /'(' \s* '{'/) };
law 'a name given twice: the last one wins, and both values are worked out', pairs-of((0 .. 9).list, (0 .. 9).list), -> $x, $y { CONTROL { when CX::Warn { .resume } }; my $c = $x; my $d = $x; my sub f(*%n) { %n.kv.List };
    ('the last' => alike(\(:a($x), :a($y)), \(:a($y))), 'side effects' => alike(\(:a($c--), :a($c *= 5)), \(:a(($x - 1) * 5))) && $c == ($x - 1) * 5, 'in a call' => alike(f(:a($d--), :a($d *= 5)), ('a', ($x - 1) * 5))) };
law 'a subclass of Capture has another WHICH', (1,), -> $ { my class Sub is Capture { }; Sub.new.WHICH !=== \().WHICH && Sub.new ~~ Capture };
law 'antipairs of a Capture: positions, then names, as values', @lists, -> $l { my %n = :72a, :x[3, 4]; my $c = \(|$l, |%n); my @a = $c.antipairs; alike(@a.head($l.elems).List, $l.kv.map(-> $i, $v { $v => $i }).List) && alike(@a.skip($l.elems).sort(*.value).List, (72 => 'a', [3, 4] => 'x')) };

# .Capture of other things.
my @shape = (|@lists.head(20).map(-> $l { ($l.List, (a => 1)) }), ((42,), (a => 42)), ((), (a => 1))).List;
law 'a list of any kind gives its pairs as names and the rest as positions', @shape, -> $l, $p { my $want = \(|$l, |%($p)); my @items = |$l, $p;
    ('List' => alike((|$l, $p).Capture, $want), 'Array' => alike([|$l, $p].Capture, $want), 'Seq' => alike((|$l, $p).Seq.Capture, $want), 'Slip' => alike(Slip.new(|$l, $p).Capture, $want)) };
law 'a Channel and a Supply give what they hold', @shape, -> $l, $p { my $want = \(|$l, |%($p)); my $c = Channel.new; $c.send($_) for |$l, $p; $c.close; alike($c.Capture, $want) && alike((supply { .emit for |$l, $p }).Capture, $want) };
law 'a Blob, a Buf and a utf8 give their numbers', lists-of((0 .. 255).list, :n(40)), -> $l { my @n = |$l; alike(Blob.new(@n).Capture, \(|@n)) && alike(Buf.new(@n).Capture, \(|@n)) && alike(utf8.new(|@n).Capture, \(|@n)) && alike(utf8.new(1, 2, 42).Capture, \(1, 2, 42)) };
law 'a Map, a hash, a Set, a Bag and a Mix give a name for each key, as a string', (|@lists.head(20), <a a b>.List, ('a', 'a', 'b', 42, <70>, <70>)).List, -> $l { my %count; %count{~$_}++ for $l.list; my %true = %count.keys.map({ $_ => True }); my %o{Any}; %o{$_} = ~$_ for $l.unique; my %text = %count.keys.map({ $_ => $_ });
    my $want = \(|%count); my $in = \(|%true); my $clash = $l.unique.elems != %count.elems;
    ('Map' => alike(Map.new(%count.pairs).Capture, $want), 'Hash' => alike(%count.Capture, $want), 'object hash' => $clash || alike(%o.Capture, \(|%text)), 'Set' => $clash || alike($l.Set.Capture, $in) && alike($l.SetHash.Capture, $in), 'Bag' => $clash || alike($l.Bag.Capture, $want) && alike($l.BagHash.Capture, $want), 'Mix' => $clash || alike($l.Mix.Capture, $want) && alike($l.MixHash.Capture, $want)) };
law 'pairs whose keys are not strings give names that are', (1,), -> $ { my class Named { method Str { 'foo' } }; alike((Named.new => 42,).Capture, \(:foo(42))) && alike(((Named) => 42,).Capture, \(:foo(42))) && alike((<10> => <20>, 30 => 40, 1.5 => 1.5).Capture, %('10' => <20>, '30' => 40, '1.5' => 1.5).Capture) };
law 'a Pair gives its key and its value by name', pairs-of(@words, (0 .. 9).list), -> $k, $v { my $c = ($k => $v).Capture; same($c<key>, $k) && same($c<value>, $v) && equal($c.list.elems, 0) };
law 'a Capture and a Match are their own Capture', @words, -> $w { my $a = $w; my $b := 70; my $c = \($a, :$b); my $m = $w.match(/./); alike($c.Capture, $c) && alike($m.Capture, $m) && alike($m.Capture.list, $m.list) };
law 'a range or a list without an end has no Capture as a list', ('(1..*).list.Capture', '(my @ = 1..*).Capture', '(1, 2 ... *).List.Capture').List, -> $p { my $e = exception-of({ EVAL $p }); $e ~~ X::Cannot::Lazy && $e.action eq 'create a Capture from' };
law 'a single value, code, a signature, a version and a regex have no Capture', (1,), -> $ { my @all = True, 'x', 42, 42e0, <42>, <42e0>, (-> $a, :$b { }), :(\SELF: $a, :$b), v42, rx/./, sub { }, { 1 }; my @bad = @all.grep({ !(throws-a({ .Capture }, X::Cannot::Capture) === True) });
    ('values' => @bad.elems == 0, 'Whatever' => throws-a({ ((*)).Capture }, X::Cannot::Capture), 'HyperWhatever' => throws-a({ ((**)).Capture }, X::Cannot::Capture), 'WhateverCode' => throws-a({ ((*.so)).Capture }, X::Cannot::Capture)) };
law 'a Failure that was handled, and the type, have no Capture; one that was not throws itself', (1,), -> $ { my class X::Meows is Exception { }; my sub meow { X::Meows.new.fail }; throws-a({ Failure.Capture }, X::Cannot::Capture) && throws-a({ given Failure.new { .so; .Capture } }, X::Cannot::Capture) && throws-a({ meow().Capture }, X::Meows) };
law 'a utf8 made from an array gives its numbers', lists-of((0 .. 127).list, :n(40)), -> $l { my @n = |$l; alike(utf8.new(@n).Capture, \(|@n)) && alike(utf8.new(@n).list.List, @n.List) };

done-laws;
