# Laws behind roast/S32-num/narrow.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = flat ints, rats, finite-nums.grep(*.abs < 1e9), 2.2e0, 2e0, 2.0, 1.5;
sub whole($x) { $x == $x.floor }

law 'narrow does not change the value',               @x, -> $x { near $x.narrow, $x, :tol(1e-12) };
law 'a whole number narrows to an Int',               @x.grep(&whole).list, -> $x { $x.narrow ~~ Int };
law 'a number well away from whole keeps its type',   @x.grep({ ($_ - .round).abs > 1e-6 }).list, -> $x { $x.narrow.WHAT === $x.WHAT && $x.narrow === $x };
law 'narrowing twice changes nothing',                @x, -> $x { same $x.narrow.narrow, $x.narrow };
law 'an Int narrows to itself',                       ints, -> $n { $n.narrow === $n };
law 'a complex with no imaginary part narrows to a real', @x, -> $x { Complex.new($x.Num, 0e0).narrow !~~ Complex };
law 'a complex with an imaginary part stays complex', (|complexes.grep(*.im.abs > 1e-6), 1+2i, 0+1.5e0i, 0+2i).List, -> $z { $z.narrow ~~ Complex && equal($z.narrow, $z) };

table 'narrow', (flat @x, complexes, Inf, -Inf, NaN, 3.0000000000000004e0, 2.9999999999999996e0, 1e15, 1e16, 1e300),
    -> $x { $x.narrow };

done-laws;
