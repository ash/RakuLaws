# Laws behind roast/S12-traits/basic.t, parameterized.t and precomp.t: a trait on a scalar that holds a value, traits by the name of a role,
# and a trait that comes from a module on disk.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @values = flat 42, 23, 'hi', ints(:n(30)), strings(:n(30)), small-rats(:n(15)), True, 2.5e0;

role cool { has $.cool }
law 'does R(value) on a variable: the value stays what it was and gets the attribute', ((42, 23), (23, 'hi'), |pairs-of(@values, @values)).List, -> $v, $x { my $a = $v; my $before = same($a, $v); my $e = exception-of({ $a does cool($x) }); my $b = $v; my $r = ($b does cool($x));
    ('holds the value' => $before, 'lives' => !$e.defined, 'attribute' => same($a.cool, $x), 'still the value' => $a ~~ $v.WHAT && $a.Str eq $v.Str, 'does the role' => $a ~~ cool, 'what does gives' => $r ~~ cool && same($r.cool, $x) && same($b.cool, $x)) };
role Is-Cool { has $.is_cool = 42 }
class ByTrait is Is-Cool { }
law 'a role and a class that is it', (1,), -> $ { my $b = ByTrait.new; !Is-Cool.defined && Is-Cool.HOW.defined && ::Is-Cool.HOW === Is-Cool.HOW && ByTrait.HOW.defined && ?$b && $b.defined && $b.WHAT === ByTrait && $b.is_cool == 42 && $b ~~ Is-Cool };
law 'an attribute with ! outside a class is refused', ('%!P = 1; 1', '$!p = 1; 1', '@!p = 1; 1', 'sub f { $!p }'), -> $p { throws-a({ EVAL " $p" }, X::Syntax::NoSelf) };

# A module with a trait, and a module that uses it, both loaded (and compiled ahead) from files.
my $dir = $*TMPDIR.add("laws-traits-$*PID"); mkdir $dir; my $id = $*PID;
$dir.add("LawsTrait$id.rakumod").spurt("unit module LawsTrait$id; our \@seen; multi sub trait_mod:<is>(Routine \$r, :\$customtrait!) is export \{ \$r does role \{ has \$.mark is rw \}; \$r.mark = \$customtrait \}");
$dir.add("LawsClient$id.rakumod").spurt("unit module LawsClient$id; use LawsTrait$id; sub bar() is export is customtrait \{ 'Success' \}; sub baz(\$x) is export is customtrait('own') \{ \$x \}");
law 'a sub with a trait from another module, exported by a module', (1, 'two', 3.5), -> $x { alike(EVAL("use lib '$dir'; use LawsClient$id; (bar(), baz(\$x), &bar.mark, &baz.mark)"), ('Success', $x, True, 'own')) };
sub clean($d) { for $d.dir { .d ?? clean($_) !! .unlink }; $d.rmdir }
try clean($dir);

done-laws;
