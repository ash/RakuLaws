# Laws behind roast/S12-subset/subtypes.t, type-subset.t and multi-dispatch.t (the laws of one subset are in S02-types/subset.raku)
# Not covered: the run-the-compiler tests of package scope in type-subset.t.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints  = flat small-ints(:max(30)), ints(:n(60));
my @mixed = flat @ints, small-rats(:n(30)), strings(:n(30)), 2.5e0, True;

# A chain of subsets accepts the conjunction of its conditions.
my $first; my $second; my $third;
subset Level1 of Int    where { $first++;  $_ %% 2 };
subset Level2 of Level1 where { $second++; $_ %% 3 };
subset Level3 of Level2 where { $third++;  $_ > 0 };
law 'a chain accepts exactly the conjunction',     @mixed, -> $x { my $i = $x ~~ Int;
    ('1' => ($x ~~ Level1) === ($i && $x %% 2), '2' => ($x ~~ Level2) === ($i && $x %% 6), '3' => ($x ~~ Level3) === ($i && $x %% 6 && $x > 0)) };
law 'each condition is asked once, from the base outwards, until one is false', @ints, -> $x { $first = $second = $third = 0; my $r = $x ~~ Level3;
    ('first' => equal($first, 1), 'second' => equal($second, $x %% 2 ?? 1 !! 0), 'third' => equal($third, $x %% 6 ?? 1 !! 0)) };
law 'a chain in variables, parameters, attributes, returns and arrays', @ints, -> $x { my $ok = $x %% 6 && $x > 0; my sub p(Level3 $v) { $v }; my sub r($v --> Level3) { $v }; my class C { has Level3 $.v; method m(Level3 :$n!) { $n } };
    ('variable' => ?(try { my Level3 $v = $x; 1 }) === $ok, 'parameter' => ?(try { p($x); 1 }) === $ok, 'return' => ?(try { r($x); 1 }) === $ok, 'attribute' => ?(try { C.new(v => $x); 1 }) === $ok, 'named' => ?(try { C.m(n => $x); 1 }) === $ok, 'array' => ?(try { my Level3 @a = 6, $x; 1 }) === $ok) };
my @conditions = (* %% 2, * %% 3, * > 0, * < 20, *.is-prime, { $_ ~~ -9 .. 9 }, * ** 2 > 50);
law 'a subset made from any conditions, in any nesting', pairs-of(@ints, (^49).list), -> $x, $n { my &p = @conditions[$n div 7]; my &q = @conditions[$n % 7]; my subset P of Int where &p; my subset Q of P where &q; my subset Both of Int where { p($_) && q($_) };
    my $want = ?(p($x) && q($x)); ('nested' => ($x ~~ Q) === $want, 'together' => ($x ~~ Both) === $want, 'where on a subset' => ?(try { my P $v where &q = $x; 1 }) === $want) };

# What a where can be.
law 'a where is a smart-match: a value, a range, a regex, a type, a junction, a block, a sub', @mixed, -> $x { my sub big($v) { $v ~~ Real && $v > 10 }; my &blk = { $_ ~~ Str }; my subset IsFive where 5; my subset OneToNine of Real where 1 .. 9; my subset Vowel of Str where / <[aeiou]> /; my subset IntOrRat where Int | Rat; my subset Long where { $_ ~~ Str && .chars > 3 }; my subset Big where &big; my subset IsText where &blk;
    ('value' => ($x ~~ IsFive) === so($x ~~ 5), 'range' => ($x ~~ OneToNine) === ($x ~~ Real && so $x ~~ 1 .. 9), 'regex' => ($x ~~ Vowel) === ($x ~~ Str && so $x ~~ / <[aeiou]> /), 'types' => ($x ~~ IntOrRat) === so($x ~~ Int | Rat), 'block' => ($x ~~ Long) === ($x ~~ Str && $x.chars > 3), 'sub' => ($x ~~ Big) === ?big($x), 'block in a variable' => ($x ~~ IsText) === ($x ~~ Str)) };
law 'a smart-match with a subset is a Bool',       @mixed, -> $x { ($x ~~ Level1) ~~ Bool && ($x ~~ Level3) ~~ Bool && (Level3 ~~ Int) === True };
law 'the where sees the variables around it as they are when it is asked', pairs-of(@ints, (1 .. 12).list), -> $x, $n { my $of = 1; my subset Multiple of Int where { $_ %% $of }; my $always = $x ~~ Multiple; $of = $n; $always && ($x ~~ Multiple) === ($x %% $n) };
law 'the topic of a where cannot be assigned',     @ints, -> $x { my subset Writes of Int where { $_ = 1; True }; my sub f($v where { $^w = 1 }) { }; throws-a({ my Writes $v = $x }) && throws-a({ f($x) }) };
law 'a where that fails throws its own message',   @ints, -> $x { my subset Even of Int where { $_ %% 2 or die "$_ is odd" }; my $e = exception-of({ my Even $v = $x }); $x %% 2 ?? !$e.defined !! $e.defined && same-str($e.message, "$x is odd") };

# Subsets of classes and roles.
law 'a name can be a class in one block and a subset in the next', @ints, -> $x { my $class = do { my class Two { has $.v }; Two.new(v => $x) }; my $in = do { my subset Two of Int where { $_ > 0 }; $x ~~ Two }; same($class.v, $x) && $class.^name eq 'Two' && $in === ($x > 0) };
law 'a subset of a class or a role',               @ints, -> $x { my class C { has $.a }; my role R { }; my class D is C does R { }; my subset SC of C where { .a > 0 }; my subset SR of R; my subset SRP of R where { .a > 0 };
    ('class' => (C.new(a => $x) ~~ SC) === ($x > 0), 'child' => (D.new(a => $x) ~~ SC) === ($x > 0), 'role' => D.new(a => $x) ~~ SR && C.new(a => $x) !~~ SR, 'both' => (D.new(a => $x) ~~ SRP) === ($x > 0), 'mixin' => ($x but R) ~~ SR, 'type object' => R ~~ SR && D ~~ SR) };
law 'a subset of a type with a name of several parts', @ints, -> $x { my subset Int::Odd of Int where { !($_ %% 2) }; my Str subset MyStr; ($x ~~ Int::Odd) === !($x %% 2) && !Int::Odd.defined && Int::Odd.^name eq 'Int::Odd' && "$x" ~~ MyStr && $x !~~ MyStr };
law ':D on a subset asks for a defined value too', flat(@ints[^40], Int), -> $x { my subset Loose where { !.defined || $_ > 2 }; my sub f(Loose:D $v) { 1 }; my sub g(Loose $v) { 1 }; ?(try f($x)) === ($x.defined && $x > 2) && ?(try g($x)) === (!$x.defined || $x > 2) };

# Dispatch.
law 'multis on a partition by where pick the part', @ints, -> $x { my multi size(Int $n where * < 0) { 'negative' }; my multi size(0) { 'zero' }; my multi size(Int $n where 1 .. 9) { 'small' }; my multi size(Int $n) { 'large' }; my multi my-abs(Int $n where { $^n >= 0 }) { $n }; my multi my-abs(Int $n where { $^n < 0 }) { -$n };
    same-str(size($x), $x < 0 ?? 'negative' !! $x == 0 ?? 'zero' !! $x < 10 ?? 'small' !! 'large') && equal(my-abs($x), $x.abs) };
law 'among subsets that match, the first declared wins', pairs-of(@ints, (^49).list), -> $x, $n { my &p = @conditions[$n div 7]; my &q = @conditions[$n % 7]; my subset P of Int where &p; my subset Q of Int where &q; my multi f(P $v) { 'P' }; my multi f(Q $v) { 'Q' }; my multi f(Int $v) { 'neither' };
    same-str(f($x), p($x) ?? 'P' !! q($x) ?? 'Q' !! 'neither') };
law 'recursion by a value candidate',              (0 .. 20).list, -> $n { my multi fact(0) { 1 }; my multi fact(Int $k where * > 0) { $k * fact($k - 1) }; equal(fact($n), [*] 1 .. $n) };
law 'a where on a capture and on a slurpy',        int-lists(:n(80)), -> $l { my sub c(|c where { c.elems == 2 }) { 1 }; my sub s(*@v where { @v.elems > 1 && @v[0] < @v[1] }) { 1 }; ?(try c(|$l)) === ($l.elems == 2) && ?(try s(|$l)) === ($l.elems > 1 && $l[0] < $l[1]) };
law 'a where in a declaration list',               pairs-of(@ints, @ints), -> $a, $b { my $ok = $a > 0 && $b %% 2; ?(try { my ($p where * > 0, $q where * %% 2) = $a, $b; $p == $a && $q == $b }) === $ok };
law 'the junction of types in a where takes :D and :U', (1, Int, 2e0, Num, 1.5, Rat, 'x', Str), -> $x { my subset J of Cool where Int:U | Num:D | Rat:D; my sub f($v where Int:U | Num:D | Rat:D) { 1 }; my $want = $x === Int || ($x.defined && $x ~~ Num | Rat).so; ($x ~~ J) === $want && ?(try f($x)) === $want };
law 'a failed subset check names the subset',      @ints.grep(* %% 2).list, -> $x { my subset Interesting of Int where !(* %% 2); my class C { has Interesting $.v }; my sub f(Interesting $v) { }; my $e = exception-of({ my Interesting $v = $x }); my $f = exception-of({ f($x) }); my $c = exception-of({ C.new(v => $x) });
    ('assignment' => $e ~~ X::TypeCheck::Assignment && $e.message.contains('Interesting'), 'parameter' => $f ~~ X::TypeCheck::Binding::Parameter && $f.message.contains('Interesting'), 'attribute' => $c ~~ X::TypeCheck && $c.message.contains('Interesting')) };

done-laws;
