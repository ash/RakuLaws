# Laws behind roast/S03-smartmatch/capture-signature.t and signature-signature.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @args = (), (1,), ('a',), (1, 2), (1, 'a'), ('a', 1), (1, 2, 3), (1.5,), (1, 2.5), ([1, 2],), ((1, 2), 3), (Int,), ('a', 'b', 'c');
my @sigs = :(), :($a), :(Int $a), :(Str $a), :($a, $b), :(Int $a, Int $b), :(Int $a, Str $b), :($a, $b?), :($a, *@rest), :(*@all), :(Int $a, *@rest), :(Numeric $a), :(Int:D $a), :($a, $b, $c),
           :(@a), :(@a, $b), :(Int $a where { .defined && $_ > 0 }), :($a = 5), :(Str $a, Str $b, Str $c), :(Real $a, Real $b);
# The same parameter lists as blocks, to try a call with.
my @callers = -> { 1 }, -> $a { 1 }, -> Int $a { 1 }, -> Str $a { 1 }, -> $a, $b { 1 }, -> Int $a, Int $b { 1 }, -> Int $a, Str $b { 1 }, -> $a, $b? { 1 }, -> $a, *@rest { 1 }, -> *@all { 1 },
              -> Int $a, *@rest { 1 }, -> Numeric $a { 1 }, -> Int:D $a { 1 }, -> $a, $b, $c { 1 }, -> @a { 1 }, -> @a, $b { 1 }, -> Int $a where { .defined && $_ > 0 } { 1 }, -> $a = 5 { 1 }, -> Str $a, Str $b, Str $c { 1 },
              -> Real $a, Real $b { 1 };
my @cases = pairs-of(@args, (^@sigs).list, :n(600));

law 'a Capture matches a Signature iff a call with those arguments binds', @cases, -> @a, $k { my $c = Capture.new(:list(@a.list)); same($c ~~ @sigs[$k], ?(try @callers[$k](|@a))) };
law 'a List matches a Signature as its arguments would', @cases, -> @a, $k { same(@a.List ~~ @sigs[$k], \(|@a) ~~ @sigs[$k]) && same([|@a] ~~ @sigs[$k], \(|@a) ~~ @sigs[$k]) };
law 'the count decides when there are no types', pairs-of(@args, (0 .. 4).list), -> @a, $n { my @plain = :(), :($a), :($a, $b), :($a, $b, $c), :($a, $b, $c, $d); same(\(|@a) ~~ @plain[$n], +@a == $n) };
law 'a slurpy takes any number, an optional takes one or none', @args, -> @a { \(|@a) ~~ :(*@x) && same(\(|@a) ~~ :($a?), +@a <= 1) && same(\(|@a) ~~ :($a, *@x), +@a >= 1) && same(\(|@a) ~~ :($a, $b = 0, $c?), 1 <= +@a <= 3) };
law 'named arguments are matched by name',   pairs-of((1 .. 5).list, <x y z>), -> $v, $name { my $c = Capture.new(:hash(%($name => $v)));
    same($c ~~ :(:$x), $name eq 'x') && same($c ~~ :(:$x!), $name eq 'x') && same($c ~~ :(:$y, :$z), $name ne 'x') && $c ~~ :(*%all) && same($c ~~ :(Int :$x), $name eq 'x') && same($c ~~ :(Str :$x), False)
    && same({ $name => $v } ~~ :(:$x), $name eq 'x') };
law 'x !~~ signature is the negation',       @cases, -> @a, $k { same(\(|@a) !~~ @sigs[$k], !(\(|@a) ~~ @sigs[$k])) };
law 'a Capture and a Signature are of their types', @cases, -> @a, $k { \(|@a) ~~ Capture && @sigs[$k] ~~ Signature && !(@sigs[$k] ~~ Capture) && !(\(|@a) ~~ Signature) };

# Signature against Signature: the left one accepts no more than the right one.
my @narrow = :(Int $a), :(Int $a, Int $b), :(Str $a), :(Int $a, Str $b), :(Int:D $a);
my @wide   = :(Any $a), :($a), :(Numeric $a), :(Cool $a), :(Any $a, Any $b), :($a, $b), :(Real $a, Cool $b), :(Mu $a), :(Int $a), :(Str $a);
law 'a signature matches itself',            @sigs, -> $s { $s ~~ $s };
law 'a narrower signature matches a wider one of the same shape, and not the reverse', pairs-of(@narrow, @wide), -> $n, $w {
    my @nt = $n.params.map(*.type); my @wt = $w.params.map(*.type); my $fits = +@nt == +@wt && ?all((^@nt).map(-> $i { @wt[$i].ACCEPTS(@nt[$i]) }));
    same($n ~~ $w, $fits) && ($fits && !($n eqv $w) && !(?all((^@nt).map(-> $i { @nt[$i].ACCEPTS(@wt[$i]) }))) ?? !($w ~~ $n) !! True) };
law 'signatures with different numbers of required parameters do not match', pairs-of((0 .. 3).list, (0 .. 3).list), -> $m, $n { my @plain = :(), :($a), :($a, $b), :($a, $b, $c); same(@plain[$m] ~~ @plain[$n], $m == $n) };
law 'parameter names do not matter for positionals', [1], -> $ { :($a) ~~ :($b) && :(Int $x, Str $y) ~~ :(Int $p, Str $q) && :($a, $b) ~~ :($c, $d) };

done-laws;
