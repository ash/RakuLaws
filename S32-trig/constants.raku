# Laws behind roast/S32-trig/pi.t and e.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

use MONKEY-SEE-NO-EVAL;

my @r = flat small-rats(:n(60)), (-20 .. 20), tame-nums(:n(60));

law 'pi is 4 atan(1), 2 asin(1) and acos(-1)', [1], -> $ {
    ('atan' => near(pi, atan(1) * 4), 'asin' => near(pi, 2 * asin(1)), 'acos' => near(pi, acos(-1)), 'atan2' => near(pi, atan2(0, -1))) };
law 'e is exp(1), and log(e) is 1',        [1], -> $ { near(e, exp(1)) && near(log(e), 1) };
law 'pi and e are Nums',                   [1], -> $ { pi ~~ Num && e ~~ Num && tau ~~ Num };
law 'exp(i pi) == -1',                     [1], -> $ { near(exp(i * pi), -1+0i, :tol(1e-12)) };
law 'e ** x == exp(x)',                    @r.grep({ .abs < 100 }).list, -> $x { near(e ** $x, exp($x)) };
law 'e ** (i x) == cos(x) + i sin(x)',     @r.grep({ .abs < 100 }).list, -> $x { near(e ** (i * $x), cos($x) + i * sin($x), :tol(1e-6)) };
law 'sin and cos at the multiples of pi/2', (-40 .. 40).list, -> $k {
    ('sin' => near(sin($k * pi / 2), (0, 1, 0, -1)[$k mod 4], :tol(1e-12)) || sin($k * pi / 2).abs < 1e-12,
     'cos' => near(cos($k * pi / 2), (1, 0, -1, 0)[$k mod 4], :tol(1e-12)) || cos($k * pi / 2).abs < 1e-12) };

# pi and e are terms, not functions: they take no argument, so what follows is an operator.
law 'pi is a term: x + pi, pi + x, x + pi + 0', @r, -> $x { my $p = pi;
    ('right' => same($x + pi, $x + $p), 'left' => same(pi + $x, $p + $x), 'middle' => same($x + pi + 0, $x + $p + 0),
     'times' => same(pi * $x, $p * $x), 'minus' => same(pi - $x, $p - $x)) };
law 'e is a term: x + e, e + x, x + e + 0', @r, -> $x { my $v = e;
    ('right' => same($x + e, $x + $v), 'left' => same(e + $x, $v + $x), 'middle' => same($x + e + 0, $x + $v + 0),
     'times' => same(e * $x, $v * $x), 'minus' => same(e - $x, $v - $x)) };
law 'a constant called as a sub is not declared', <e pi tau>, -> $name {
    so ("$name\()", "3 + $name\()").map(-> $code { my $r = try EVAL $code; my $x = $!;
        my @all = $x ~~ X::Comp::Group ?? flat($x.panic, $x.sorrows.list) !! ($x,);
        !$r.defined && so @all.grep(X::Undeclared::Symbols | X::Undeclared) }).all };

done-laws;
