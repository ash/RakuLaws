# Laws behind roast/S02-names/symbolic-deref.t, indirect.t, pseudo-6d.t, our.t and strict.t
# (SETTING-6e.t and pseudo-6e.t are about language version 6.e; dynamic-scope.t is about a pragma.)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

my @ints  = ints(:n(60));
my @two   = pairs-of(@ints, @ints, :n(60));
my @names = words-domain(:n(40)).grep({ .chars > 2 }).map({ 'v' ~ $_ }).unique.list;
my @nv    = pairs-of(@names, @ints, :n(60));
my @lists = int-lists(:n(60));

# ---- a name held in a string ----
our $package-var = 0;
my $serial = 0;      # packages made by EVAL are global: each needs a name of its own
law '$::($name) is the variable of that name',          @two, -> $x, $y { my $target = $x; my $name = 'target';
    ('read' => $::($name) === $x, '::()' => ::('$target') === $x, 'write' => do { $::($name) = $y; $target === $y }, 'lvalue' => do { ::('$target') = $x; $target === $x }) };
law 'the sigil chooses the kind of variable',           @lists, -> $l { my @target = $l.list; my %target = a => 1; my $target = 'scalar'; my $name = 'target';
    alike(@::($name), @target) && alike(%::($name), %target) && $::($name) eq 'scalar' && @::($name).elems == $l.elems };
law 'assigning through @::() is list assignment, through $::() item assignment', @lists, -> $l { my @arr; my $item; my ($a, $i) = 'arr', 'item';
    @::($a) = $l.list; $::($i) = $l.list; alike(@arr, [|$l]) && $item.elems == $l.elems && $item ~~ List | Array };
law 'a name made at run time finds the variable',       @nv, -> $n, $v { EVAL("my \$$n = $v; my \$part = '{$n.substr(1)}'; \$::('v' ~ \$part)") === $v };
law '::("Type") is the type, also for nested names',    <Int Str Rat Num Array Hash List Pair Bool Any Mu IO::Path X::AdHoc Order CompUnit::Repository>, -> $t { ::($t) === EVAL($t) && ::($t).^name eq $t };
law '&::("name") is the routine of that name',          pairs-of(<abs sqrt floor ceiling round sign chr so not>, (1 .. 50).list, :n(100)), -> $f, $x {
    &::($f)($x) eqv EVAL("{$f}($x)") && ::("\&$f") === EVAL("\&$f") };
law 'an operator can be looked up by name',             @two, -> $x, $y { &::('infix:<+>')($x, $y) === $x + $y && ::('&infix:<*>')($x, $y) === $x * $y && &::('prefix:<->')($x) === -$x };
law 'constants and terms are found by name',            [1], -> $ { ::('e') === e && ::('pi') === pi && ::('True') === True && ::('Inf') === Inf };
law 'a package variable by a name in parts',            @ints, -> $v { $package-var = $v; my $p = 'package-var';
    $::($p) === $v && $::("package-var") === $v && ::('$package-var') === $v && $OUR::package-var === $v && OUR::<$package-var> === $v };
law 'a dynamic variable by name',                       @ints, -> $v { my $*dyn = $v; sub get() { ::('$*dyn') }; get() === $v && $::('*dyn') === $v };
law 'a name that does not exist is a Failure',          @names, -> $n { my $r = ::("\$no-such-$n"); my $f = $r ~~ Failure; $r.so; $f };
law 'the white space inside ::( ) does not matter',     [1], -> $ { ::('&say') =:= &say && ::( '&say') =:= &say && ::( '&say' ) =:= &say && ::(  # a comment
        '&say' ) =:= &say };

# ---- names declared from a string ----
law 'a class, a sub and a method can be declared under a computed name', @names, -> $n {
    ('class' => str-is(EVAL("my constant name = 'C$n'; my class ::(name) \{ method f \{ 42 \} \}; ::(name).^name ~ ::(name).f"), "C{$n}42"),
     'sub' => EVAL("my constant name = '$n'; sub ::(name) (\$x) \{ \$x + 38 \}; {$n}(4)") == 42, 'sub name' => str-is(EVAL("my constant name = '$n'; sub ::(name) \{ \}; \&{$n}.name"), $n),
     'method' => EVAL("my class K \{ method ::('$n') \{ 42 \} \}; K.$n") == 42, 'with space' => EVAL("my class K \{ method ::('with $n') \{ 23 \} \}; K.\"with $n\"()") == 23) };
law 'a method is called by a name in a string',         pairs-of(<uc lc tc flip chars trim>, strings(:n(40)), :n(100)), -> $m, $s { $s."$m"() eqv EVAL("\$s.$m") };

# ---- the pseudo-packages ----
law 'MY:: is the current scope and OUTER:: the one around it', @two, -> $x, $y { my $v = $x;
    my @r = do { my $v = $y; (MY::<$v>, $MY::v, OUTER::<$v>, $OUTER::v, MY::.{'$v'}, ::<$v>) }; @r eqv [$y, $y, $x, $x, $y, $y] };
law 'a lookup through MY:: is the variable itself, and can be bound', @two, -> $x, $y { my $v = $x; my $other = $y;
    my $same = MY::<$v> =:= $v; MY::<$v> = $y; my $assigned = $v === $y; MY::<$v> := $other; $same && $assigned && $v =:= $other };
law 'MY:: lists what the scope declares',                @ints, -> $x { my $only-here = $x; my @arr; my %hash; sub local() { }
    so MY::.keys.any eq '$only-here' && so MY::.keys.any eq '@arr' && so MY::.keys.any eq '%hash' && so MY::.keys.any eq '&local' && (MY::<$only-here>:exists) && !(MY::<$nowhere>:exists) };
law 'OUTERS:: and LEXICAL:: search outwards; OUTER:: looks one scope up only', @ints, -> $x { my $far = $x;
    { { ($OUTERS::far === $x) && ($LEXICAL::far === $x) && (OUTER::OUTER::<$far> === $x) && !(OUTER::<$far>:exists) } } };
law 'CORE:: and SETTING:: hold the built-ins',          <&say &abs &infix:<+> Int Str &print &sort>, -> $n { CORE::{$n} === ::($n) && (CORE::{$n}:exists) && SETTING::{$n} === CORE::{$n} };
law 'a lexical sub hides the built-in, which CORE:: still reaches', @ints, -> $x { sub abs($v) { 'mine' }; abs($x) eq 'mine' && CORE::<&abs>($x) == $x.abs && &CORE::abs($x) == $x.abs };
law 'CALLER:: and DYNAMIC:: see the dynamic variables of the callers', @two, -> $x, $y {
    my $*d = $x; my $ld is dynamic = $y; sub c() { (CALLER::<$*d>, DYNAMIC::<$*d>, $CALLER::ld, $DYNAMIC::ld, CALLER::<$ld>) }; c() eqv ($x, $x, $y, $y, $y) };
law 'OUR:: is the current package; our makes a lexical name for a package variable', @two, -> $x, $y {
    my $P = 'LawsP' ~ ++$serial;
    EVAL("my \@r; package $P \{ our \$v = $x; our sub f \{ \$v \}; \@r = \$OUR::v, OUR::<\$v>, \&OUR::f(), \${$P}::v; \$OUR::v = $y; \@r.push(\$v, f()) \}; \@r") eqv [$x, $x, $x, $x, $y, $y] };
law 'an our variable outlives its block and is shared by every our of that name', @two, -> $x, $y {
    my $Q = 'LawsQ' ~ ++$serial;
    EVAL("my \@r; package $Q \{ \{ our \$shared = $x \}; \{ our \$shared; my \$seen = \$shared; \$shared = $y; \@r = \$seen, \${$Q}::shared \} \}; \@r") eqv [$x, $y] };
law 'an our sub is called through its package from anywhere', @ints, -> $x { my $M = 'LawsM' ~ ++$serial;
    EVAL("module $M \{ our sub get \{ $x \}; sub private \{ 1 \} \}; ({$M}::get(), \&{$M}::get.name)") eqv ($x, 'get') && !(try EVAL("{$M}::private()")).defined };
law 'GLOBAL:: holds the packages declared at the top', [1], -> $ { EVAL('class TopLevelThing { }; GLOBAL::<TopLevelThing> === TopLevelThing && (GLOBAL::<TopLevelThing>:exists) && GLOBAL::.WHAT === Stash') };

# ---- strict ----
law 'an undeclared variable is a compile-time error',   @nv, -> $n, $v { my $ran = False; my $r = try EVAL("\$ran = True; \$undeclared-$n = $v"); !$r.defined && !$ran && $! ~~ X::Undeclared };
law 'no strict declares variables at first use',        @nv, -> $n, $v { EVAL("no strict; \$$n = $v; \$$n") === $v && !(try EVAL("\{ no strict; \${$n}-inner = 1 \}; \${$n}-inner")).defined };

# The built-ins through MY::, and a dynamic variable bound through LEXICAL:: in a sub that does not have it.
law 'MY:: finds the built-ins too: the same routine', <&say &uc &infix:<+> &sort &push>, -> $n { MY::{$n} === EVAL($n) };
law 'LEXICAL::.{...} of a dynamic variable binds the one of the caller', @two.head(15).List, -> $x, $y { my sub bound($f is rw) { LEXICAL::.{'$*laws-k'} := $f }; my $*laws-k = $x; my $z = $y; bound($z); my $same = $*laws-k =:= $z; $z = $x + 1; $same && $*laws-k === $x + 1 };

done-laws;
