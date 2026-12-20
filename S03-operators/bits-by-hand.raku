# Laws behind roast/S03-operators/bit.t, numeric-shift.t, buf.t, assign.t and arith.t: the bitwise operators against a table of two digits,
# applied to the binary digits of the numbers, of the code points or of the bytes, one place after the other.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my %and = <00 01 10 11> Z=> <0 0 0 1>; my %or = <00 01 10 11> Z=> <0 1 1 1>; my %xor = <00 01 10 11> Z=> <0 1 1 0>;
my %hex = <0000 0001 0010 0011 0100 0101 0110 0111 1000 1001 1010 1011 1100 1101 1110 1111> Z=> <0 1 2 3 4 5 6 7 8 9 A B C D E F>;
my %bin = %hex.antipairs;
# The digits of a number, so many of them; those of a negative one are the digits of its opposite less one, turned over.
sub turned($d) { $d.trans('01' => '10') }
sub bits($n, $w) { my $d = ($n < 0 ?? -$n - 1 !! $n).base(16).comb.map({ %bin{$_} }).join; $d = '0' x ($w - $d.chars) ~ $d if $d.chars < $w; $d = $d.substr(*-$w); $n < 0 ?? turned($d) !! $d }
sub by(%t, $a, $b) { ($a.comb Z~ $b.comb).map({ %t{$_} }).join }
sub places(*@n) { my $w = 8; $w = $w + $w while @n.grep(*.abs >= 2 ** ($w - 1)); $w }
sub int-with($got, $digits) { same-str("{$got.^name} {bits($got, $digits.chars)}", "Int $digits") }

my @roast = (0xdead, 0xbeef), (-5, -2), (-7, -6), (1, 2), (1, 3), (0xdeaddead0000deaddead0000dead, 0xbeef0000beef0000beef0000beef), (2 ** 30, 1), (42, 24), (12, 10), (2 ** 64, 2 ** 64 - 1), (-(2 ** 63), 2 ** 63);
law '+&, +|, +^ and prefix +^ go by the table of two digits in every place', (|@roast, |pairs-of(ints(:n(60)), ints(:n(60)), :n(170))).List, -> $a, $b { my $w = places($a, $b); my ($p, $q) = bits($a, $w), bits($b, $w);
    ('+&' => int-with($a +& $b, by(%and, $p, $q)), '+|' => int-with($a +| $b, by(%or, $p, $q)), '+^' => int-with($a +^ $b, by(%xor, $p, $q)), 'prefix +^' => int-with(+^$a, turned($p)), '+^a +& b' => int-with(+^$a +& $b, by(%and, turned($p), $q)),
     'assigned' => do { my ($x, $y, $z) = $a xx 3; $x +&= $b; $y +|= $b; $z +^= $b; int-with($x, by(%and, $p, $q)) && int-with($y, by(%or, $p, $q)) && int-with($z, by(%xor, $p, $q)) }) };
my @shifts = (32, 1), (257, 7), (33023, 7), (15, 3), (16, 3), (17, 3), (-15, 3), (-16, 3), (-17, 3), (-123, 32), (-0x8000000000000000, 32), (0x8000000000000000, 32), (-12, 32), (12, 32), (0xdeaddead0000deaddead0000dead, 4), (10, 2), (1, 8), (511, 8), (32, 2), |((-4 .. -1) X (1 .. 3)).map(*.List);
law 'a shift to the left writes noughts after the digits, one to the right drops the last ones; a negative shift goes the other way', (|@shifts, |pairs-of(ints(:n(60)), (0 .. 70).List, :n(120))).List, -> $a, $n { my $w = places($a) + 1; my $d = bits($a, $w);
    my $left = $d ~ '0' x $n; my $right = $n < $w ?? $d.substr(0, $w - $n) !! $d.substr(0, 1); my int $k = $a.abs < 2 ** 60 ?? $a !! 10; my $kd = $k == $a ?? $right !! bits(10, 5).substr(0, 5 - (5 min $n)) || '0';
    ('+<' => int-with($a +< $n, $left), '+>' => int-with($a +> $n, $right), '+> -n' => int-with($a +> -$n, $left), '+< -n' => $n > 63 || int-with($a +< -$n, $right), 'native' => int-with($k +> $n, $kd),
     'X' => (($a, $a) X+> $n).map({ bits($_, $right.chars) }).List eqv ($right, $right), 'assigned' => do { my ($x, $y) = $a xx 2; $x +<= $n; $y +>= $n; int-with($x, $left) && int-with($y, $right) }) };
law 'the hexadecimal digits stand for four binary ones each', (0x7FFFFFFF + 1, 0xdead, 0xbeef, 0x80001218, 0x7ffea80f, 0, 1, 255, 2 ** 64, |naturals(:n(40))).List, -> $n { my $w = places($n); my $d = bits($n, $w).comb(4).map({ %hex{$_} }).join; $d = $d.substr(1) while $d.chars > 1 && $d.starts-with('0');
    ('base(16)' => same-str($n.base(16), $d), 'the opposite' => same-str((-$n).base(16), $n == 0 ?? '0' !! "-$d"), 'after a sum' => $n == 0 || same-str((-($n - 1) - 1).base(16), "-$d"), 'base(2)' => same-str('0' x ($w - $n.base(2).chars) ~ $n.base(2), bits($n, $w))) };

# On strings and on buffers.
sub wide($s) { $s.ords.map({ bits($_, 24) }) }
sub str-by(%t, @p, @q) { my $n = (+@p, +@q).max; (^$n).map(-> $i { by(%t, @p[$i] // '0' x 24, @q[$i] // '0' x 24) }) }
my @texts = <a A>, <a b>, <a B>, <AAAAA zzzzz>, <z I>, <z C>, ('A' x 150, 'z' x 75), |pairs-of(ascii-strings(:n(40)), ascii-strings(:n(40)), :n(60));
law 'on strings the bitwise operators work on the code points, and a short one is filled up with noughts', @texts, -> $a, $b { my @p = wide($a); my @q = wide($b); my $both = (+@p, +@q).min; my &is = -> $got, @w { same-str("{$got.^name} {wide($got).join(' ')}", "Str {@w.join(' ')}") };
    ('~&' => is($a ~& $b, str-by(%and, @p.head($both), @q.head($both))), '~|' => is($a ~| $b, str-by(%or, @p, @q)), '~^' => is($a ~^ $b, str-by(%xor, @p, @q)),
     'assigned' => do { my ($x, $y, $z) = $a xx 3; $x ~&= $b; $y ~|= $b; $z ~^= $b; is($x, str-by(%and, @p.head($both), @q.head($both))) && is($y, str-by(%or, @p, @q)) && is($z, str-by(%xor, @p, @q)) }) };
my @bytes = ('foo', 'bar'), ('ber', 'baz'), ('aaaaa', 'aa'), ('', 'x'), ('', ''), |pairs-of(ascii-strings(:n(30)), ascii-strings(:n(30)), :n(50));
law 'on buffers they work on the bytes, and a short one is filled up with noughts', @bytes, -> $a, $b { my $p = $a.encode; my $q = $b.encode; my @p = $p.list.map({ bits($_, 24) }); my @q = $q.list.map({ bits($_, 24) });
    my &is = -> $got, @w { $got ~~ Blob && same-str($got.list.map({ bits($_, 24) }).join(' '), @w.join(' ')) };
    ('~&' => is($p ~& $q, str-by(%and, @p, @q)), '~|' => is($p ~| $q, str-by(%or, @p, @q)), '~^' => is($p ~^ $q, str-by(%xor, @p, @q)), 'prefix ~^' => is(~^$p, @p.map({ '0' x 16 ~ turned(.substr(16)) })), 'kind' => ($p ~& $q) ~~ utf8 && ($p ~| $q) ~~ utf8 && ($p ~^ $q) ~~ utf8 && (~^$p) ~~ utf8,
     'eqv' => ($p ~& $q) eqv utf8.new(str-by(%and, @p, @q).map(*.parse-base(2)))) };

done-laws;
