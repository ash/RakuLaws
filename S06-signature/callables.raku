# Laws behind roast/S06-signature/closure-parameters.t, code.t, sub-ref.t, closure-over-parameters.t and sigilless.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = flat small-ints(:max(9)), ints(:n(40));
my @two   = pairs-of(@ints, @ints, :n(120));
my @lists = int-lists;

my @codes = (sub ($v) { $v + 1 }), (-> $v { $v + 1 }), { $^v + 1 }, { $_ + 1 }, (* + 1), (my sub named($v) { $v + 1 }), (my method ($v:) { $v + 1 });
law 'every kind of code is called in every way, and fits a & parameter', pairs-of(@codes, @ints, :n(100)), -> $code, $x {
    my sub call(&f) { f($x) }
    my &g = $code;
    [==] $code($x), $code.($x), g($x), &g($x), call($code), $x.$code, ($x,).map($code)[0], $x + 1 };
law 'what is not code is refused by a & parameter', (1, 'a', 2.5, (1, 2), Int).map(*.item).eager.List, -> $v {
    my sub f(&c) { 1 }
    throws-a({ f($v) }) };
law 'the classes of code', [1], -> $ {
    my sub s { }
    my method m { }
    my $w = * + 1;
    ('sub' => &s ~~ Sub && &s ~~ Routine && &s ~~ Block && &s ~~ Code && &s ~~ Callable, 'method' => &m ~~ Method && &m ~~ Routine, 'block' => { 1 } ~~ Block && { 1 } !~~ Routine,
     'pointy' => (-> { 1 }) ~~ Block && (-> { 1 }) !~~ Routine, 'WhateverCode' => $w ~~ WhateverCode && $w ~~ Code && $w !~~ Block) };

# A & parameter with a signature of its own.
my %subs = Int => sub (Int $v) { $v }, Str => sub (Str $v) { $v }, two => sub (Int $a, Int $b) { $a }, none => sub () { 1 };
law 'a & parameter with a signature takes code with that signature', %subs.keys.sort.List, -> $k {
    my sub i(&f:(Int))          { 1 }
    my sub s(&f:(Str))          { 1 }
    my sub t(&f:(Int, Int))     { 1 }
    my sub n(&f:())             { 1 }
    my sub lives(&f) { !exception-of({ f(%subs{$k}) }).defined }
    (Int => lives(&i) === ($k eq 'Int'), Str => lives(&s) === ($k eq 'Str'), two => lives(&t) === ($k eq 'two'), none => lives(&n) === ($k eq 'none')) };
law 'a & parameter with a return type takes code that promises it', [1], -> $ {
    my sub wants(&f:(Int --> Bool)) { f(3) }
    my sub good(Int $ --> Bool) { True }
    my sub other-type(Int $ --> Int) { 1 }
    my sub other-arg(Str $ --> Bool) { True }
    my class Dog { }
    my sub takes(&block:(Dog --> Bool)) { 'called' }
    same-str(takes(sub (Dog $x --> Bool) { $x }), 'called') && throws-a({ takes(sub (Int $x --> Bool) { $x }) }) && wants(&good) === True && throws-a({ wants(&other-type) }) && throws-a({ wants(&other-arg) }) };
law 'multi dispatch on the signature of the code', %subs.keys.sort.List, -> $k {
    my multi f(&c:(Int))      { 'Int' }
    my multi f(&c:(Str))      { 'Str' }
    my multi f(&c:(Int, Int)) { 'two' }
    my multi f(&c:())         { 'none' }
    same-str(f(%subs{$k}), $k) };
law 'a captured type in the signature of a & parameter', @ints, -> $x {
    my sub apply(::T $v, &f:(T)) { f($v) }
    my sub i(Int $v) { $v + 1 }
    my sub s(Str $v) { "<$v>" }
    ('Int' => equal(apply($x, &i), $x + 1), 'Str' => same-str(apply(~$x, &s), "<$x>"), 'mismatch' => throws-a({ apply($x, &s) })) };

# Closures over parameters.
law 'an inner sub sees the parameters of the outer one', (0 .. 25).list, -> $n {
    my sub factorial(Int $n) { my sub go(Int $acc, Int $i) { $i > $n ?? $acc !! go($acc * $i, $i + 1) }; go(1, 1) }
    equal(factorial($n), [*] 1 .. $n) };
law 'closures made by two calls do not share their variables', pairs-of((0 .. 6).list, (0 .. 6).list, :n(40)), -> $a, $b {
    my sub counter($from) { my $c = $from; -> { $c++ } }
    my (&p, &q) = counter(0), counter(100);
    p() for ^$a;
    q() for ^$b;
    equal(p(), $a) && equal(q(), 100 + $b) };
law 'composition by closures is composition', @two, -> $a, $b {
    my sub compose(&f, &g) { -> $v { f(g($v)) } }
    my sub add($k) { * + $k }
    equal(compose(add($a), add($b))(1), 1 + $a + $b) && equal((add($a) o add($b))(1), 1 + $a + $b) };

# Parameters without a sigil.
law 'a sigilless parameter is the argument itself: assigning through it changes the caller', @two, -> $a, $b {
    my sub swap(\x, \y) { my $z = y; y = x; x = $z }
    my ($p, $q) = $a, $b;
    swap($p, $q);
    my @l = $a, $b;
    swap(@l[0], @l[1]);
    ('variables' => $p === $b && $q === $a, 'elements' => alike(@l, [$b, $a]), 'a value' => throws-a({ swap(42, $p) })) };
law 'a sigilless parameter keeps lists and items apart', @lists, -> @l {
    my sub elems(\x) { my $n = 0; $n++ for x; $n }
    my sub dollar($x) { my $n = 0; $n++ for $x; $n }
    ('list' => equal(elems(@l.List), +@l), 'item' => equal(elems($(@l)), 1), '$ itemizes' => equal(dollar(@l), 1)) };
law 'a capture parameter passes positionals and names through', pairs-of(@lists, (0 .. 3).list, :n(80)), -> @l, $n {
    my sub target(*@p, *%n) { "@p.join(',') %n.keys.sort.join(',')" }
    my sub pass(&c, |args) { c(|args) }
    my %named = (^$n).map({ "k$_" => 1 });
    same-str(pass(&target, |@l, |%named), target(|@l, |%named)) };

done-laws;
