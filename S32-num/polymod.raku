# Laws behind roast/S32-num/polymod.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Put the remainders back together: r0 + d0 * (r1 + d1 * (r2 + ...)).
sub rebuild(@r, @d) { my $v = @r[*-1]; $v = @r[$_] + @d[$_] * $v for (^@d).reverse; $v }

# The divisions of the Roast file.
my @roast = ((86400, (60,)), (86400, (60, 60)), (86400, (60, 60, 24)), (0x1234567890, (16, 16, 16, 16, 16)), (1234567, (256, 256, 256, 256, 256, 256, 256)), (42, (2, 3)), (42.Rat, (2, 3))).List;
my @divisors = (^200).map({ (^(1 + rnd(4))).map({ 2 + rnd(1000) }).eager.list }).list;

law 'the remainders rebuild the number',   (|pairs-of(naturals, @divisors), |@roast).List, -> $n, @d { rebuild($n.polymod(@d), @d) == $n && alike($n.polymod(|@d).List, $n.polymod(@d).List) };
law 'there is one remainder more than there are divisors', (|pairs-of(naturals, @divisors), |@roast).List, -> $n, @d {
    $n.polymod(@d).elems == @d + 1 };
law 'each remainder is below its divisor',  (|pairs-of(naturals, @divisors), |@roast).List, -> $n, @d {
    my @r = $n.polymod(@d); so all((^@d).map({ 0 <= @r[$_] < @d[$_] })) };
law 'polymod of one divisor is (n mod d, n div d)', (|pairs-of(naturals, (2 .. 1000)), (86400, 60)).List, -> $n, $d {
    $n.polymod($d).List eqv ($n mod $d, $n div $d) };
law 'polymod(10 xx *) is the decimal digits, last first', (|positives, 1234567890).List, -> $n { $n.polymod(10 xx *).join eq $n.Str.flip };
law 'polymod(2 xx *) is the binary digits, last first',   positives, -> $n { $n.polymod(2 xx *).join eq $n.base(2).flip };
law 'a lazy list of divisors gives the same remainders, and may stop once nothing is left', (|pairs-of(naturals, @divisors), |@roast).List, -> $n, @d {
    my @lazy = $n.polymod(lazy @d); my @full = $n.polymod(@d);
    @lazy eqv @full[^@lazy].Array && @full[+@lazy .. *].sum == 0 };
law 'the remainders rebuild a Rat',         pairs-of(small-rats.map(*.abs), @divisors), -> $x, @d { rebuild($x.polymod(@d), @d) == $x };

table 'polymod', pairs-of((flat 0, 1, -1, -86400, 86400, 10e0, 7.5, 2 ** 70), ((60,), (60, 60), (60, 60, 24), (1,), (10, 1), (1.5,), (7, 0))),
    -> $n, @d { $n.polymod(@d) };

done-laws;
