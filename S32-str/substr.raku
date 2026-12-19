# Laws behind roast/S32-str/substr.t, substr-rw.t and substr-eq.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @s = strings;
# A string, a start within it, and a length (which may run past the end).
my @cut = (^400).map({ my $x = one-of(@s); my $i = rnd($x.chars + 1); ($x, $i, rnd($x.chars + 3)) }).list;
my @at  = @cut.map({ ($_[0], $_[1]) }).list;

law 'the two sides of a cut make the string', @at, -> $x, $i { same-str($x.substr(0, $i) ~ $x.substr($i), $x) };
law 'three pieces make the string',          @cut, -> $x, $i, $n {
    same-str($x.substr(0, $i) ~ $x.substr($i, $n) ~ $x.substr(($i + $n) min $x.chars), $x) };
law 'substr has the length asked for, or what is left', @cut, -> $x, $i, $n {
    equal($x.substr($i, $n).chars, $n min ($x.chars - $i)) };
law 'substr is those characters of comb',    @cut, -> $x, $i, $n {
    same-str($x.substr($i, $n), $x.comb[$i ..^ (($i + $n) min $x.chars)].join) };
law 'substr without a length goes to the end', @at, -> $x, $i {
    ('chars' => same-str($x.substr($i), $x.substr($i, $x.chars)), 'Inf' => same-str($x.substr($i), $x.substr($i, Inf)),
     'whatever' => same-str($x.substr($i), $x.substr($i, *))) };
law 'substr(0) and substr(0, chars) are the string', @s, -> $x {
    ('one' => same-str($x.substr(0), $x), 'two' => same-str($x.substr(0, $x.chars), $x), 'none' => same-str($x.substr, $x)) };
law 'a length of zero gives the empty string', @at, -> $x, $i { same-str($x.substr($i, 0), '') };
law 'substr at the end is empty, not a failure', @s, -> $x { same-str($x.substr($x.chars), '') };
law 'a substr of a substr is a substr',      @cut, -> $x, $i, $n { my $j = rnd($n + 1); my $m = rnd($n + 1);
    same-str($x.substr($i, $n).substr($j min ($x.chars - $i), $m), $x.substr(($i + $j) min $x.chars, $m min (($n - $j) max 0))) };
law 'the sub agrees with the method',        @cut, -> $x, $i, $n {
    ('two' => same-str(substr($x, $i, $n), $x.substr($i, $n)), 'one' => same-str(substr($x, $i), $x.substr($i))) };
law 'a start counted from the end',          @at, -> $x, $i { my $k = $x.chars - $i;
    ('start' => same-str($x.substr(*-$k), $x.substr($i)), 'both' => same-str($x.substr(0, *-$k), $x.substr(0, $i))) };
law 'a Range picks the same as start and length', @cut, -> $x, $i, $n {
    ('..' => same-str($x.substr($i .. ($i + $n - 1)), $x.substr($i, $n)), '..^' => same-str($x.substr($i ..^ ($i + $n)), $x.substr($i, $n)),
     'sub' => same-str(substr($x, $i ..^ ($i + $n)), $x.substr($i, $n))) };
law 'start and length may be any Real or a numeric string', @cut, -> $x, $i, $n {
    ('rat' => same-str($x.substr($i + 0.5, $n + 0.9), $x.substr($i, $n)), 'num' => same-str($x.substr($i.Num, $n.Num), $x.substr($i, $n)),
     'str' => same-str($x.substr(~$i, ~$n), $x.substr($i, $n))) };
law 'a start past the end is a Failure of X::OutOfRange', @cut, -> $x, $i, $n { my $r = $x.substr($x.chars + 1 + $n);
    my $ok = $r ~~ Failure && $r.exception ~~ X::OutOfRange; $r.so; $ok };
law 'a negative start is a Failure of X::OutOfRange', @cut, -> $x, $i, $n { my $r = $x.substr(-1 - $i);
    my $ok = $r ~~ Failure && $r.exception ~~ X::OutOfRange; $r.so; $ok };
law 'substr leaves its invocant alone',      @cut, -> $x, $i, $n { my $y = $x; $y.substr($i, $n); same-str($y, $x) };
law 'substr of a number is substr of its string', pairs-of(ints(:n(60)), (0 .. 3)), -> $v, $i {
    (~$v).chars < $i || same-str($v.substr($i, 2), (~$v).substr($i, 2)) };

# substr-rw
my @r = flat '', 'x', 'XYZ', 'long replacement', 'é';
my @cut-r = @cut.map({ (|$_, one-of(@r)) }).list;
law 'reading substr-rw is substr',           @cut, -> $x, $i, $n { my $y = $x;
    ('method' => same-str($y.substr-rw($i, $n), $x.substr($i, $n)), 'sub' => same-str(substr-rw($y, $i, $n), $x.substr($i, $n)),
     'one' => same-str($y.substr-rw($i), $x.substr($i))) };
law 'assigning to substr-rw replaces that part', @cut-r, -> $x, $i, $n, $r { my $y = $x; $y.substr-rw($i, $n) = $r;
    same-str($y, $x.substr(0, $i) ~ $r ~ $x.substr(($i + $n) min $x.chars)) };
law 'assigning to the sub form does the same', @cut-r, -> $x, $i, $n, $r { my $y = $x; my $z = $x;
    substr-rw($y, $i, $n) = $r; $z.substr-rw($i, $n) = $r; same-str($y, $z) };
law 'assigning what was there changes nothing', @cut, -> $x, $i, $n { my $y = $x; $y.substr-rw($i, $n) = $x.substr($i, $n);
    same-str($y, $x) };
law 'substr-rw without a length replaces to the end', @cut-r, -> $x, $i, $n, $r { my $y = $x; $y.substr-rw($i) = $r;
    same-str($y, $x.substr(0, $i) ~ $r) };
law 'a length of zero inserts',              @cut-r, -> $x, $i, $n, $r { my $y = $x; $y.substr-rw($i, 0) = $r;
    ('value' => same-str($y, $x.substr(0, $i) ~ $r ~ $x.substr($i)), 'chars' => equal($y.chars, $x.chars + $r.chars)) };
law 'a bound substr-rw writes through to the string', @cut-r, -> $x, $i, $n, $r { my $y = $x; my $ref := $y.substr-rw($i, $n);
    $ref = $r; same-str($y, $x.substr(0, $i) ~ $r ~ $x.substr(($i + $n) min $x.chars)) };
law 'a Range and a start from the end work in substr-rw', @cut-r, -> $x, $i, $n, $r { my $y = $x; my $z = $x; my $k = $x.chars - $i;
    $y.substr-rw($i ..^ ($i + $n)) = $r; $z.substr-rw(*-$k, $n) = $r;
    my $want = $x.substr(0, $i) ~ $r ~ $x.substr(($i + $n) min $x.chars);
    ('range' => same-str($y, $want), 'from the end' => same-str($z, $want)) };
law 'assigning a number puts its string there', pairs-of(@at, ints(:n(40))), -> ($x, $i), $v { my $y = $x; $y.substr-rw($i, 1) = $v;
    same-str($y, $x.substr(0, $i) ~ $v ~ $x.substr(($i + 1) min $x.chars)) };

# substr-eq
my @needles = flat '', 'a', 'A', 'ab', ' ', 'é', 'zz', @s.head(30);
law 'substr-eq is eq on the substr of that length', pairs-of(@at, @needles), -> ($x, $i), $t {
    alike($x.substr-eq($t, $i), $x.substr($i, $t.chars) eq $t) };
law 'a string has its own substrings where they are', @cut, -> $x, $i, $n { $x.substr-eq($x.substr($i, $n), $i) === True };
law 'substr-eq without a position is starts-with', pairs-of(@s, @needles), -> $x, $t {
    alike($x.substr-eq($t), $x.starts-with($t)) && alike($x.substr-eq($t), $x.substr-eq($t, 0)) };
law 'the empty string is everywhere',        @at, -> $x, $i { $x.substr-eq('', $i) === True };
law 'substr-eq with :i is substr-eq of the folded strings', pairs-of(@at.grep({ $_[0] ~~ /^ <[\x20..\x7e]>* $/ }), @needles.grep({ $_ ~~ /^ <[\x20..\x7e]>* $/ })), -> ($x, $i), $t {
    ('i' => alike($x.substr-eq($t, $i, :i), $x.lc.substr-eq($t.lc, $i)), 'ignorecase' => alike($x.substr-eq($t, $i, :ignorecase), $x.lc.substr-eq($t.lc, $i)),
     'off' => alike($x.substr-eq($t, $i, :!i), $x.substr-eq($t, $i))) };
law 'with :i a string matches itself in any case', @cut, -> $x, $i, $n { my $t = $x.substr($i, $n);
    $t.uc.chars != $t.chars || $t.lc.chars != $t.chars || $x.uc.chars != $x.chars
        || ($x.substr-eq($t.uc, $i, :i) && $x.substr-eq($t.lc, $i, :i)) };
law 'a negative position is a Failure of X::OutOfRange', @at, -> $x, $i { my $r = $x.substr-eq('a', -1 - $i);
    my $ok = $r ~~ Failure && $r.exception ~~ X::OutOfRange; $r.so; $ok };
law 'substr-eq of a number looks at its string', pairs-of(ints(:n(60)).grep(* >= 0), (0 .. 9)), -> $v, $d {
    alike($v.substr-eq($d), (~$v).starts-with(~$d)) };

table 'substr',     triples-of(('', 'a', 'abc', 'héllo', 'x𝄞y'), (-1 .. 6), (-1 .. 6), :n(150)), -> $x, $i, $n { $x.substr($i, $n) };
table 'substr one', pairs-of(('', 'a', 'abc', 'héllo', 'x𝄞y'), (-2 .. 7), :n(60)), -> $x, $i { $x.substr($i) };

done-laws;
