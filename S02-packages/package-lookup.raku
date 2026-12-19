# Laws behind roast/S02-packages/package-lookup.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

class AClass   { our $v = 1; our sub foo() { 'foo of AClass' };   my $hidden = 10; method lexical() { $hidden } }
module AModule { our $v = 2; our sub foo() { 'foo of AModule' };  my $hidden = 20 }
package APack  { our $v = 3; our sub foo() { 'foo of APack' };    my $hidden = 30 }
grammar AGram  { our $v = 5; our sub foo() { 'foo of AGram' } }
my @packages = <AClass AModule APack AGram>;
my @ints = ints(:n(40));

law 'Name:: is the Stash of the package, the same as Name.WHO', @packages, -> $p { EVAL("{$p}::") ~~ Stash && EVAL("{$p}:: === {$p}.WHO") };
law 'our things are in the stash under their sigil',           @packages, -> $p {
    ('$v' => EVAL("{$p}::<\$v>:exists"), '&foo' => EVAL("{$p}::<\&foo>:exists"), 'keys' => EVAL("{$p}::.keys.sort.join(' ')") eq '$v &foo',
     'no bare name' => !EVAL("{$p}::<v>:exists"), 'no lexical' => !EVAL("{$p}::<\$hidden>:exists")) };
law 'the three ways to reach an our variable agree',           @packages, -> $p {
    my $v = EVAL("\${$p}::v"); $v ~~ Int && EVAL("{$p}::<\$v>") == $v && EVAL("{$p}.WHO<\$v>") == $v && EVAL("::('$p').WHO<\$v>") == $v && EVAL("\$::('$p')::v") == $v };
law 'the three ways to reach an our sub agree',                @packages, -> $p { my $want = "foo of $p";
    EVAL("{$p}::foo()") eq $want && EVAL("{$p}::<\&foo>()") eq $want && EVAL("\&{$p}::foo()") eq $want && EVAL("\&{$p}::foo") === EVAL("{$p}::<\&foo>") };
law 'assigning through the long name changes the package variable', pairs-of(@packages, @ints, :n(100)), -> $p, $x {
    EVAL("\${$p}::v = $x; {$p}::<\$v>") == $x && EVAL("{$p}::<\$v> = $x + 1; \${$p}::v") == $x + 1 };
law 'a new variable may be made in a package from outside',    pairs-of(@packages, @ints, :n(100)), -> $p, $x {
    EVAL("\${$p}::made = $x; \${$p}::made") == $x && EVAL("{$p}::<\$made>:exists") && EVAL("{$p}::<\$made>:delete") == $x && !EVAL("{$p}::<\$made>:exists") };
law 'a package need not be declared to hold a variable',       pairs-of(words-domain(:n(40)), @ints, :n(100)), -> $w, $x { my $p = 'Undeclared' ~ $w;
    EVAL("\${$p}::x = $x; \${$p}::x") == $x && EVAL("my \${$p}::y = $x; \${$p}::y ~~ $x") };
law 'a lexical and an our variable of one name are two variables', @ints, -> $x {
    my class L { my $x = 10; method long($n) { $L::x = $n; $L::x }; method lexical() { $x } }
    L.long($x) == $x && L.lexical == 10 };
law 'nested packages: A::B::<$x> and $A::B::x',                @ints, -> $x { my $src = "package Outer$x.abs() \{ package Inner \{ our \$x = $x \} \}";
    $x.abs > 10 ** 6 || (EVAL("$src; \$Outer{$x.abs}::Inner::x") == $x && EVAL("Outer{$x.abs}::Inner::<\$x>") == $x && EVAL("Outer{$x.abs}::<Inner>.WHO<\$x>") == $x) };

done-laws;
