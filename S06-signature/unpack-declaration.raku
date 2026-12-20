# Laws behind roast/S06-signature/tree-node-parameters.t: a declaration that takes an object apart, as a parameter does.
# The declarations are text, as an implementation without the form cannot compile the file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my class Point { has $.x; has $.y }
my class TwoPoints { has Point $.a; has Point $.b }
law 'my (TYPE $object (:$a, :$b)) := ... has the object and its attributes', (((0, 1), (4, 2)), ((4, 2), (-1, "a")), ((-1, "a"), (0, 1))), -> @p, @q { my $o = TwoPoints.new(a => Point.new(x => @p[0], y => @p[1]), b => Point.new(x => @q[0], y => @q[1]));
    ('with a name' => (EVAL 'my (TwoPoints $t (:$a, :$b)) := \($o); $t === $o && $a === $o.a && $b === $o.b'), 'without one' => (EVAL 'my (TwoPoints $ (:$a, :$b)) := \($o); $a === $o.a && $b === $o.b')) };
law 'and goes as deep as the object does', (((0, 1), (4, 2)), ((4, 2), (-1, "a")), ((-1, "a"), (0, 1))), -> @p, @q { my $o = TwoPoints.new(a => Point.new(x => @p[0], y => @p[1]), b => Point.new(x => @q[0], y => @q[1])); alike(EVAL('my (TwoPoints $ (:a($) (:$x, :$y), :$b)) := \($o); ($x, $y, $b.x, $b.y)'), (|@p, |@q)) };

done-laws;
