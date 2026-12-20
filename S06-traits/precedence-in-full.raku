# Laws behind roast/S06-traits/precedence.t, is-assoc.t and as.t: their operators and coercions, with the values they give
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub got($program) { my Mu $r; my $e = exception-of({ $r = EVAL $program }); $e.defined ?? "died: $e.^name()" !! $r }
sub by-example($name, @programs) { law $name, @programs, -> $program, $want { alike(got($program), $want) } }

by-example 'tighter, looser and equiv, named by the sub or by the symbol', (
    ('my sub prefix:<!>(Int $x) is tighter(&infix:<**>) { return 3 * $x }; !1**2', 9), ('my sub prefix:<foo>(Int $x) is looser(&infix:<+>) { return 2 * $x }; foo 2 + 3', 10),
    ('my sub infix:<mul>($a, $b) is looser(&infix:<+>) { return $a * $b }; (2 mul 3 + 4, 4 + 3 mul 2).List', (14, 14)), ('my sub infix:<mul>($a, $b) is looser<+> { return $a * $b }; (2 mul 3 + 4, 4 + 3 mul 2).List', (14, 14)), ('my sub infix:<add>($a, $b) is tighter<*> { return $a + $b }; (2 * 3 add 4, 4 add 3 * 2).List', (14, 14)),
    ('my sub infix:<div>($a, $b) is equiv(&infix:<*>) { return $a / $b }; (4 div 2 * 3) == 6', True), ('my sub infix:<div>($a, $b) is equiv<*> { return $a / $b }; (4 div 2 * 3) == 6', True));
by-example 'the grouping by assoc, and coercions as traits of a parameter', (
    ('my sub infix:<lea>($a, $b) is assoc<left> { "($a|$b)" }; 1 lea 2 lea 3', '((1|2)|3)'), ('my sub infix:<ra>($a, $b) is assoc<right> { "($a|$b)" }; 1 ra 2 ra 3', '(1|(2|3))'), ('my sub infix:<lia>(*@a) is assoc<list> { "(" ~ join("|", @a) ~ ")" }; 1 lia 2 lia 3', '(1|2|3)'),
    ('my sub infix:<eog>($a, $b) is assoc<chain> is pure { so $a == $b+1 }; (5 eog 4 eog 3 eog 2 eog 1, 5 eog 4 eog 3 eog 1).List', (True, False)), ('my sub t1(Int() $x) { $x }; my sub t2(Int(Rat) $x) { $x }; (t1(4/3), t2(7/3)).List', (1, 2)));

done-laws;
