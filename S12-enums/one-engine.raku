# Laws behind roast/S12-enums/thorough.t: does with an enum on a number in a variable.
# Not covered: that the whole enum gives an attribute to assign to ($x.day = Tue), which no implementation has.
# The programs are text, as not every implementation takes every form.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

our enum LawsDay is export <Sun Mon Tue Wed Thu Fri Sat>;
my @both = ((1, 3, 4, 0, -7, 10 ** 20) X <Sun Mon Tue Sat>).map(*.List).List;
law 'does LawsDay(Tue): the number stays what it is and has the day as well', @both, -> $n, $d { my $x = $n; $x does LawsDay(LawsDay::{$d}); ('number' => $x == $n && $x ~~ Int, 'day' => $x.LawsDay === LawsDay::{$d}) };
law 'the same with the member itself, does LawsDay::Tue', @both, -> $n, $d { my $x = $n; EVAL "\$x does LawsDay::$d"; ('number' => $x == $n && $x ~~ Int, 'day' => $x.LawsDay === LawsDay::{$d}) };
law 'does LawsDay, the whole enum, is true and leaves the number what it is', (1, 3, 4, 0.5, -7, 10 ** 20), -> $n { my $x = $n; my $r = ?($x does LawsDay); ('true' => $r, 'number' => $x == $n && $x ~~ $n.WHAT) };

done-laws;
