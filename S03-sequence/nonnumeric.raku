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

done-laws;
