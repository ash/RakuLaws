# Laws behind roast/S03-sequence/basic.t, misc.t and exhaustive.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub fails($type, &code) { my $r = try code(); my $e = $!; $e = $r.exception if !$e && $r ~~ Failure; $r.defined; $e ~~ $type }
my @a = flat (-30 .. 30), ints(:n(40)), small-rats(:n(40));      # where a sequence starts
my @d = flat (1 .. 12), (-12 .. -1), 0.5, -0.25, 1/3, -2/7, 2**64;   # steps, never zero
my @k = (0 .. 12).list;                                           # how many steps
my @r = 2, 3, -2, -3, 10, 1/2, -1/2, 1/3, 3/2, -5;                # ratios
my @g = 1, 2, 3, 5, 7, 1/2, 2/3, 2**70;                           # where a geometric sequence starts
my @small = (-12 .. 12).list;

# From one value to another: by ones, up or down.
law 'a ... b counts from a to b by ones, up or down', pairs-of(@small, @small), -> $a, $b {
    alike((($a ... $b)).List, ($a <= $b ?? ($a .. $b).List !! ($b .. $a).reverse.List)) && equal(($a ... $b).elems, ($a - $b).abs + 1) };
law 'a ... b is the reverse of b ... a',      pairs-of(@small, @small), -> $a, $b { alike(($a ... $b).List, ($b ... $a).reverse.List) };
law 'a ... a is one element',                 @a, -> $a { alike(($a ... $a).List, ($a,)) && alike(($a, $a ... $a).List, ($a,)) };
law 'when the end is not hit, counting stops before passing it', pairs-of(@small, @small), -> $a, $b { my $end = $b + 0.5;
    alike(($a ... $end).List, $a <= $end ?? ($a .. $b).List !! ($a, $a - 1 ... $b + 1).List) };

# Arithmetic sequences against the closed form.
law 'a, a+d ... a+k*d is a + i*d for i in 0..k', triples-of(@a, @d, @k), -> $a, $d, $k { my @s = $k ?? ($a, $a + $d ... $a + $k * $d) !! ($a ... $a);
    equal(+@s, $k + 1) && so all((0 .. $k).map({ @s[$_] == $a + $_ * $d })) };
law 'three terms give the same arithmetic sequence as two', triples-of(@a, @d, (2 .. 12).list), -> $a, $d, $k {
    alike(($a, $a + $d, $a + 2 * $d ... $a + $k * $d).List, ($a, $a + $d ... $a + $k * $d).List) };
law 'the k-th term of an endless arithmetic sequence is a + k*d', triples-of(@a, @d, @k), -> $a, $d, $k { equal(($a, $a + $d ... *)[$k], $a + $k * $d) && equal(($a, $a + $d, $a + 2 * $d ... *)[$k], $a + $k * $d) };
law 'an arithmetic sequence stops before passing an end it does not hit', triples-of(@small, (1 .. 6).list, (0 .. 40).list), -> $a, $d, $n { my $end = $a + $n;
    alike(($a, $a + $d ... $end).List, (0 .. $n div $d).map({ $a + $_ * $d }).List) && alike(($a, $a - $d ... $a - $n).List, (0 .. $n div $d).map({ $a - $_ * $d }).List) };
law 'the sum of an arithmetic sequence is the closed form', triples-of(@a, @d, @k), -> $a, $d, $k { equal(($a, $a + $d ... $a + ($k + 1) * $d).sum, ($k + 2) * (2 * $a + ($k + 1) * $d) / 2) };
law 'consecutive terms differ by the step',   triples-of(@a, @d, (2 .. 12).list), -> $a, $d, $k { my @s = $a, $a + $d ... $a + $k * $d; so all((1 .. $k).map({ @s[$_] - @s[$_ - 1] == $d })) };
law 'a constant sequence: a, a ... * is all a', pairs-of(@a, @k), -> $a, $k { same(($a, $a ... *)[$k], $a) && alike(($a, $a ... $a).List, ($a,)) };

# Geometric sequences against the closed form.
law 'a, a*r, a*r*r ... a*r**k is a * r**i for i in 0..k', triples-of(@g, @r, (2 .. 9).list), -> $a, $r, $k {
    my @s = $a, $a * $r, $a * $r * $r ... $a * $r ** $k; equal(+@s, $k + 1) && so all((0 .. $k).map({ @s[$_] == $a * $r ** $_ })) };
law 'the k-th term of an endless geometric sequence is a * r**k', triples-of(@g, @r, @k), -> $a, $r, $k { equal(($a, $a * $r, $a * $r * $r ... *)[$k], $a * $r ** $k) };
law 'consecutive terms of a geometric sequence have the ratio', triples-of(@g, @r, (2 .. 9).list), -> $a, $r, $k { my @s = $a, $a * $r, $a * $r * $r ... $a * $r ** $k;
    so all((1 .. $k).map({ @s[$_] == @s[$_ - 1] * $r })) };
law 'a geometric sequence stops before passing an end it does not hit', triples-of((1 .. 5).list, (2 .. 4).list, (1 .. 3000).list), -> $a, $r, $n { my $end = $a * $r * $r + $n;
    my @want = $a, $a * $r, $a * $r * $r; @want.push: @want[*-1] * $r while @want[*-1] * $r <= $end; alike(($a, $a * $r, $a * $r * $r ... $end).List, @want.List) };
law 'the sum of a geometric sequence is the closed form', triples-of(@g, @r, (2 .. 9).list), -> $a, $r, $k { equal(($a, $a * $r, $a * $r * $r ... $a * $r ** $k).sum, $a * ($r ** ($k + 1) - 1) / ($r - 1)) };
law 'a geometric sequence may start below zero', triples-of((-1, -2, -4, -1/2, -7), @r, (2 .. 9).list), -> $a, $r, $k {
    my @s = $a, $a * $r, $a * $r * $r ... $a * $r ** $k; equal(+@s, $k + 1) && so all((^@s).map({ @s[$_] == $a * $r ** $_ })) };
law 'three terms that are neither arithmetic nor geometric cannot be continued', triples-of((1 .. 9).list, (1 .. 9).list, (1 .. 9).list).grep(-> ($a, $b, $c) { $b - $a != $c - $b && $b * $b != $a * $c }).list, -> $a, $b, $c {
    fails(X::Sequence::Deduction, { ($a, $b, $c ... *)[5] }) };

# Excluded ends.
law '...^ leaves the end out when it is reached', triples-of(@small, (1 .. 6).list, (1 .. 8).list), -> $a, $d, $k { my @full = $a, $a + $d ... $a + $k * $d;
    alike(($a, $a + $d ...^ $a + $k * $d).List, @full.head($k).List) && alike(($a, $a + $d ...^ $a + $k * $d + 0.5).List, @full.List) };
law '^... leaves the start out, ^...^ both',  pairs-of(@small, @small), -> $a, $b { my @full = $a ... $b;
    alike(($a ^... $b).List, @full.skip.List) && alike(($a ...^ $b).List, @full.head(@full - 1).List) && alike(($a ^...^ $b).List, @full.skip.head(max(0, @full - 2)).List) };
law 'the Unicode forms … and …^',             pairs-of(@small, @small), -> $a, $b { alike(($a … $b).List, ($a ... $b).List) && alike(($a …^ $b).List, ($a ...^ $b).List) && alike(($a, $a + 2 … *)[^4].List, ($a, $a + 2 ... *)[^4].List) };

# What a sequence is.
law 'a sequence is a Seq; one with * as its end is lazy', pairs-of(@small, @small), -> $a, $b { ($a ... $b) ~~ Seq && !($a ... $b).is-lazy && ($a ... *).is-lazy && ($a, $a + 2 ... *).is-lazy };
law 'the terms given are the first terms',    triples-of(@a, @a, @a), -> $a, $b, $c { alike(($a, $b, $c, { $_ + 1 } ... *)[^3].List, ($a, $b, $c)) && same(($a, $b, $c, { $_ + 1 } ... *)[3], $c + 1) };
law 'a list on the left is the start of the sequence', lists-of(@small, :n(60), :max(4)).grep(*.elems).list, -> @l { my $last = @l[*-1]; alike((|@l, { $_ + 1 } ... *)[^(@l + 3)].List, (|@l, $last + 1, $last + 2, $last + 3)) };
law 'a sequence ends at the first term equal to the end', lists-of((1 .. 4).list, :n(80), :max(7)).grep(*.elems).list, -> @l { my $k = @l.first(* == 2, :k);
    alike((|@l, 2 ... 2).List, @l.head(($k // +@l) + 1).List) || !$k.defined && alike((|@l, 2 ... 2).List, (|@l, 2)) };
law 'sequences chain: the end of one starts the next', triples-of(@small, (0 .. 6).list, (0 .. 6).list), -> $a, $m, $n {
    alike(($a ... $a + $m ... $a + $m - $n).List, (|($a .. $a + $m), |($a + $m - $n ..^ $a + $m).reverse)) };

table 'sequence', ('1 ... 5', '5 ... 1', '1, 3 ... 10', '1, 2, 4 ... 100', '1 ... 5.5', '1, 2 ... 0', '1, 3 ... 2', '1 ... 0', '4, 2, 1 ... 1/8', '1, -2, 4 ... 64', '0, 0.1 ... 0.5', '1.5 ... 4',
    '10, 8 ... 1', '1, 1/2, 1/4 ... 1/32', '81, 27, 9 ... 1', '3, 3 ... 3', '1, 2, 3, 2, 1 ... 0', '1, "x", 5 ... 7', '1 ...^ 1', '1 ^... 1', '1 ^...^ 2', '"a" ... "e"', '"e" ... "a"', '"aa" ... "ad"',
    '1, 2, 4, 7 ... 20', '1e0, 2e0 ... 5e0', '-1, 1, -1 ... 1', '1, 0 ... 0', '2, 4 ... 4', '0, 5 ... 3', '1, 3, 9 ...^ 81', '1, 3, 9 ...^ 80'),
    -> $code { use MONKEY-SEE-NO-EVAL; EVAL("($code).head(12).List.raku") }, :format({ $_ });

done-laws;
