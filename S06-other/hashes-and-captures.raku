# Laws behind roast/S06-other/anon-hashes-vs-blocks.t, introspection.t and pairs-as-lvalues.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints  = small-ints(:max(9));
my @lists = int-lists(:n(40));

law 'hash() is a new empty Hash wherever it stands', @ints, -> $x { my %h = (:foo(hash), :bar(hash())); my $ref; $ref //= hash(); $ref<a> = $x; my $other = hash(); my $kept = $x; $kept //= hash(); ('in a hash' => %h<foo>.WHAT === Hash && %h<bar>.WHAT === Hash && equal(%h<foo>.elems, 0), 'after //=' => $ref.WHAT === Hash && equal($ref<a>, $x), 'new each time' => equal($other.elems, 0), 'a defined value stays' => $kept === $x) };
law 'braces around a hash variable, a dynamic one too, are a hash with its contents, and a copy', @lists, -> $l { my %*dyn = $l.map({ "k$_" => $_ }); my %plain = %*dyn; my $a = { %*dyn }; my $b = { %plain }; my $c = { %*dyn, extra => 1 }; my $same = alike(%($a), %plain) && alike(%($b), %plain); $a<new> = 1; ('hash' => $a ~~ Hash && $b ~~ Hash && { %*dyn } ~~ Hash, 'contents' => $same, 'with more' => equal($c.elems, %plain.elems + 1), 'a copy' => !(%*dyn<new>:exists)) };
law 'braces with a pair made by R=> are a hash of the turned pair', @ints, -> $x { equal({ $x R=> "a" }<a>, $x) && { $x R=> "a" } ~~ Hash && equal({ "a" => $x }<a>, $x) };
my multi many(1, 2) { 'm1' }; my multi many(1) { 'm2' }; my multi many() { 'm3' }; my multi many(Str $s, *@r) { 'm4' };
law 'a capture matches the signature of a multi when some candidate would take it', (\(1, 2), \(1), \(), \('a'), \('a', 1, 2, 3), \(2), \(1, 3), \(1, 2, 3), \(2.5)).map(*.item).List, -> $c { my $taken = !exception-of({ many(|$c) }).defined; my $want = $c.elems == 0 || $c[0] ~~ Str || ($c[0] eqv 1 && ($c.elems == 1 || $c.elems == 2 && $c[1] eqv 2)); ('match' => !$want || ?($c ~~ &many.signature), 'call' => $taken === $want, 'cando' => ?&many.cando($c) === $want) };
law 'a sub whose parameters are all optional takes the empty capture', [1], -> $ { my sub a(Str :@foo) { 'a' }; my sub b(:$x, :%h, Int :$n = 5) { 'b' }; my sub c($x?, *@r, *%h) { 'c' }; my $c = \(); so((&a, &b, &c).map(-> &f { ?&f.cando($c) && ?($c ~~ &f.signature) && !exception-of({ f(|$c) }).defined }).all) && same-str(a(|$c) ~ b(|$c) ~ c(|$c), 'abc') };
law 'a signature of named parameters binds the pairs of a list, by their names', pairs-of(@ints, @ints), -> $x, $y { my ($t, $m); :(:type($t), :motivation($m)) := (type => $x, motivation => $y); my ($a, $b); :(:a($a), :b($b)) := (b => $y, a => $x); my ($c, $v); $v = $x; :(:$c is raw) := \(:c($v)); $c = $y; ('in order' => alike(($t, $m), ($x, $y)), 'in another order' => alike(($a, $b), ($x, $y)), 'raw' => equal($v, $y)) };

done-laws;
