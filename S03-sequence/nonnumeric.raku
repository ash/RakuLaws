# Laws behind roast/S03-sequence/nonnumeric.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @letters = ('a' .. 'z').list;
my @idx = (0 .. 25).list;
my @ii = pairs-of(@idx, @idx);

law 'a sequence of letters goes from one to the other, up or down', @ii, -> $p, $q { my ($a, $b) = @letters[$p], @letters[$q];
    alike(($a ... $b).List, ($p <= $q ?? @letters[$p .. $q] !! @letters[$q .. $p].reverse).List) && equal(($a ... $b).elems, ($p - $q).abs + 1) };
law 'upwards it is the Range of the letters', @ii.grep(-> ($p, $q) { $p <= $q }).list, -> $p, $q { my ($a, $b) = @letters[$p], @letters[$q]; alike(($a ... $b).List, ($a .. $b).List) };
law 'a ... b is the reverse of b ... a',     @ii, -> $p, $q { my ($a, $b) = @letters[$p], @letters[$q]; alike(($a ... $b).List, ($b ... $a).reverse.List) };
law 'the excluded ends drop a letter',       @ii, -> $p, $q { my ($a, $b) = @letters[$p], @letters[$q]; my @full = $a ... $b;
    alike(($a ...^ $b).List, @full.head(@full - 1).List) && alike(($a ^... $b).List, @full.skip.List) };
law 'capital letters, digits and other characters step by code point', pairs-of((0x21 .. 0x7e).list, (0 .. 12).list), -> $c, $n { my $end = min($c + $n, 0x7e);
    alike(($c.chr ... $end.chr).List, ($c .. $end).map(*.chr).List) };
law 'a sequence of words of one length steps like the Range', triples-of(@letters.head(5), @letters.head(5), (0 .. 6).list), -> $x, $y, $n { my $a = "$x$y" ~ 'a'; my $b = "$x$y" ~ @letters[$n];
    alike(($a ... $b).List, ($a .. $b).List) && equal(($a ... $b).elems, $n + 1) };
law 'a generator works on strings',          pairs-of(words-domain(:n(40)), (0 .. 6).list), -> $w, $k { same-str(($w, * ~ 'x' ... *)[$k], $w ~ 'x' x $k) && same-str(($w, *.succ ... *)[$k], ($w, { .succ } ... *)[$k])
    && alike(($w, * ~ $w ... *)[^3].List, ($w, $w x 2, $w x 3)) };
law 'a string generator with a condition as its end', pairs-of(('a', 'ab', 'x', 'Zz'), (1 .. 8).list), -> $w, $k { my @s = $w, * ~ '!' ... *.chars >= $w.chars + $k; equal(+@s, $k + 1) && same-str(@s[*-1], $w ~ '!' x $k) };
law 'sequences of other things: the generator decides', (1 .. 8).list, -> $k { alike(((1,), { (|$_, .elems + 1) } ... *)[$k - 1], (1 .. $k).List) && alike((True, !* ... *)[^$k].List, (^$k).map(* %% 2).List)
    && alike(([], { [|$_, 0] } ... *.elems == $k).map(*.elems).List, (0 .. $k).List) };
law 'explicit string terms followed by an end', @ii.grep(-> ($p, $q) { $p + 2 <= $q }).list, -> $p, $q { my ($a, $b, $c) = @letters[$p], @letters[$p + 1], @letters[$q]; alike(($a, $b ... $c).List, @letters[$p .. $q].List) };

table 'string sequence', ('"a" ... "e"', '"e" ... "a"', '"aa" ... "ad"', '"A" ... "E"', '"a" ... "A"', '"y" ... "ab"', '"zz" ... "ab"', '"a", "c" ... "g"', '"α" ... "ε"', '"1" ... "5"', '"09" ... "12"',
    '"a" ... "a"', '"az" ... "bc"', '"Z" ... "a"', '"a" ...^ "a"', '"a".."c" ... "e"', '<a b> ... "d"', '"☀" ... "☃"', '"I" ... "IV"', '"aa" ... "c"'),
    -> $code { use MONKEY-SEE-NO-EVAL; EVAL("($code).head(12).List.raku") }, :format({ $_ });

# Longer strings. Between two of one length every position has its own run, the first position the slowest.
sub run-of($x, $y) { my ($p, $q) = $x.ord, $y.ord; ($p <= $q ?? ($p .. $q) !! ($q .. $p).reverse).map(*.chr).List }
sub product($a, $b) { my @r = '',; for $a.comb Z $b.comb -> ($x, $y) { my @run = run-of($x, $y); @r = @r.map(-> $head { |@run.map({ $head ~ $_ }).List }).List }; @r.List }
my %alphabets = 'capitals' => ('A' .. 'H').List, 'letters' => ('a' .. 'h').List, 'digits' => ('0' .. '7').List, 'balls' => ('❶' .. '➓').List, 'Greek' => ('α' .. 'θ').List;
my @pairs = (^160).map({ my $n = 2 + rnd(2); my $k = one-of(%alphabets.keys.sort.List); my @c = %alphabets{$k}.list; (($n == 3 ?? @c[0] !! '') ~ (^2).map({ one-of(@c) }).join, ($n == 3 ?? @c[rnd(2)] !! '') ~ (^2).map({ one-of(@c) }).join).item }).List;
law 'between two strings of one length every position has its own run', @pairs, -> $a, $b { my $want = product($a, $b); alike(($a ... $b).List, $want) && same(($a ... $b).tail, $b) };
law 'excluding the end of such a sequence', @pairs, -> $a, $b { my $want = product($a, $b); alike(($a ...^ $b).List, $want.head(@$want - 1).List) };
law 'so digits with leading zeros count in their base', (0o1, 0o7, 0o17, 0o77, 0o377, 0o777), -> $n { my $z = '000'; my $e = $n.fmt('%03o'); alike(($z ... $e).List, (0 .. $n).map(*.fmt('%03o')).List) && alike(($e ... $z).List, (0 .. $n).reverse.map(*.fmt('%03o')).List) };
my @capitals = ('A' .. 'Z').List;
my @two = (@capitals X~ @capitals).List;
my @counted = (|@capitals, |@two).List;                                    # what succ gives from 'A' on
law 'from a letter to two letters: by succ, up to the end or to the last one that does not pass it', pairs-of((0, 1, 2, 12, 24, 25), (0 .. 675).grep({ $_ % 45 == 0 || $_ > 673 || $_ < 3 }).List), -> $from, $k { my $end = @two[$k]; my @from = @counted.skip($from); my $stop = @from.first({ $_ eq $end || $_ gt $end }, :k); my $want = @from.head($stop + (@from[$stop] eq $end)).List;
    @from[0] gt $end || alike((@from[0] ... $end).head(800).List, $want) && same(('A' ... 'ZZ').elems, 702) && alike(('A' ...^ 'ZZ').head(800).List, @counted.head(701).List) };
law 'down to AA the pairs go to the very end; a shorter end is never reached and dies', (0 .. 675).grep({ $_ % 97 == 0 || $_ == 675 }).List, -> $k { same((@two[$k] ... 'AA').tail, 'AA') && ($k < 26 || throws-a({ my @all = @two[$k] ... 'A'; @all.elems }, X::AdHoc)) };
law 'from a letter down towards two letters: stops before it would pass them', (1 .. 25).list, -> $k { alike((@capitals[$k] ... 'AA').List, @capitals[1 .. $k].reverse.List) };
law 'given letters may turn: the last two say where to go', pairs-of((0 .. 24).list, (0 .. 24).list), -> $p, $q { $q >= $p || alike((@capitals[$p], @capitals[$p + 1] ... @capitals[$q]).List, (@capitals[$p], @capitals[$p + 1], |@capitals[$q .. $p].reverse)) };
law 'with * as the end letters go on by succ', (0 .. 20).list, -> $k { my $a = @letters[$k]; my @want = $a,; @want.push: @want.tail.succ while @want < 10; alike(($a ... *)[^10], @want.List) && alike(($a, $a.succ ... *)[^10], @want.List) && alike((($a, $a.succ, $a.succ.succ) ... *)[^10], @want.List) && same(($a ... *).is-lazy, True) && same(($a ... 'z').is-lazy, False) };
law 'characters of any script step by code point', (|((0x3B1, 0, 24), (0x2600, 0, 21), (0x2581, 0, 7), (0x2E, 0, 2)), |triples-of((0x2600, 0x3B1, 0x2581, 0x410, 0x3041, 0x2E), (0 .. 20).list, (0 .. 20).list)).List, -> $base, $p, $q { my ($a, $b) = ($base + $p).chr, ($base + $q).chr; my $want = run-of($a, $b); alike(($a ... $b).List, $want) && alike(($a ...^ $b).List, $want.head(@$want - 1).List) };

done-laws;
