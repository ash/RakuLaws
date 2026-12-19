# Laws behind roast/S02-types/subset-6e.t, type.t, is-type.t, nominalizables.t, sigils-and-types.t and generics.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

subset Even       of Int where * %% 2;
subset Positive   of Int where * > 0;
subset EvenPos    of Even where * > 0;
subset Short      of Str where *.chars <= 3;
subset SmallReal  of Real where -10 <= * <= 10;
subset NonEmpty   of Str where { .chars > 0 };
subset Digits     of Str where /^ \d+ $/;
subset Three      where 3;
subset OneOf      where 1 | 5 | 'five';
subset Anything   of Mu;
subset DefInt     of Int:D;
subset CoercedInt of Int();

my @ints   = flat small-ints(:max(25)), ints(:n(40));
my @mixed  = flat @ints, small-rats(:n(30)), 1e0, 2.5e0, strings(:n(30)), '12', '3', True, Any, Int, Str, Nil, [1], (2,);
my @defined = @mixed.grep(*.defined).list;
subset Undefined  of Int where !*.defined;

# The law of a subset: a value passes iff it is of the base type and the where is true.
law 'x ~~ Subset iff x ~~ Base and the where holds', @defined, -> $x {
    ('Even' => ($x ~~ Even) === ($x ~~ Int:D && $x %% 2), 'Positive' => ($x ~~ Positive) === ($x ~~ Int:D && $x > 0), 'Short' => ($x ~~ Short) === ($x ~~ Str:D && $x.chars <= 3),
     'SmallReal' => ($x ~~ SmallReal) === ($x ~~ Real:D && -10 <= $x <= 10), 'NonEmpty' => ($x ~~ NonEmpty) === ($x ~~ Str:D && $x.chars > 0),
     'Digits' => ($x ~~ Digits) === ($x ~~ Str:D && ?($x ~~ /^ \d+ $/)), 'Anything' => ($x ~~ Anything) === True) };
law 'a subset of a subset needs both conditions',  @defined, -> $x { ($x ~~ EvenPos) === (($x ~~ Even) && ($x ~~ Positive)) };
law 'a where that is a value smart-matches it; a junction any of them', @defined, -> $x { ($x ~~ Three) === so($x ~~ 3) && ($x ~~ OneOf) === so($x ~~ 1 | 5 | 'five') };
law 'a variable of a subset type takes exactly the values that match', @defined, -> $x { my Even $e; my Short $s; my SmallReal $r;
    ('Even' => ?(try { $e = $x; 1 }) === ($x ~~ Even), 'Short' => ?(try { $s = $x; 1 }) === ($x ~~ Short), 'SmallReal' => ?(try { $r = $x; 1 }) === ($x ~~ SmallReal)) };
law 'a parameter of a subset type binds exactly the values that match', @defined, -> $x { my sub even(Even $v) { 1 }; my sub short(Short $v) { 1 }; my sub pos(Positive $v) { 1 };
    ?(try even($x)) === ($x ~~ Even) && ?(try short($x)) === ($x ~~ Short) && ?(try pos($x)) === ($x ~~ Positive) };
law 'multi dispatch picks the subset candidate when it matches', @ints, -> $x { my multi f(Even $v) { 'even' }; my multi f(Int $v) { 'int' }; my multi g(Positive $v) { 'pos' }; my multi g(Int $v where * < 0) { 'neg' }; my multi g(0) { 'zero' };
    same-str(f($x), $x %% 2 ?? 'even' !! 'int') && same-str(g($x), $x > 0 ?? 'pos' !! $x < 0 ?? 'neg' !! 'zero') };
law 'an anonymous where on a parameter or a variable is the same test', @ints, -> $x { my sub f(Int $v where * %% 2) { 1 }; my sub g($v where { $_ ~~ Int && $_ > 0 }) { 1 };
    ?(try f($x)) === ($x ~~ Even) && ?(try g($x)) === ($x ~~ Positive) && ?(try { my Int $v where * > 0 = $x; 1 }) === ($x > 0) };
law 'a failed assignment leaves the old value',     @ints, -> $x { my Even $e = 2; try { $e = $x }; equal($e, $x %% 2 ?? $x !! 2) };
law 'the where is asked again on every assignment, also through ++', (-6 .. 6).list, -> $x { my Even $e = 2 * $x; my $ok = ?(try { $e++; 1 }); my Positive $p = $x.abs + 1; my $down = ?(try { $p -= $x.abs + 1; 1 });
    !$ok && $e == 2 * $x && !$down && $p == $x.abs + 1 };
law 'a subset is not a class: no instances, its values keep their type', @ints.grep(* %% 2).list, -> $x { my Even $e = $x; $e.WHAT === Int && $e ~~ Even && Even.^name eq 'Even' && !(try { Even.new; 1 } // False) || Even.new === 0 };
law 'the where is asked about type objects too', (Int, Str, Any, Num, Bool), -> \t { (t ~~ Undefined) === (t ~~ Int) && (t ~~ Anything) && !(t ~~ DefInt) };
law 'a variable of a subset type starts as the subset, undefined; Nil puts it back', @ints.grep(* %% 2).list, -> $x { my Even $e; my $start = $e; $e = $x; $e = Nil; $start === Even && !$start.defined && $e === Even };
law 'a subset of a definite type',                  @mixed, -> $x { ($x ~~ DefInt) === ($x ~~ Int:D) && ?(try { my sub f(DefInt $v) { 1 }; f($x) }) === ($x ~~ Int:D) };
law 'a subset of a coercion type coerces, then tests', (flat @ints, @ints.map(~*), 2.0, 3.7), -> $x { my CoercedInt $v = $x; my sub f(CoercedInt $p) { $p };
    $v ~~ Int && equal($v, $x.Int) && f($x) ~~ Int && equal(f($x), $x.Int) };
law 'a where can look at other parameters',        pairs-of(@ints, @ints), -> $a, $b { my sub ordered(Int $lo, Int $hi where * >= $lo) { 1 }; ?(try ordered($a, $b)) === ($b >= $a) };
law 'a subset in a signature of a block, a method and a return type', @ints, -> $x { my $block = -> Even $v { 1 }; my class C { method m(Positive $v) { 1 } }; my sub r($v --> Even) { $v };
    ?(try $block($x)) === ($x %% 2) && ?(try C.m($x)) === ($x > 0) && ?(try { r($x); 1 }) === ($x %% 2) };
law 'an array or a hash of a subset type checks every element', int-lists(:n(80)), -> $l { my Even @a; my Positive %h;
    ?(try { @a = $l.list; 1 }) === so($l.all %% 2) && ?(try { %h = $l.map({ "k$_" => $_ }); 1 }) === so($l.all > 0) && ?(try { @a.push(3); 1 }) === False };
law 'grep by a subset is grep by its condition',    int-lists(:n(80)), -> $l { alike($l.grep(Even).List, $l.grep(* %% 2).List) && alike($l.grep(Positive).List, $l.grep(* > 0).List) && equal($l.grep(EvenPos).elems, $l.grep({ $_ %% 2 && $_ > 0 }).elems) };

# Built-in type constraints (type.t).
my @typed = (Int, 0), (Int, -5), (Str, 'a'), (Str, ''), (Num, 1e0), (Rat, 1.5), (Bool, True), (Complex, 1i), (Array, [1]), (Hash, { a => 1 }), (List, (1, 2)), (Pair, a => 1), (Range, 1 .. 2), (Code, { 1 });
law 'a value smart-matches its own type and the types above it, not the others', pairs-of(@typed, @typed), -> $a, $b { my ($ta, $va) = |$a; my ($tb, $vb) = |$b;
    ($va ~~ $ta) && ($va ~~ Any) && ($va ~~ Mu) && ($va ~~ $tb) === ($va.WHAT ~~ $tb) && ($ta ~~ $tb) === ($ta.^mro.first(* === $tb).defined || $ta.^does($tb)) || ($ta ~~ $tb) === ($ta === $tb || $va.WHAT ~~ $tb) };
law 'a typed variable takes a value iff the value is of the type', pairs-of(@typed, @typed), -> $a, $b { my $value = $b[1];
    my Int $i; my Str $s; my Num $n; my Rat $r; my Bool $bo; my Complex $c; my Array $ar; my Hash $h; my List $l; my Pair $p; my Range $g; my Code $k;
    ?(try { $i = $value; 1 }) === ($value ~~ Int) && ?(try { $s = $value; 1 }) === ($value ~~ Str) && ?(try { $n = $value; 1 }) === ($value ~~ Num) && ?(try { $r = $value; 1 }) === ($value ~~ Rat)
    && ?(try { $l = $value; 1 }) === ($value ~~ List) && ?(try { $k = $value; 1 }) === ($value ~~ Code) && ?(try { $c = $value; 1 }) === ($value ~~ Complex) && ?(try { $h = $value; 1 }) === ($value ~~ Hash) };
law 'a typed parameter and a return type do the same check', pairs-of(@typed, @typed), -> $a, $b { my $value = $b[1];
    my sub an-int(Int $v) { 1 }; my sub a-str(Str $v) { 1 }; my sub real(Real $v) { 1 }; my sub pos(Positional $v) { 1 }; my sub ret-int($v --> Int) { $v }; my sub ret-num($v) returns Numeric { $v };
    ?(try an-int($value)) === ($value ~~ Int) && ?(try a-str($value)) === ($value ~~ Str) && ?(try real($value)) === ($value ~~ Real) && ?(try pos($value)) === ($value ~~ Positional)
    && ?(try { ret-int($value); 1 }) === ($value ~~ Int) && ?(try { ret-num($value); 1 }) === ($value ~~ Numeric) };
law ':D takes defined values, :U type objects, :_ both', (flat @typed.map(*[1]), @typed.map(*[0])), -> $x { my sub d(Any:D $v) { 1 }; my sub u(Any:U $v) { 1 }; my sub e(Any:_ $v) { 1 };
    ?(try d($x)) === $x.defined && ?(try u($x)) === !$x.defined && ?(try e($x)) && ($x ~~ Any:D) === $x.defined && ($x ~~ Any:U) === !$x.defined
    && ?(try { my Any:D $v = $x; 1 }) === $x.defined };
law 'a coercion type in a signature takes what it can coerce', (flat @ints, @ints.map(~*), small-rats(:n(30))), -> $x { my sub f(Int() $v) { $v }; my sub g(Str(Int) $v) { $v }; my sub h(Num(Real) $v) { $v };
    f($x) ~~ Int && equal(f($x), $x.Int) && (try g($x)).defined === ($x ~~ Int | Str) && (try g($x)) ~~ Str | Nil && (try h($x)).defined === ($x ~~ Real) };
law 'of, returns and --> name the same constraint', @ints, -> $x { my sub a($v --> Str) { $v }; my sub b($v) returns Str { $v }; my sub c($v) of Str { $v }; my $v of Int = $x;
    !(try { a($x); 1 }) && !(try { b($x); 1 }) && !(try { c($x); 1 }) && a(~$x) eq ~$x && &a.returns === Str && &c.of === Str && !(try { $v = 'no'; 1 }) };

# Sigils and roles (sigils-and-types.t), and `is Type` on variables (is-type.t).
law 'the sigil says the role: @ Positional, % Associative, & Callable', [1], -> $ { my @a; my %h; my &c = { 1 }; my $s;
    @a ~~ Positional && %h ~~ Associative && &c ~~ Callable && $s === Any && so (List, Array, Range, Buf).all ~~ Positional && so (Hash, Pair, Set, Bag, Mix, Map).all ~~ Associative
    && so (Sub, Block, Method, Routine, Code).all ~~ Callable && !(Str ~~ Positional) && !(Int ~~ Associative) };
law 'a Capture is both Positional and Associative', [1], -> $ { Capture ~~ Positional && Capture ~~ Associative && \(1) ~~ Positional };
law 'an @ or % variable can be bound only to its role', (flat @typed.map(*[1])), -> $x { ?(try { my @a := $x; 1 }) === ($x ~~ Positional) && ?(try { my %h := $x; 1 }) === ($x ~~ Associative) && ?(try { my &c := $x; 1 }) === ($x ~~ Callable) };
law 'is Type on a variable makes it that type, fresh each time', (1 .. 12).list, -> $n { my %b is BagHash; my %s is SetHash; my @buf is Buf; my %m is Map = a => 1; my @l is List = 1, 2;
    %b<a> += $n; %s<x> = True; @buf.push($n);
    %b ~~ BagHash && %b<a> == $n && %b.elems == 1 && %s ~~ SetHash && %s.elems == 1 && @buf ~~ Buf && @buf.elems == 1 && %m ~~ Map && %m !~~ Hash && @l ~~ List && @l !~~ Array };
law 'is Type on an attribute',                     (1 .. 12).list, -> $n { my class C { has %.h is BagHash; has @.a is Buf; method add($k) { %!h{$k}++; self } };
    my $c = C.new.add('k').add('k'); my $d = C.new; $c.h ~~ BagHash && $c.h<k> == 2 && $d.h.elems == 0 && $c.a ~~ Buf };
law 'is Type on a state variable: made once, kept between calls', (1 .. 12).list, -> $n { my sub counter { state %seen is BagHash; %seen<k>++; %seen<k> }; my @got = (counter() xx $n);
    alike(@got.List, (1 .. $n).List) };

# A role parameterized by a type (generics.t without the internals).
law 'a role with a type parameter checks with the type it was given', @mixed.grep(*.defined).list, -> $x { my role Box[::T] { has T $.v; method put(T $new) { $!v = $new; self }; method kind { T } };
    my class IntBox does Box[Int] { }; my class StrBox does Box[Str] { };
    IntBox.kind === Int && StrBox.kind === Str && ?(try { IntBox.new.put($x); 1 }) === ($x ~~ Int) && ?(try { StrBox.new(v => $x); 1 }) === ($x ~~ Str) && IntBox ~~ Box[Int] && IntBox !~~ Box[Str] && IntBox ~~ Box };
law 'a typed array or hash is parameterized by its type', [1], -> $ { my Int @a; my Str %h; my Int %k{Str}; my @plain;
    @a ~~ Array[Int] && @a.of === Int && @a ~~ Positional[Int] && %h ~~ Hash[Str] && %h.of === Str && %h ~~ Associative[Str] && @plain.of === Mu && @plain !~~ Array[Int] && Array[Int].new(1, 2).of === Int
    && !(try { Array[Int].new('a'); 1 }) && Array[Int] ~~ Array && !(Array ~~ Array[Int]) };

table 'subset-match', (@defined[^20] X (Even, Positive, Short, Digits, Three, OneOf, DefInt)).map(*.List), -> $x, $t { $x ~~ $t };

done-laws;
