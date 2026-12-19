# Laws behind roast/S06-multi/proto.t
# Not covered: compile-time.t (the file tests nothing: its tests are commented out)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = flat small-ints(:max(9)), ints(:n(30));
my @lists = int-lists;

law '{*} in a proto is the value of the chosen candidate', @ints, -> $x {
    my proto f($) { 2 * {*} + 5 }
    my multi f(Int $v) { $v }
    my multi f(Str $v) { $v.chars }
    ('Int' => equal(f($x), 2 * $x + 5), 'Str' => equal(f(~$x), 2 * (~$x).chars + 5)) };
law 'code before and after {*} runs around the candidate', @ints.head(25), -> $x {
    my @log;
    my proto f($) { @log.push('before'); my $r = {*}; @log.push('after'); $r }
    my multi f($v) { @log.push('in'); $v }
    f($x) === $x && same-str(@log.join(' '), 'before in after') };
law 'a proto may decide not to dispatch', @ints, -> $x {
    my $calls = 0;
    my proto f($a) { $a > 0 ?? {*} !! 0 }
    my multi f($a) { $calls++; $a }
    ('value' => equal(f($x), max($x, 0)), 'calls' => equal($calls, $x > 0 ?? 1 !! 0)) };
law 'a proto that remembers calls each value once', @lists, -> @l {
    my %cache;
    my @seen;
    my proto f($a) { %cache{$a} //= {*} }
    my multi f($a) { @seen.push($a); $a * $a }
    ('values' => alike(@l.map({ f($_) }).List, @l.map(* ** 2).List), 'calls' => alike(@seen.List, @l.unique.List)) };
law 'recursion through a remembering proto: Fibonacci in n + 1 calls', (2 .. 60).list, -> $n {
    my %cache;
    my $calls = 0;
    my proto fib(Int $k) { %cache{$k} //= {*} }
    my multi fib(0)      { $calls++; 0 }
    my multi fib(1)      { $calls++; 1 }
    my multi fib(Int $k) { $calls++; fib($k - 1) + fib($k - 2) }
    ('value' => equal(fib($n), (0, 1, * + * ... *)[$n]), 'calls' => equal($calls, $n + 1)) };
law 'the signature of the proto is checked too', @ints, -> $x {
    my proto f(Int $) {*}
    my multi f($)     { 'any' }
    ('accepted' => same-str(f($x), 'any'), 'refused' => throws-a({ f(~$x) })) };
law 'a proto without candidates is a sub', @ints, -> $x {
    my proto f($a) { $a + 1 }
    my proto prefix:<moose>($a) { $a + 1 }
    equal(f($x), $x + 1) && equal((moose $x), $x + 1) };
law 'a proto with a capture signature dispatches on what is inside', @ints, -> $x {
    my proto f(|) {*}
    my multi f(Int $a)         { "i$a" }
    my multi f(Int $a, Int $b) { "ii$a$b" }
    my multi f(:$n!)           { "n$n" }
    ('one' => same-str(f($x), "i$x"), 'two' => same-str(f($x, 1), "ii{$x}1"), 'named' => same-str(f(n => $x), "n$x"), 'none' => throws-a({ f() }, X::Multi::NoMatch)) };
law 'a proto method works as a proto sub', @ints, -> $x {
    my class C {
        proto method m($) { '<' ~ {*} ~ '>' }
        multi method m(Int $v) { "i$v" }
        multi method m(Str $v) { "s$v" }
    }
    ('Int' => same-str(C.m($x), "<i$x>"), 'Str' => same-str(C.m(~$x), "<s$x>")) };
my package Cont { our proto sub twice($) {*}; multi sub twice(Int $a) { 2 * $a }; multi sub twice(Str $a) { $a x 2 } }
law 'our proto brings its candidates to the outside', @ints, -> $x { equal(Cont::twice($x), 2 * $x) && same-str(Cont::twice(~$x), ~$x x 2) };
law 'an operator with a proto of its own hides the builtin one', @lists, -> @l {
    my proto prefix:<[+]>(*@args) { my $sum = 0; $sum += $_ for @args; $sum * 2 }
    equal(([+] @l), @l.sum * 2) };

# What cannot stand next to what, under one name in one scope.
my @decls = 'multi sub f(Int $x) { }', 'sub f(Str $y) { }', 'proto f(|) {*}';
# A compile-time error of a class, alone or among those reported together.
sub is-error($e, $type) { $e ~~ $type || ($e.^name eq 'X::Comp::Group' && ?($e.panic ~~ $type || $e.sorrows.first($type).defined)) }
law 'two declarations of one name are allowed only if a multi joins a multi or a proto', (@decls X @decls).map(*.List).eager.List, -> $a, $b {
    my $e = exception-of({ EVAL "$a; $b; 1" });
    my $fits = $a eq $b eq @decls[0] || ($a, $b).sort.List eqv (@decls[0], @decls[2]).sort.List;
    ($a eq @decls[0] && $b eq @decls[2])        # a proto after its multi is left open here
        || ($fits ?? !$e.defined !! $e.defined && is-error($e, X::Redeclaration)) || Mismatch.new(got => ($e.defined ?? $e.^name !! 'lives'), want => ($fits ?? 'lives' !! 'X::Redeclaration')) };
law 'a sub cannot take the name of a &variable of the same scope', ('sub', 'multi sub', 'proto sub'), -> $how {
    is-error(exception-of({ EVAL "my &x; $how x(|) \{ \}; 1" }), X::Redeclaration) };

done-laws;
