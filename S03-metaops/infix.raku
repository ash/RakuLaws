# Laws behind roast/S03-metaops/infix.t and misc.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i  = ints(:n(60));
my @p  = positives(:n(60)).grep(* < 2 ** 64).list;
my @s  = ascii-strings(:n(40));
my @il = (^150).map({ my $n = 1 + rnd(5); ([(^$n).map({ one-of(@p) })], [(^$n).map({ one-of(@p) })]) }).List;       # two arrays of one length

# Every infix operator has a sub, and so has its assignment form.
my @int-ops = '+' => (&[+], &[+=]), '-' => (&[-], &[-=]), '*' => (&[*], &[*=]), '×' => (&[×], &[×=]), '%' => (&[%], &[%=]), 'max' => (&[max], &[max=]), 'min' => (&[min], &[min=]),
              'mod' => (&[mod], &[mod=]), 'div' => (&[div], &[div=]), 'gcd' => (&[gcd], &[gcd=]), 'lcm' => (&[lcm], &[lcm=]), '+|' => (&[+|], &[+|=]), '+&' => (&[+&], &[+&=]), '+^' => (&[+^], &[+^=]),
              '/' => (&[/], &[/=]), '÷' => (&[÷], &[÷=]);
my @str-ops = '~' => (&[~], &[~=]), '~|' => (&[~|], &[~|=]), '~&' => (&[~&], &[~&=]), '~^' => (&[~^], &[~^=]);

law 'the sub of op= assigns op(a, b) to a and returns it', triples-of(@int-ops, @p, @p), -> $op, $a, $b { my (&op, &assign) = $op.value; my $v = $a; my $r = assign($v, $b);
    same($v, op($a, $b)) && same($r, op($a, $b)) };
law 'the sub of a string op= assigns too',   triples-of(@str-ops, @s, @s), -> $op, $a, $b { my (&op, &assign) = $op.value; my $v = $a; my $r = assign($v, $b); same($v, op($a, $b)) && same($r, op($a, $b)) };
law 'x= and ** = as subs',                   pairs-of(@s, (0 .. 5).list), -> $a, $n { my $v = $a; &[x=]($v, $n); my $w = 3; &[**=]($w, $n); same($v, $a x $n) && same($w, 3 ** $n) };
law 'hyper with an operator sub is the operator on each pair', pairs-of(@int-ops, @il), -> $op, (@a, @b) { my (&op, &assign) = $op.value; my @want = (^@a).map({ op(@a[$_], @b[$_]) });
    alike(@a »[&op]« @b, @want) && alike(@a «[&op]» @b, @want) && alike(@a »[&op]» @b, @want) && alike(@a «[&op]« @b, @want) };
law 'hyper with an assignment sub changes the left list', pairs-of(@int-ops, @il), -> $op, (@a, @b) { my (&op, &assign) = $op.value; my @want = (^@a).map({ op(@a[$_], @b[$_]) });
    my @v = @a.list; my @r = @v »[&assign]« @b; my @w = @a.list; my @r2 = @w «[&assign]» @b; my @u = @a.list; my @r3 = @u »[&assign]» 3;
    alike(@v, @want) && alike(@r, @want) && alike(@w, @want) && alike(@u, [@a.map({ op($_, 3) })]) };
law 'hyper with an operator sub and a single value', triples-of(@int-ops, @il, @p), -> $op, (@a, @b), $k { my (&op, &assign) = $op.value;
    alike(@a »[&op]» $k, [@a.map({ op($_, $k) })]) && alike($k «[&op]« @a, [@a.map({ op($k, $_) })]) && same($k »[&op]« $k, op($k, $k)) };

# Assignment forms inside assignment forms.
law 'an assignment form is a place to assign to again', pairs-of(@i, @i), -> $a, $b { my $v; ($v //= $a) += $b; my $w = $a; ($w += $b) *= 2; my $u = $a; (($u -= $b) //= 0) += 1;
    same($v, $a + $b) && same($w, ($a + $b) * 2) && same($u, $a - $b + 1) };
law 'R with an assignment form assigns to the right side', pairs-of(@i, @i), -> $a, $b { my $v = $a; $b R+= $v; my $w = $a; $b R-= ($w ||= 7); my $u; $b R+= ($u //= $a);
    same($v, $a + $b) && same($w, ($a || 7) - $b) && same($u, $a + $b) };
law 'a reduction form of an operator assigns like the operator', pairs-of(@i, @i), -> $a, $b { my $v = $a; $v [+]= $b; my $w = $a; $w [R-]= $b; my $u = $a; $u [max]= $b;
    same($v, $a + $b) && same($w, $b - $a) && same($u, $a max $b) };
law 'nested metaoperators compose',          @il, -> @a, @b { alike(((@a Z+ @b) »*» 2).List, ((@a »+« @b) »*» 2).List) && equal(([+] @a »*« @b), ([+] @a Z* @b)) && alike(([\+] @a »*» 2).List, ([\+] @a).map(* * 2).List)
    && alike((@a RZ- @b).List, (@b Z- @a).List) && alike((@a ZR- @b).List, (@b Z- @a).List) && alike((@a X+ @b).sort.List, (@b X+ @a).sort.List) && equal(([max] @a «+» @b), max((^@a).map({ @a[$_] + @b[$_] }))) };
law 'S metaoperator: the same result, evaluated in order', pairs-of(@i, @i), -> $a, $b { my @seen; my $r = (do { @seen.push(1); $a }) S+ (do { @seen.push(2); $b }); same($r, $a + $b) && alike(@seen, [1, 2]) && same($a S- $b, $a - $b) };

# Kept last and inside EVAL: forms that an implementation may not parse.
use MONKEY-SEE-NO-EVAL;
law 'S inside a reduction',                  pairs-of(@i, @i), -> $a, $b { same(EVAL('[S*] $a, $b, 2'), $a * $b * 2) };

done-laws;
