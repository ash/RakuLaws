# Laws behind roast/S03-sequence/arity0.t, arity-2-or-more.t and limit-arity-2-or-more.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @a = flat (-30 .. 30), ints(:n(40)), small-rats(:n(40));
my @d = flat (1 .. 12), (-12 .. -1), 0.5, -0.25;
my @k = (0 .. 12).list;
my @small = (-12 .. 12).list;

# A generator of one argument: each term from the one before.
law 'a, * + d ... * is the arithmetic sequence', triples-of(@a, @d, @k), -> $a, $d, $k { equal(($a, * + $d ... *)[$k], $a + $k * $d) && equal(($a, { $_ + $d } ... *)[$k], $a + $k * $d) && equal(($a, -> $x { $x + $d } ... *)[$k], $a + $k * $d) };
law 'a, * * r ... * is the geometric sequence', triples-of((1, 2, 3, -1, 1/2, 7), (2, 3, -2, 1/2, 10), @k), -> $a, $r, $k { equal(($a, * * $r ... *)[$k], $a * $r ** $k) };
law 'the k-th term is the generator applied k times', triples-of(@small, (* + 3, * * 2, -*, { $_ * $_ - 1 }, { $_ div 2 }, *.abs), (0 .. 6).list), -> $a, &f, $k { my $x = $a; $x = f($x) for ^$k; same(($a, &f ... *)[$k], $x) };
law 'a generator with an end stops when the end is hit', triples-of(@small, (1 .. 6).list, @k), -> $a, $d, $k { alike(($a, * + $d ... $a + $k * $d).List, (0 .. $k).map({ $a + $_ * $d }).List)
    && alike(($a, * + $d ...^ $a + $k * $d).List, (0 ..^ $k).map({ $a + $_ * $d }).List) };
law 'an end that is a condition stops at the first term that meets it', triples-of(@small, (1 .. 6).list, (0 .. 40).list), -> $a, $d, $n { my $limit = $a + $n; my @s = $a, * + $d ... * > $limit; my @x = $a, * + $d ...^ * > $limit;
    @s[*-1] > $limit && so all(@s.head(@s - 1).map(* <= $limit)) && alike(@x.List, @s.head(@s - 1).List) && equal(+@s, $n div $d + 2) };
law 'a condition block, a Whatever condition and a value work as ends', pairs-of(@small, (1 .. 20).list), -> $a, $n { my $want = ($a .. $a + $n).List;
    alike(($a, * + 1 ... { $_ >= $a + $n }).List, $want) && alike(($a, * + 1 ... * >= $a + $n).List, $want) && alike(($a, * + 1 ... $a + $n).List, $want) };

# A generator of no arguments.
law 'a generator of no arguments gives term after term', pairs-of(@a, (1 .. 12).list), -> $a, $k { my $n = 0; my @s = ({ $n++ } ... *)[^$k]; alike(@s.List, (^$k).List) && alike(({ $a } ... *)[^3].List, ($a, $a, $a)) && equal($n, $k) };
law 'a generator of no arguments stops at its end', (1 .. 12).list, -> $k { my $n = 0; my $m = 0; alike(({ $n++ } ... $k).List, (0 .. $k).List) && alike(({ $m++ } ...^ $k).List, (0 ..^ $k).List) };
law 'terms before a generator of no arguments are kept', triples-of(@a, @a, @k), -> $a, $b, $k { my $n = 0; my @s = ($a, $b, { $n += 2 } ... *)[^($k + 2)]; alike(@s.List, ($a, $b, |(1 .. $k).map(* * 2))) };

# Generators of two and more arguments: each term from the last few.
law 'a, b, * + * ... * obeys the recurrence', triples-of(@a, @a, (2 .. 14).list), -> $a, $b, $k { my @s = ($a, $b, * + * ... *)[0 .. $k];
    same(@s[0], $a) && same(@s[1], $b) && so all((2 .. $k).map({ @s[$_] == @s[$_ - 1] + @s[$_ - 2] })) };
law 'the Fibonacci numbers: three ways to write the generator', (0 .. 40).list, -> $k { my @f = 0, 1; @f.push: @f[*-1] + @f[*-2] for ^$k;
    equal((0, 1, * + * ... *)[$k], @f[$k]) && equal((0, 1, { $^a + $^b } ... *)[$k], @f[$k]) && equal((0, 1, -> $a, $b { $a + $b } ... *)[$k], @f[$k]) };
law 'a generator of three arguments takes the last three', triples-of(@small, @small, (3 .. 12).list), -> $a, $b, $k { my @s = ($a, $b, $a, { $^x + $^y - $^z } ... *)[0 .. $k];
    so all((3 .. $k).map({ @s[$_] == @s[$_ - 3] + @s[$_ - 2] - @s[$_ - 1] })) };
law 'a slurpy generator sees every term so far', (1 .. 12).list, -> $k { alike((1, -> *@all { @all.sum + 1 } ... *)[^$k].List, (^$k).map({ 2 ** $_ }).List) && alike((0, -> *@all { +@all } ... *)[^$k].List, (0, |(1 ..^ $k)).head($k).List) };
law 'a generator of two arguments with fewer starting terms fails', @small, -> $a { !defined(try { ($a, { $^x + $^y } ... *)[3] }) };
law 'a two-argument generator with an end',  pairs-of((1 .. 5).list, (1 .. 5).list), -> $a, $b { my @s = $a, $b, * + * ... * > 200; my @x = $a, $b, * + * ...^ * > 200;
    @s[*-1] > 200 && @s[*-2] <= 200 && alike(@x.List, @s.head(@s - 1).List) && so all((2 ..^ @s).map({ @s[$_] == @s[$_ - 1] + @s[$_ - 2] })) };

# An end that takes two or more arguments looks at the last terms.
law 'an end of two arguments is given the last two terms', pairs-of((1 .. 5).list, (20 .. 400).list), -> $a, $limit { my @s = $a, $a, * + * ... { $^p + $^q > $limit }; my @x = $a, $a, * + * ...^ { $^p + $^q > $limit };
    @s[*-1] + @s[*-2] > $limit && so all((1 ..^ @s - 1).map({ @s[$_] + @s[$_ - 1] <= $limit })) && alike(@x.List, @s.head(@s - 1).List) };
law 'an end of three arguments is given the last three', pairs-of((1 .. 5).list, (1 .. 6).list), -> $a, $d { my @s = $a, * + $d ... -> $p, $q, $r { $r - $p == 2 * $d && $r >= $a + 6 * $d };
    equal(@s[*-1], $a + 6 * $d) && equal(+@s, 7) };
law 'an end of two arguments: stop when the terms stop changing', (2 .. 500).list, -> $n { my @s = $n, { ($_ + 1) div 2 } ... { $^p == $^q }; @s[*-1] == 1 && @s[*-2] == 1 && so all((1 ..^ @s).map({ @s[$_] == (@s[$_ - 1] + 1) div 2 })) };

done-laws;
