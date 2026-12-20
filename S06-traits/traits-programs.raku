# Laws behind roast/S06-traits/: the subs and programs of those files, with their values and their exceptions
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub got($program) { my Mu $r; my $e = exception-of({ $r = EVAL $program }); $e.defined ?? "died: $e.^name()" !! $r }
sub by-example($name, @programs) { law $name, @programs, -> $program, $want { alike(got($program), $want) } }

by-example 'is copy: what the sub makes of it and what is left outside', (
    ('my sub foo($a is copy) { $a = 42; return 19 }; my $bar = 23; (foo($bar), $bar).List', (19, 23)),
    ('my sub t($c is copy = 5, $bar is copy = 10) { $c += $bar; $c }; my ($baz, $quux) = (10, 15); (t(), t(10), t(10, 15), t($baz), $baz, t($baz, $quux), $baz).List', (15, 20, 25, 20, 10, 25, 10)),
    ('my sub t(@c is copy) { my $was = @c[0]; @c[0] = 123; ($was, @c[0]) }; my @x = (1, 2, 3); (|t(@x), @x[0]).List', (1, 123, 1)), ('my sub t(%h is copy) { my $was = %h<x>; %h<x> = 123; ($was, %h<x>) }; my %x = (x => 1); (|t(%x), %x<x>).List', (1, 123, 1)),
    ('my sub t(@a is copy) { my $x = 0; $x++ for @a; $x }; my $a = [1, 2, 3]; t($a)', 3), ('my sub f($arg is copy) { my $other; ($arg, $other) = 5, 6; $arg }; (f(0), f(1)).List', (5, 5)), ('my sub g(%hash? is copy) { %hash.elems }; g()', 0),
    ('my sub h($x is copy) { $x = "abc"; $x }; h(*)', 'abc'), ('my sub j(@a is copy) { @a ||= -1, -1, +1, +1; @a.join(",") }; j([1, 2, 3, 4])', '1,2,3,4'), ('my sub foo(@i is copy) { @i[0..^1] }; my @x = "a"..."g"; foo(@x)', ('a',)),
    ('my sub a($a is copy) { $a = 5 }; a(1)', 5), ('my sub a(@list is copy, $l = @list.elems) { @list.elems ~ "-" ~ $l }; (a(<a b c d e f g>), a(<a b c>)).List', ('7-7', '3-3')), ('my sub f($x is copy) { my $x; 5 }; f(1)', 5), ('my sub boom($arg is copy = 0) { $arg++; $arg }; (boom(42), boom()).List', (43, 1)));
by-example 'is copy of a constant: plain, native, Int, named and as the default', (<($x_is_copy) (int32_$x_is_copy) (Int_$x_is_copy) (:$x_is_copy) ($x_is_copy_=_RO)>.map(-> $sig {
    my $s = $sig.subst('_', ' ', :g);
    ('my constant RO = 5; my sub m' ~ $s ~ ' { $x = 9; $x }; (m(' ~ ($s.contains(':') ?? ':x(RO)' !! $s.contains('=') ?? '' !! 'RO') ~ '), RO).List', (9, 5)).item }).List);
by-example 'is rw and is raw change the variable that was passed', (
    ('my sub foo($a is rw) { $a = 42; return 19 }; my $bar = 23; (foo($bar), $bar).List', (19, 42)), ('my $anon = -> $a is rw { $a++ }; my $bar = 10; $anon.($bar); $bar', 11), ('my sub m($x is rw) { $x++ }; my $foo = 1; m($foo); $foo', 2), ('my sub m($x is raw) { $x++ }; my $foo = 1; m($foo); $foo', 2),
    ('my sub s(*@list is raw) { @list[0] = "hi"; @list[*-1] = "ho" }; my @test = 1..5; my $test = 42; s(@test, $test); (|@test, $test).List', ('hi', 2, 3, 4, 5, 'ho')),
    ('my multi sub p($x is rw) { "fee $x" }; my multi sub p($x) { "foo $x" }; my $foo = "fie"; (p($foo), p("fum")).List', ('fee fie', 'foo fum')),
    ('my $anon1 = <-> $a is readonly, $b { $b++ }; my $x = 1; $anon1($x, $x); $x', 2));
law 'the same variable for a readonly and for a writable parameter: the readonly one may not change it', [1], -> $ {
    my $anon = <-> $a is readonly, $b { $a++ };
    my $x = 2;
    ('refused' => throws-a({ $anon($x, $x) }), 'variable' => equal($x, 2)) };
law 'the exceptions', (
    ('my $tmp = 1; my sub m($x) { $x++; }; m($tmp)', 'X::Multi::NoMatch'), ('my $tmp = 1; my sub m($x) { $x = 1; }; m($tmp)', 'Exception'), ('my $foo = 1; my sub m($x is readonly) { $x++; }; m($foo);', 'X::Multi::NoMatch'),
    ('my sub m($x is rw) { $x++ }; m(1)', 'X::Parameter::RW'), ('my sub m($x is rw) { $x }; m(1)', 'X::Parameter::RW'), ('my sub m($x is rw) { $x }; m($[1,2])', 'X::Parameter::RW'), ('my sub m($x is raw) { $x++; }; m(1)', 'Exception'), ('my sub foo($a is rw) { $a = 42 }; foo(28)', 'X::Parameter::RW'), ('sub ($ is rw) {}(42)', 'X::Parameter::RW'),
    ('sub foo(+$x [$ is rw = False]) { $x }', 'X::Trait::Invalid'), ('my sub infix:<na>(*@a) is assoc<non> { @a.join("|") }; 1 na 2 na 3', 'X::Syntax::NonAssociative'), ('my sub t2(Int(Rat) $x) { $x }; t2("omg hedgehog!")', 'Exception')), -> $program, $type {
    my $e = exception-of({ EVAL $program });
    my @all = !$e.defined ?? () !! $e.^name eq 'X::Comp::Group' ?? (|($e.panic // Empty), |$e.sorrows) !! ($e,);
    @all.first({ $_ ~~ ::($type) }).defined || Mismatch.new(got => $e.defined ?? $e.^name !! 'lives', want => $type) };
law 'an unknown trait: the message has its name and the word trait', [1], -> $ {
    my $m = ~(exception-of({ EVAL 'my $gack; sub oh_noes( $gack is nonesuch ) { }' }) // 'lives');
    ('trait' => ?($m ~~ /trait/), 'name' => ?($m ~~ /nonesuch/)) };
law 'the same trait given twice warns, by name, and the program goes on', [1], -> $ {
    my $p = run $*EXECUTABLE, '-e', q:to/END/, :out, :err;
        sub foo1 is tighter(&[**]) is tighter(&[**]) is looser(&[**]) is looser(&[**]) is equiv(&[**]) is equiv(&[**]) {}
        sub foo2 is rw is rw {}
        sub foo3 is default is default {}
        sub foo5 is raw is raw {}
        -> $ is readonly is readonly {}
        print 'pass';
        END
    my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close).lc;
    ('STDOUT' => same-str($out, 'pass'), |<duplicate tighter looser equiv rw default readonly raw>.map({ $_ => ?$err.contains($_) })).List };

# ---- native parameters, in pointy blocks and methods ----

my %value = int => '1', num => '1e0', str => '"a"';
my %new   = int => '42', num => '4.2e0', str => '"the answer"';
my %make  = 'pointy block' => -> $t { "my \$f = -> $t \$x is rw \{ my \$was = \$x; \$x = %new{$t}; \$was }; my sub f(\$v is raw) \{ \$f(\$v) }; " }, method => -> $t { "my class C \{ method f($t \$x is rw) \{ my \$was = \$x; \$x = %new{$t}; \$was } }; " };
my %call  = 'pointy block' => '$f', method => 'C.f';
law 'a native is rw parameter of a pointy block or a method: its variable is changed', (%make.keys.sort X %value.keys.sort).map(*.List.item).List, -> $t {
    my ($kind, $type) = $t.list;
    alike(got(%make{$kind}($type) ~ "my $type \$v = %value{$type}; my \$was = %call{$kind}\(\$v); (\$was, \$v).List"), (EVAL(%value{$type}), EVAL(%new{$type}))) };
law 'and neither a value nor a variable of another native type is taken', (%make.keys.sort X %value.keys.sort X %value.keys.sort).map(*.List.item).List, -> $t {
    my ($kind, $type, $other) = $t.list;
    my sub dies($argument) { got(%make{$kind}($type) ~ %call{$kind} ~ "($argument); 1") ~~ Str }
    $type eq $other ?? dies(%value{$type}) !! dies("my $other \$x") };
law 'assigning to a native readonly parameter: the exception names the variable', ('sub foo(int $x) { $x = 42 }', 'class C { method foo(int $x) { $x = 42 } }', '-> int $x { $x = 42 }'), -> $program {
    my $e = exception-of({ EVAL $program });
    ('type' => $e ~~ X::Assignment::RO::Comp, 'variable' => same-str(~($e.?variable // ''), '$x')) };

done-laws;
