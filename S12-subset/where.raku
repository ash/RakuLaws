# Laws behind roast/S12-subset/subtypes.t, its second half: what a where may be and where it may stand, subsets with and without
# conditions as the type of parameters, arrays and hashes (subtypes.raku has the laws of chains and of dispatch).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat (-3 .. 8), ints(:n(40));
my @values = flat @ints[^20], 'text', '', 2.5, 1e0, True;
sub lives(&c) { my $e = exception-of(&c); !$e.defined }

# Code in a where: a sub, a block or a WhateverCode, in every place where a where can stand.
my $answer; my @asked; my &check;
sub ask($v) { @asked.push($v); $answer }
my @codes = (('sub', &ask), ('block', { @asked.push($^v); $answer }), ('Whatever', *.map({ @asked.push($_); $answer }).head));
my subset Checked where &check;
sub in-sub($, $x where &check, *@) { $x }
class Asks {
    method one($, $x where &check, *@) { $x }
    method named(:$x where &check) { $x }
    method nested(*@ ($x where &check, *@ ($, $, $, $y where &check, *@))) { ($x, $y) } }
sub asked-only(*@v) { @asked.elems > 0 && so @asked.map(-> $a { so @v.map({ $_ eqv $a }).any }).all }
law 'code after where is called with the value, and its answer decides', (@codes X (True, False) X @values).map({ (|$_[0], $_[1], $_[2]) }).List, -> $kind, &code, $yes, $x { &check = &code; $answer = $yes; my $got;
    my &try-it = -> &c { @asked = (); $got = Nil; my $ok = lives({ $got = c() }); ($ok === $yes) && asked-only($x) && (!$yes || $got eqv $x) };
    ('subset' => do { @asked = (); ($x ~~ Checked) === $yes && asked-only($x) }, 'variable' => try-it({ my $v where &check = $x; my $w = $v; $w }), 'typed by a subset' => try-it({ my Checked $v = $x; my $w = $v; $w }),
     'sub' => try-it({ in-sub(Nil, $x, 1, 2) }), 'method' => try-it({ Asks.one(Nil, $x, 1, 2) }), 'named' => try-it({ Asks.named(:$x) })) };
law 'two wheres in nested signatures are both asked, each with its own value', (@codes X (True, False) X (1 .. 5)).map({ (|$_[0], $_[1], $_[2]) }).List, -> $kind, &code, $yes, $n { &check = &code; $answer = $yes; my ($a, $b) = 10 * $n, 10 * $n + 3; @asked = (); my $got; my $ok = lives({ $got = Asks.nested($a, 99, 70, 10, $b, |(1 .. $n)) });
    ('taken' => $ok === $yes, 'values' => !$yes || alike($got, ($a, $b)), 'asked' => asked-only($a, $b) && (!$yes || @asked.unique.elems == 2)) };
law 'a signature with wheres matches a capture when every where agrees', (@codes X (True, False) X (1 .. 5)).map({ (|$_[0], $_[1], $_[2]) }).List, -> $kind, &code, $yes, $n { &check = &code; $answer = $yes; @asked = (); my $m = \(Nil, $n, 50, :y(-$n)) ~~ :($, $x where &check, *@, *% (:$y where &check)); ('match' => $m === $yes, 'asked' => asked-only($n, -$n)) };

# Types in a where: which values each of these four takes, worked out by hand.
my &b1 := -> $x where Int | Num { $x };
my &b2 := -> Cool $x where Int | Num:D { $x };
my &b3 := -> Cool:D $x where Int:U | Num:D | Rat:D { $x };
my &b4 := -> Numeric(Cool) $x where Int:U | Num:D | Rat:D { $x };
my @table = (    # value, then: b1, b2, b3 take it; what b4 gets (or Nil)
    (4, True, True, False, Nil), (Int, True, True, False, Int), (5e0, True, True, True, 5e0), (Num, True, False, False, Nil), (5.0, False, False, True, 5.0), (Rat, False, False, False, Nil),
    ('x', False, False, False, Nil), ('4e0', False, False, False, 4e0), ('4.0', False, False, False, 4.0), ('4', False, False, False, Nil), (Any, False, False, False, Nil), (i, False, False, False, Nil), ($*VM, False, False, False, Nil), (True, True, True, False, Nil),
    (42, True, True, False, Nil), (2.2, False, False, True, 2.2));
law 'a junction of types with :D and :U in the where of a parameter', @table, -> $t { my $v = $t[0]; my &case = -> &b, $takes, $gets, $refusal = X::TypeCheck::Binding::Parameter { my $got; my $e = exception-of({ $got = b($v) }); $takes ?? !$e.defined && $got eqv $gets !! $e ~~ $refusal };
    ('no type' => case(&b1, $t[1], $v), 'Cool' => case(&b2, $t[2], $v), 'Cool:D' => case(&b3, $t[3], $v, $v.defined ?? X::TypeCheck::Binding::Parameter !! $v ~~ Cool ?? X::Parameter::InvalidConcreteness !! X::TypeCheck::Binding::Parameter | X::Parameter::InvalidConcreteness), 'coercion, then where' => case(&b4, $t[4] !=== Nil, $t[4])) };
law 'the same on variables and in subsets', @table, -> $t { my $v = $t[0]; my $x1 where Int | Num; my Cool $x2 where Int | Num:D; my Cool:D $x3 where Int:U | Num:D | Rat:D = 1e0; my subset S1 where Int | Num; my subset S2 of Cool where Int | Num:D; my subset S3 of Cool:D where Int:U | Num:D | Rat:D;
    my &case = -> &assign, $takes { my $got; my $e = exception-of({ $got = assign() }); $takes ?? !$e.defined && $got eqv $v !! $e ~~ X::TypeCheck::Assignment };
    ('no type' => case({ $x1 = $v; my $c = $x1; $c }, $t[1]), 'Cool' => case({ $x2 = $v; my $c = $x2; $c }, $t[2]), 'Cool:D' => case({ $x3 = $v; my $c = $x3; $c }, $t[3]), 'subsets' => ($v ~~ S1) === $t[1] && ($v ~~ S2) === $t[2] && ($v ~~ S3) === $t[3]) };

# Declaration lists.
my subset Prime where { $_ ~~ Int && .is-prime };
law 'wheres, types, names without a sigil and literals in a declaration list', ((2, 4, 'x', 7, 'foo'), (3, 4, 'x', 7, 'foo'), (2, .1, 'x', 7, 'foo'), (2, 4, 'y', 7, 'foo'), (2, 4, 'x', 8, 'foo'), (2, 4, 'x', 7, 'bar'), (2, -9, 'x', 2, 'foo')), -> $l { my $ok = $l[0] == 2 && $l[1] ~~ Int && $l[2] eq 'x' && $l[3].is-prime && $l[4] eq 'foo'; my $got;
    my $e = exception-of({ my ($a where 2, $b where Int, \c where 'x', Prime $d, 'foo') = $l.list; $got = ($a + 0, $b + 0, c ~ '', $d + 0) }); $ok ?? !$e.defined && alike($got, $l.head(4).List) !! $e ~~ X::TypeCheck::Assignment };
my @refused = '($ where 2) = 3', '($a where 2) = 3', '($b where Int) = .1', '(\b where "x") = "y"', '("foo") = "bar"', '($ where 2, $b where Int) = 3, 4', '($a where 2, $b where Int) = 2, .1', '(\b where "x", "foo") = "y", "foo"', '(\b where "x", "foo") = "x", "bar"';
my @taken   = '($ where 2) = 2', '($a where 2) = 2', '($b where Int) = 1', '(\b where "x") = "x"', '("foo") = "foo"', '($ where 2, $b where Int) = 2, 4', '(\b where "x", "foo") = "x", "foo"';
law 'a declaration list of one or two: the wrong value is X::TypeCheck::Assignment', (|(@refused X False), |(@taken X True)), -> ($p, $ok) { my $e = exception-of({ EVAL "my $p; 1" }); $ok ?? !$e.defined !! $e ~~ X::TypeCheck::Assignment };

# Subsets as types.
subset Int::Odd of Int where { $^num % 2 == 1 };
subset Int::Positive of Int where { $_ > 0 };
law 'a subset with a name of two parts types variables and parameters', @ints, -> $x { my Int::Odd $v = 3; my $e = exception-of({ $v = $x }); my sub f(Int::Odd $o) { $o ~~ Int::Odd && $o + 1 == $x + 1 }; my sub g(Int::Positive $a) { $a * $a }; my $odd = $x % 2 == 1;
    ('variable' => $odd ?? $v == $x !! $v == 3 && $e ~~ X::TypeCheck::Assignment, 'parameter' => $odd ?? f($x) === True !! throws-a({ f($x) }, X::TypeCheck::Binding), 'another' => $x > 0 ?? equal(g($x), $x * $x) !! throws-a({ g($x) }), 'in an EVAL' => lives({ EVAL "g($x)" }) === ($x > 0)) };
law 'a subset without a where takes what its type takes', (flat @values, Int, Str, Mu, Any), -> Mu $x { my subset OfInt of Int; my subset OfStr of Str; my subset OfThat of OfInt; ('Int' => ($x ~~ OfInt) === ($x ~~ Int), 'Str' => ($x ~~ OfStr) === ($x ~~ Str), 'twice' => ($x ~~ OfThat) === ($x ~~ Int), 'the type' => OfInt ~~ Int && OfInt !~~ Str) };
law 'fail inside a where: its message is the error',  @ints, -> $x { my subset Even of Int where { $^num %% 2 or fail "$num is not even" }; my $e = exception-of({ my Even $v = $x; $v }); $x %% 2 ?? !$e.defined !! $e.defined && same-str($e.message, "$x is not even") };
law 'a multi with a :D subset is tried before one with its type', int-lists(:n(40)), -> $l { my subset One of List where { .elems && .[0] eqv 1 }; my @got; my class D { multi method f(One:D $xs) { @got.push('One'); self.f(42) }; multi method f(Any:D $xs) { @got.push($xs) } }; D.f([|$l]); D.f([1, |$l]); my $first = $l.elems && $l[0] == 1;
    alike(@got.List, (|($first ?? ('One', 42) !! ([|$l],)), 'One', 42)) };
law 'UInt:D and UInt in multi candidates',       (flat @ints, UInt, Int), -> $x { my multi f(UInt:D $) { 'D' }; my multi f(Int:D $) { 'Int' }; my multi f(Int:U $) { 'U' }; my multi g(UInt:D $) { 'ok' }; ('chosen' => same-str(f($x), !$x.defined ?? 'U' !! $x >= 0 ?? 'D' !! 'Int'), 'alone' => $x.defined && $x >= 0 ?? g($x) eq 'ok' !! throws-a({ g($x) })) };
law 'an array of a subset is taken by a parameter of that subset', int-lists(:n(40)), -> $l { my subset Any-Int of Int where { $_ > -1000 }; my Any-Int @a = $l.list; my sub f(Any-Int @v) { @v.elems }; equal(f(@a), $l.elems) && throws-a({ f([1, 'x']) }) };
law 'a hash of a subset with :D is taken by a parameter of that type', (0 .. 6).list, -> $n { my subset Simple of Int; my Simple:D %h = (^$n).map({ "k$_" => $_ }); my sub f(Simple:D %v) { %v.elems }; equal(f(%h), $n) };

law 'a type object of another type is refused by Cool:D for its type, not for being undefined', (Any, Mu, Date, Pair), -> \t { throws-a({ b3(t) }, X::TypeCheck::Binding::Parameter) };

done-laws;
