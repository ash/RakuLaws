# Laws behind roast/S03-operators/repeat.t and misc.t (concatenation)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @s = strings(:n(80));
my @n = (0 .. 9).list;
my @x = flat ints(:n(40)), rats(:n(40)), 'a', 'bc', '';

# ~
law 'concatenation is associative',         triples-of(@s, @s, @s), -> $a, $b, $c { same-str(($a ~ $b) ~ $c, $a ~ ($b ~ $c)) };
law 'the empty string is the identity',     @s, -> $a { same-str($a ~ '', $a) && same-str('' ~ $a, $a) };
law 'lengths add',                          pairs-of(@s.grep({ $_ !~~ /<:M>/ }), @s.grep({ $_ !~~ /^<:M>/ })), -> $a, $b { equal(($a ~ $b).chars, $a.chars + $b.chars) && equal(($a ~ $b).codes, $a.codes + $b.codes) };
law 'a ~ b starts with a and ends with b',  pairs-of(@s, @s), -> $a, $b { my $c = $a ~ $b; $c.starts-with($a) && $c.ends-with($b) && same-str($c.substr($a.chars), $b) };
law '~ stringifies both sides',             pairs-of(@x, @x), -> $a, $b { my $c = $a ~ $b; $c ~~ Str && same-str($c, $a.Str ~ $b.Str) };
law 'prefix ~ is .Str',                     @x, -> $a { same(~$a, $a.Str) };
law '[~] and join agree with ~',            lists-of(@s, :n(80), :max(5)), -> @l { my $r = ''; $r = $r ~ $_ for @l; same-str(([~] @l), $r) && same-str(@l.join, $r) };

# x
law '(s x n).chars == s.chars * n',         pairs-of(@s, @n), -> $s, $n { equal(($s x $n).chars, $s.chars * $n) };
law 's x 0 is empty, s x 1 is s',           @s, -> $s { same($s x 0, '') && same($s x 1, $s) && same($s x 2, $s ~ $s) };
law 's x (m + n) eq (s x m) ~ (s x n)',     triples-of(@s, @n, @n), -> $s, $m, $n { same-str($s x ($m + $n), ($s x $m) ~ ($s x $n)) };
law '(s x m) x n eq s x (m * n)',           triples-of(@s, @n, @n), -> $s, $m, $n { same-str(($s x $m) x $n, $s x ($m * $n)) };
law '(a ~ b) x n interleaves',              triples-of(@s, @s, @n), -> $a, $b, $n { same-str(($a ~ $b) x $n, (($a, $b) xx $n).flat.join) };
law 'a negative count gives the empty string', pairs-of(@s, (-5 .. -1).list), -> $s, $n { same($s x $n, '') };
law 'the count is truncated to an Int, and may be a string', pairs-of(@s, @n), -> $s, $n { same-str($s x ($n + 0.7), $s x $n) && same-str($s x "$n", $s x $n) && same-str($s x $n.Num, $s x $n) };
law 'x stringifies its left side',          pairs-of(@x, @n), -> $a, $n { same-str($a x $n, $a.Str x $n) && ($a x $n) ~~ Str };
law 's x n is the join of s xx n',          pairs-of(@s, @n), -> $s, $n { same-str($s x $n, ($s xx $n).join) };

# xx
law '(v xx n) has n elements, each of them v', pairs-of(@x, @n), -> $v, $n { my @l = $v xx $n; equal(+@l, $n) && so @l.all === $v };
law 'v xx n is empty for n <= 0',           pairs-of(@x, (-4 .. 0).list), -> $v, $n { equal(($v xx $n).elems, 0) };
law '(v xx m) followed by (v xx n) is v xx (m + n)', triples-of(@x, @n, @n), -> $v, $m, $n { alike((|($v xx $m), |($v xx $n)).List, ($v xx ($m + $n)).List) };
law 'a list xx n repeats the list as n items; flat gives elems * n', pairs-of(int-lists(:n(40)), @n), -> @l, $n { my @r = @l.List xx $n;
    equal(+@r, $n) && equal((|@l xx $n).elems, @l * $n) && alike((|@l xx $n).List, (flat (^$n).map({ @l.list })).List) };
law 'the left side of xx is evaluated each time', @n, -> $n { my $k = 0; my @l = $k++ xx $n; my @fresh = [] xx $n; @fresh[0].push(1) if $n;
    alike(@l, [^$n]) && equal($k, $n) && equal(@fresh.grep(*.elems).elems, $n ?? 1 !! 0) };
law 'v xx * goes on for ever',              pairs-of(@x, @n), -> $v, $n { my @l = ($v xx *)[^$n]; equal(+@l, $n) && so @l.all === $v };
law 'x= assigns',                            pairs-of(@s, @n), -> $s, $n { my $p = $s; $p x= $n; same($p, $s x $n) };

done-laws;
