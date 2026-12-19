# Laws behind roast/S03-operators/assign.t, inplace.t, scalar-assign.t, assign-is-not-binding.t and chained-declarators.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i = ints(:n(80));
my @q = small-rats(:n(80));
my @x = flat @i, @q;
my @s = strings(:n(60));
my @n = (0 .. 6).list;
my @lists = int-lists;

law 'a op= b is a = a op b, for arithmetic', pairs-of(@x, @x), -> $a, $b {
    my $p = $a; $p += $b; my $q = $a; $q -= $b; my $r = $a; $r *= $b;
    ('+=' => same($p, $a + $b), '-=' => same($q, $a - $b), '*=' => same($r, $a * $b)) };
law '/= %= div= mod= **=',                  pairs-of(@i, (1 .. 9).list), -> $a, $b {
    my $p = $a; $p /= $b; my $q = $a; $q %= $b; my $r = $a; $r div= $b; my $s = $a; $s mod= $b; my $t = $a; $t **= $b; my $u = $a; $u gcd= $b; my $v = $a; $v lcm= $b;
    ('/=' => same($p, $a / $b), '%=' => same($q, $a % $b), 'div=' => same($r, $a div $b), 'mod=' => same($s, $a mod $b), '**=' => same($t, $a ** $b),
     'gcd=' => same($u, $a gcd $b), 'lcm=' => same($v, $a lcm $b)) };
law 'bitwise assignment forms',             pairs-of(@i, @i), -> $a, $b {
    my $p = $a; $p +&= $b; my $q = $a; $q +|= $b; my $r = $a; $r +^= $b; my $s = $a; $s +<= 3; my $t = $a; $t +>= 3;
    ('+&=' => same($p, $a +& $b), '+|=' => same($q, $a +| $b), '+^=' => same($r, $a +^ $b), '+<=' => same($s, $a +< 3), '+>=' => same($t, $a +> 3)) };
law 'string assignment forms',              triples-of(@s, @s, @n), -> $a, $b, $n {
    my $p = $a; $p ~= $b; my $q = $a; $q x= $n; my $r = $a; $r min= $b; my $t = $a; $t max= $b;
    ('~=' => same($p, $a ~ $b), 'x=' => same($q, $a x $n), 'min=' => same($r, $a min $b), 'max=' => same($t, $a max $b)) };
law 'the assignment form returns the variable', pairs-of(@x, @x), -> $a, $b { my $p = $a; my $r := ($p += $b); $r =:= $p && ($p -= $b) == $a && (($p *= 2) += 1) == 2 * $a + 1 };
law 'a .= method is a = a.method',          @x, -> $a { my $p = $a; $p .= abs; my $q = $a; $q .= Str; my $r = $a; $r .= succ; my @l = 3, 1, 2; @l .= sort;
    same($p, $a.abs) && same($q, $a.Str) && same($r, $a.succ) && alike(@l, [1, 2, 3]) };
law 'assignment forms on array and hash elements', pairs-of(@x, @x), -> $a, $b { my @l = $a, $a; @l[1] += $b; my %h = k => $a; %h<k> *= $b; %h<new> += $b; @l[3] ~= 'z';
    same(@l[1], $a + $b) && same(@l[0], $a) && same(%h<k>, $a * $b) && same(%h<new>, $b) && @l[3] eq 'z' && !@l[2].defined };
law 'an undefined variable starts from the identity of the operator', pairs-of(@i, @s), -> $a, $s {
    my $p; $p += $a; my $q; $q *= $a; my $r; $r ~= $s; my $t; $t -= $a; my $u; $u +|= $a; my @l; @l[0] ~= $s;
    ('+=' => same($p, $a), '*=' => same($q, $a), '~=' => same($r, $s), '-=' => same($t, -$a), '+|=' => same($u, $a), 'element' => same(@l[0], $s)) };

# Plain assignment.
law 'assignment copies the value, and returns the variable', pairs-of(@x, @x), -> $a, $b { my $p = $a; my $q = $p; $q = $b;
    same($p, $a) && same($q, $b) && ($p = $b) =:= $p && same($p, $b) };
law 'chained assignment assigns to all',    @x, -> $a { my ($p, $q, $r); $p = $q = $r = $a; same($p, $a) && same($q, $a) && same($r, $a) && !($p =:= $q) };
law 'list assignment gives each variable its value', triples-of(@x, @x, @x), -> $a, $b, $c { my ($p, $q, $r) = $a, $b, $c; my ($t, $u) = $a, $b, $c; my ($v, $w, $z) = $a, $b;
    same($p, $a) && same($q, $b) && same($r, $c) && same($t, $a) && same($u, $b) && same($v, $a) && same($w, $b) && !$z.defined };
law 'a swap by list assignment',            pairs-of(@x, @x), -> $a, $b { my ($p, $q) = $a, $b; ($p, $q) = ($q, $p); my @l = $a, $b; @l[0, 1] = @l[1, 0];
    same($p, $b) && same($q, $a) && alike(@l, [$b, $a]) };
law 'a rotation by list assignment',        triples-of(@x, @x, @x), -> $a, $b, $c { my ($p, $q, $r) = $a, $b, $c; ($p, $q, $r) = ($q, $r, $p); same($p, $b) && same($q, $c) && same($r, $a) };
law 'an array in a list assignment takes all that is left', @lists, -> @l { my ($h, @rest) = @l.list; my (@all, $none) = @l.list; my ($p, $q, @r) = @l.list;
    alike(@rest, [@l.skip]) && alike(@all, [@l.list]) && !$none.defined && equal(+@r, max(0, @l - 2)) && ($h === @l[0] || !@l) };
law 'list assignment in numeric context counts the right side', @lists, -> @l { my ($p, $q); my $n = +(($p, $q) = @l.list); my $m = +(my @c = @l.list); equal($m, +@l) };
law 'assigning an array copies it',         @lists, -> @l { my @c = @l; @c.push: 99; @c[0] = 77; my %h = a => 1; my %g = %h; %g<b> = 2;
    equal(+@c, @l + 1) && !(@c =:= @l) && (@l[0] // 0) != 77 && @l.none == 99 && equal(+%h, 1) };
law 'assigning an array to a scalar shares it; assigning to an array does not', @lists, -> @l { my @src = @l.list; my $ref = @src; my @copy = @src; @src.push: 42;
    equal(+$ref, @l + 1) && equal(+@copy, +@l) && $ref[*-1] == 42 };
law 'assigning a list to a scalar keeps the list; to an array spreads it', triples-of(@x, @x, @x), -> $a, $b, $c { my $s = ($a, $b, $c); my @a = ($a, $b, $c); my @one = $s;
    $s ~~ List && equal(+$s, 3) && equal(+@a, 3) && equal(+@one, 1) && same($s[1], $b) && same(@a[2], $c) };
law 'hash assignment from pairs and from a flat list agree', @lists, -> @l { my %p = @l.map({ "k$_" => $_ * 2 }); my %f = @l.map({ |("k$_", $_ * 2) });
    %p eqv %f && equal(+%p, +@l.unique) };
law 'a declaration with assignment returns the variable', pairs-of(@x, @x), -> $a, $b { (my $p = $a) =:= $p && same((my $q = $a) + $b, $a + $b) && alike((my @l = $a, $b), [$a, $b]) };
law 'chained declarators give the same value', @x, -> $a { my $p = my $q = $a; our $laws-r = my $t = $a; same($p, $a) && same($q, $a) && same($laws-r, $a) && same($t, $a) };

done-laws;
