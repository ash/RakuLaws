# Laws behind roast/S32-num/cool-num.t: to-radians and from-radians, with the units that S32 names.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my %full = Radians => 2 * pi, Degrees => 360, Gradians => 400, Circles => 1;
my class NotComplex is Cool { method Numeric { Complex.new(1.1, 2.1) } }
law 'to-radians(UNIT) turns an angle into radians', (%full.keys.sort X (17, 0, -90, 2.5, '17')).map(*.List).List, -> $u, $x { near(EVAL("\$x.to-radians($u)"), +$x * 2 * pi / %full{$u}) };
law 'from-radians(UNIT) turns it back', (%full.keys.sort X (17, 0, -90, 2.5, '17')).map(*.List).List, -> $u, $x { near(EVAL("\$x.from-radians($u)"), +$x * %full{$u} / (2 * pi)) };
law 'both take whatever is Cool by its number, also a Complex one', %full.keys.sort, -> $u { my $o = NotComplex.new; my $z = Complex.new(1.1, 2.1); EVAL("\$o.to-radians($u)") =~= EVAL("\$z.to-radians($u)") && EVAL("\$o.from-radians($u)") =~= EVAL("\$z.from-radians($u)") };

done-laws;
