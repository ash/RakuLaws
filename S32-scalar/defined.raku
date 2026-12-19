# Laws behind roast/S32-scalar/defined.t, undef.t and perl.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

use MONKEY-SEE-NO-EVAL;

# Values of many kinds, the ones that look empty or false among them.
my @values = flat ints(:n(30)), rats(:n(20)), finite-nums(:n(20)), strings(:n(30)), complexes(:n(10)), True, False, NaN, Inf,
    $(), $[], ${}, $(1, 2), $[Any], ('a' => 5), (Any => Any), Order::Less, 1 .. 3, set(), bag(<a a>), 'x'.IO, -> { }, &defined, Date.new(2000, 1, 1), now,
    Blob.new, Version.new('1'), /x/, Empty.List;
my @types  = Mu, Any, Cool, Int, Num, Rat, Str, Bool, Complex, List, Array, Hash, Map, Pair, Range, Set, Bag, Date, DateTime, IO::Path, Code, Sub,
    Numeric, Real, Positional, Callable, Exception, Failure, Nil, Junction.WHAT, Blob, Regex;
class Dog { }

law 'every value is defined',              @values, -> $v {
    ('sub' => defined($v) === True, 'method' => $v.defined === True, 'DEFINITE' => $v.DEFINITE === True, '//' => ($v // 'other') === $v,
     ':D' => $v ~~ Mu:D, 'with' => (do with $v { 1 } else { 2 }) == 1) };
law 'no type object is defined',           @types, -> Mu \T {
    ('sub' => defined(T) === False, 'method' => T.defined === False, 'DEFINITE' => T.DEFINITE === False,
     ':U' => T ~~ Mu:U, 'with' => (do with T { 1 } else { 2 }) == 2) };
law 'defined is a Bool, and it is the negation of !defined', (flat @values, @types.grep({ $_ !=== Mu && $_.^name ne 'Junction' })), -> $v {
    defined($v) ~~ Bool && $v.defined ~~ Bool && (!defined($v)) === !$v.defined };
law 'a variable is defined exactly when it holds a value', @values, -> $v {
    my $x;
    my @steps = $x.defined;
    $x = $v;       @steps.push: $x.defined;
    $x = Nil;      @steps.push: $x.defined;
    $x = $v;       @steps.push: $x.defined;
    $x = Mu;       @steps.push: $x.defined;
    $x = $v; undefine($x); @steps.push: $x.defined;
    undefine($x);  @steps.push: $x.defined;          # twice is as good as once
    @steps eqv [False, True, False, True, False, False, False] };
law 'Nil gives a typed variable its type back', pairs-of(ints(:n(30)), strings(:n(30))), -> $i, $s {
    my Int $n = $i; my Str $t = $s; my Dog $spot .= new; my $d is default(42) = $i;
    my @was = $n.defined, $t.defined, $spot.defined;
    $n = Nil; $t = Nil; $spot = Nil; $d = Nil;
    @was eqv [True, True, True] && $n === Int && $t === Str && $spot === Dog && $d === 42 };
law 'an array or a hash is defined, whatever is in it or done to it', int-lists, -> @l {
    my @a = @l; my %h = @l.map({ $_ => 1 });
    my @was = defined(@a), defined(%h);
    undefine(@a); undefine(%h);
    ('before' => @was eqv [True, True], 'after' => defined(@a) && defined(%h), 'emptied' => @a.elems == 0 && %h.elems == 0,
     'Nil' => do { my @b = @l; @b = Nil; defined(@b) }) };
law 'undefine empties the array and hash a scalar holds too', int-lists, -> @l {
    my @a = @l; my $ref = @a; my %h = @l.map({ $_ => 1 }); my $href = %h;
    undefine(@a); undefine(%h);
    $ref ~~ Array && defined($ref) && +$ref == 0 && $href ~~ Hash && defined($href) && +$href.keys == 0 };
law 'what an array or hash does not have is undefined', int-lists, -> @l {
    my @a = @l; my %h = @l.map({ "k$_" => 1 });
    ('past the end' => !defined(@a[+@a]) && !defined(@a[+@a + 5]), 'elements' => so @a.map(*.defined).all, 'missing key' => !defined(%h<nothing>),
     'no autovivification' => !(%h<nothing>:exists) && @a.elems == @l.elems, 'keys' => so %h.keys.map({ defined(%h{$_}) }).all,
     'deleted' => do { my %g = %h; my @gone = %g.keys.map({ %g{$_}:delete }); so @gone.map(*.defined).all && !defined(%g<k0>:delete) }) };
law 'pop and shift give every element, then something undefined', int-lists, -> @l {
    my @a = @l; my @b = @l;
    my @popped  = (^@l).map({ @a.pop });
    my @shifted = (^@l).map({ @b.shift });
    ('pop' => @popped eqv @l.reverse.Array, 'shift' => @shifted eqv @l.Array,
     'empty' => !defined(try @a.pop) && !defined(try @b.shift)) };
law 'a typed variable never assigned, and what is inside it, is undefined', [1], -> $ {
    my Array $a; my Hash $h; my Dog $spot;
    !defined($a) && !defined($a[0]) && !defined($h) && !defined($h<x>) && !defined($h) && !defined($spot) && defined(Dog.new) };
law 'a parameter not passed is undefined', @values, -> $v {
    my sub f($a, $b?, :$c) { ($a.defined, $b.defined, $c.defined) }
    f($v) eqv (True, False, False) && f($v, $v) eqv (True, True, False) && f($v, c => $v) eqv (True, False, True) };
law '* in a list assignment skips a value', triples-of(@values, @values, @values), -> $a, $b, $c {
    my ($x, $y, $z);
    (*, *, $x) = ($a, $b, $c);
    (*, $y, *) = ($a, $b, $c);
    ($z, *, *) = ($a, $b, $c);
    $x === $c && $y === $b && $z === $a };
law 'undefine returns the variable, to be assigned again', pairs-of(@values, @values), -> $a, $b {
    my $x = $a;
    undefine($x) = $b;
    $x === $b };
# Not for an array or hash held in the scalar: undefine empties that in place.
law 'temp undefine: undefined inside, the old value after', @values.grep({ $_ !~~ Iterable | Associative }).list, -> $v {
    my $b = $v; my $d is default(42) = $v; my @inside;
    { undefine temp $b; temp undefine($d) = 'baz'; @inside = $b.defined, $d; }
    @inside eqv [False, 'baz'] && $b === $v && $d === 42 };
law 'an undefined number is 0 in arithmetic', small-ints, -> $n {
    quietly { ((Any) + $n == $n) && ($n + (Any) == $n) && ((Any) * $n == 0) && ($n * (Any) == 0) && ((Any) * (Any) == 0) } };

# perl.t: a scalar is written as what it holds.
law 'the raku of a scalar is the raku of its value, and evaluates to it', (flat ints(:n(40)), rats(:n(40)), strings(:n(40)), finite-nums(:n(20))), -> $v {
    my $a = $v;
    ('raku' => same-str($a.raku, $v.raku), 'round trip' => alike(EVAL($a.raku), $v), 'again' => same-str(EVAL($a.raku).raku, $a.raku),
     'any value fits' => do { my $ra = EVAL($a.raku); $ra.VAR.of =:= Mu }) };
law 'a Rat is written in lowest terms, however it was made', pairs-of(ints(:n(40)).grep({ .abs < 10 ** 9 }), positives(:n(40)).grep(* < 10 ** 9)), -> $n, $d {
    my $r = $n / $d;
    alike(EVAL($r.raku), $r) && same-str((($n * 6) / ($d * 6)).raku, $r.raku) };

done-laws;
