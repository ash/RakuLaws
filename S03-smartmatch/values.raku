# Laws behind roast/S03-smartmatch/00-sanity.t, any-any.t, any-num.t, any-str.t, any-complex.t, any-bool.t and disorganized.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i = (-30 .. 30).list;
my @x = flat ints(:n(50)), rats(:n(50));
my @s = strings(:n(60));
my @any = 0, 1, -1, 2.5, 1e0, 'a', '', '1', Int, Str, Any, True, False, (1, 2), [], { a => 1 }, 3+4i, NaN;

# Against a number: numeric equality.
law 'x ~~ n is x == n, for numbers',         pairs-of((flat @i, @i.map(*.Rat), @i.map(*.Num)), (flat @i, @i.map(*.Rat), @i.map(*.Num))), -> $x, $n { same($x ~~ $n, $x == $n) };
law 'x ~~ n on exact numbers of any size',   pairs-of(@x, @x), -> $x, $n { same($x ~~ $n, $x == $n) && $x ~~ $x };
law 'a numeric string matches a number it equals', pairs-of(@i, @i), -> $x, $n { same("$x" ~~ $n, $x == $n) && same("$x.0" ~~ $n, $x == $n) && same(" $x " ~~ $n.Rat, $x == $n) };
law 'a string that is no number matches no number', pairs-of(<abc x1 1x 1.2.3 -- 0x>, (flat @i, 0.5, 1e0)), -> $s, $n { same($s ~~ $n, False) };
law 'NaN matches NaN, and nothing else does', (flat @i, 0.5, 1e0, Inf, -Inf), -> $x { NaN ~~ NaN && !($x ~~ NaN) && !(NaN ~~ $x) };
law 'a list or hash matches a number as its number of elements', pairs-of(int-lists(:n(40)), (0 .. 8).list), -> @l, $n { same(@l ~~ $n, +@l == $n) && same(@l.List ~~ $n, +@l == $n) };
law 'x !~~ n is the negation',               pairs-of(@x, @x), -> $x, $n { same($x !~~ $n, !($x ~~ $n)) };

# Against a string: string equality.
law 'x ~~ s is x eq s, for strings',         pairs-of(@s, @s), -> $x, $s { same($x ~~ $s, $x eq $s) && $x ~~ $x && same($x !~~ $s, $x ne $s) };
law 'a number matches a string that is its .Str', pairs-of(@x, @x), -> $x, $y { same($x ~~ ~$y, ~$x eq ~$y) && $x ~~ ~$x };
law 'matching a string is exact: case and spaces count', words-domain(:n(60)), -> $w { $w ~~ $w && !("$w " ~~ $w) && !(" $w" ~~ $w) && same($w.uc ~~ $w, $w.uc eq $w) && same($w ~~ $w.lc, $w eq $w.lc) };
law 'a whole number as a Rat or Num matches the string of the Int', @i, -> $n { $n.Rat ~~ "$n" && $n.Num ~~ "$n" && !($n ~~ "$n.0") };

# Against a Complex.
my @c = complexes(:n(40));
law 'z ~~ w is z == w for Complex',          pairs-of(@c, @c), -> $z, $w { same($z ~~ $w, $z == $w) && $z ~~ $z };
law 'a real matches the Complex with no imaginary part', @i, -> $n { $n ~~ Complex.new($n, 0) && Complex.new($n, 0) ~~ $n && Complex.new($n, 0) ~~ $n.Rat && !($n ~~ Complex.new($n, 1)) && "$n" ~~ Complex.new($n, 0) };
law 'Complex against types',                 @c, -> $z { $z ~~ Complex && $z ~~ Numeric && !($z ~~ Real) && $z ~~ Cool && !($z.re ~~ Complex) };

# Against a Bool: the Bool itself, whatever is on the left.
law 'x ~~ True is True and x ~~ False is False', @any, -> $x { same($x ~~ True, True) && same($x ~~ False, False) && same($x !~~ True, False) && same($x !~~ False, True) };
law 'a Bool expression on the right is its own answer', pairs-of(@i, @i), -> $x, $y { same($x ~~ ($y > 0), $y > 0) && same($x ~~ so($y %% 2), $y %% 2) && same($x ~~ ?$y, ?$y) && same($x ~~ !$y, !$y) };
law 'a Bool on the left matches a type or value like any value', (True, False), -> $b { $b ~~ Bool && $b ~~ Int && same($b ~~ 1, $b) && same($b ~~ 0, !$b) && same($b ~~ 'True', $b) };

# The topic.
law 'the right side is evaluated with the left side as its topic', (flat @i, @s.head(20)), -> $x { my $seen; my $r = $x ~~ { $seen = $_; True }; same($seen, $x) && same($x ~~ .Str, True) && same($x ~~ (.defined), True) };
law 'x ~~ .method matches x against what the method gives', @i, -> $x {
    same($x ~~ .abs, $x == $x.abs) && same($x ~~ .is-prime, $x.is-prime) && same($x ~~ .Str, True) && same($x ~~ .succ, False) && same($x ~~ .so, ?$x) && same($x ~~ .not, !$x) };
law 'smartmatch leaves the outer topic alone', @i, -> $x { my $r = do given 'outer' { my $m = $x ~~ { $_ == $x }; $_ }; $r eq 'outer' };

# Against Any, Mu and the Whatever.
law 'everything matches Any and Mu; only undefined things match a type object as a value', @any, -> $x { $x ~~ Any && $x ~~ Mu && same($x ~~ Any:U, !$x.defined) && same($x ~~ Any:D, $x.defined) };
law 'everything matches a Whatever',         @any, -> $x { my $w = *; ($x ~~ $w) === True };
law 'smartmatch gives a Bool against values and types', pairs-of(@any, @any.grep({ $_ !~~ Callable && $_ !~~ Positional && $_ !~~ Associative })), -> $x, $y { ($x ~~ $y) ~~ Bool && ($x !~~ $y) ~~ Bool };
law 'ACCEPTS is the method behind ~~',       pairs-of(@x, @x), -> $x, $y { same($y.ACCEPTS($x), $x ~~ $y) && same(Int.ACCEPTS($x), $x ~~ Int) && same((~$y).ACCEPTS($x), $x ~~ ~$y) };

table 'smartmatch of different kinds', pairs-of((1, 1.0, 1e0, '1', '1.0', ' 1', 'a', '', 0, '0', True, False, Int, Any, Nil, NaN, 'NaN', Inf, 'Inf', 1+0i, (1,), [1], (), 'abc'),
                                                (1, 1.0, 1e0, '1', '1.0', 'a', '', 0, True, False, Int, Str, Any, NaN, Inf, 1+0i, Numeric, Cool), :n(250)), -> $x, $y { $x ~~ $y };

done-laws;
