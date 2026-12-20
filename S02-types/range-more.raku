# Laws behind roast/S02-types/range.t, the parts range.raku leaves out: writing ranges out, ranges as single things,
# scaling, pick and roll, the adverbs of min and max, and ranges with ends that are not finite.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ends = (-12 .. 12).list;
my @letters = ('b' .. 'y').list;
my @flags = ((False, False), (True, False), (False, True), (True, True)).List;
# (from, to, excludes-min, excludes-max) with whole, broken, floating and text ends.
my @whole = (|(^120).map({ (one-of(@ends), one-of(@ends), |one-of(@flags)) }), (1, 5, False, False), (1, 1, False, False), (0, 9, False, True), (6, 6, True, False), (2, 1, False, False)).List;
my @other = (|(^60).map({ my $a = (rnd(81) - 40) / 8; ($a, $a + rnd(60) / 8, |one-of(@flags)) }).eager, |(^40).map({ my $a = (rnd(81) - 40) / 8e0; ($a, $a + rnd(60) / 8e0, |one-of(@flags)) }).eager, |(^40).map({ (one-of(@letters), one-of(@letters), |one-of(@flags)) }).eager,
    ('a', 'a', False, False), ('a', 'c', False, False), (3.5, 4.5, False, False), (1, 4.5, False, False), (-Inf, Inf, False, False)).List;
my @kinds = (|@whole, |@other).List;
sub range-of($a, $b, $xa, $xb) { Range.new($a, $b, :excludes-min($xa), :excludes-max($xb)) }
sub dots($xa, $xb) { ($xa ?? '^' !! '') ~ '..' ~ ($xb ?? '^' !! '') }
# The members of a range of Ints, and the elements of any range that steps by one, counted out by hand.
sub members($a, $b, $xa, $xb) { my @m; my $i = $xa ?? $a + 1 !! $a; while $xb ?? $i < $b !! $i <= $b { @m.push($i); $i = $i + 1 }; @m.List }
sub text-members($a, $b, $xa, $xb) { ('a' .. 'z').grep({ ($xa ?? $_ gt $a !! $_ ge $a) && ($xb ?? $_ lt $b !! $_ le $b) }).List }

# Writing.
law 'a range is written as its two ends and the dots between', @kinds, -> $a, $b, $xa, $xb { my $r = range-of($a, $b, $xa, $xb); my $text = $a === 0 && !$xa && $xb && $b ~~ Int ?? "^$b" !! $a.raku ~ dots($xa, $xb) ~ $b.raku;
    ('raku' => same-str($r.raku, $text), 'back' => alike(EVAL($text), $r), 'type' => EVAL($text).WHAT === Range && $r ~~ Range:D) };
law 'a range as a string is its elements with spaces between', (|@whole, |@other.grep({ .[0] ~~ Str })).List, -> $a, $b, $xa, $xb { my $r = range-of($a, $b, $xa, $xb); my @m = $a ~~ Str ?? text-members($a, $b, $xa, $xb) !! members($a, $b, $xa, $xb);
    same-str(~$r, @m.join(' ')) && same-str("$r", @m.join(' ')) && same-str($r.Str, @m.join(' ')) };
law 'a range from a value to itself is that one value', (|@ends, |@letters, 1.5, 2e0).List, -> $x { alike(($x .. $x).list.List, ($x,)) && same-str(~($x .. $x), ~$x) && equal(+($x .. $x), 1) };
law 'the reverse of a range, written out, reads back as the same elements', @whole, -> $a, $b, $xa, $xb { alike(EVAL(range-of($a, $b, $xa, $xb).reverse.raku).List, members($a, $b, $xa, $xb).reverse.List) };

# One thing, and many.
law 'a range held in a scalar is one element of an array', @kinds, -> $a, $b, $xa, $xb { my $r = range-of($a, $b, $xa, $xb); my @r = $r; equal(@r.elems, 1) && alike(@r[0], $r) && @r[0] ~~ Range && same-str(@r.raku, "[{$r.raku},]") };
law 'what a range is made from stays as it was', pairs-of(@ends, @ends), -> $p, $q { my sub text($a) { ~($a .. $q) }; my sub count($i) { my $n = 0; for $i .. $q -> $j { $n++ }; ($i, $n) }; my $v = $p; my $n = 0; for $v .. $q { $n++ };
    ('from a parameter' => same-str(text($p), members($p, $q, False, False).join(' ')), 'looped over' => alike(count($p), ($p, members($p, $q, False, False).elems)), 'variable' => $v == $p && $n == members($p, $q, False, False)) };
law 'the count of a range whose end is broken is the whole steps inside', (|pairs-of(@ends, (-60 .. 60).map(* / 8).List, :n(120)), (6, 6.1), (1, 3.3)).List, -> $a, $b {
    ('..' => equal(+($a .. $b), members($a, $b, False, False).elems), '..^' => equal(+($a ..^ $b), members($a, $b, False, True).elems), 'from broken' => equal(+($b .. $a), members($b, $a, False, False).elems), 'list' => alike(($a ..^ $b).list.List, members($a, $b, False, True))) };
law 'the type Range counts nothing',      (1,), -> $ { my $n; { CONTROL { when CX::Warn { .resume } }; $n = +Range }; same($n, 0) };
law 'the ends of a range are as they were given', @kinds, -> $a, $b, $xa, $xb { my $r = range-of($a, $b, $xa, $xb); same($r.min, $a) && same($r.max, $b) && alike($r.bounds, ($a, $b)) && $r.excludes-min === $xa && $r.excludes-max === $xb };
law 'a range from a digit string to an Int is a range of strings', (|((1, 9),), |pairs-of((0 .. 9).list, (0 .. 9).list, :n(60))).List, -> $a, $b { my @a = $a.Str .. $b; alike(@a.List, members($a, $b, False, False).map(~*).List) };
law 'a range of characters completes, whatever lies between them', (('A', 'a'), ("\0", '~'), ('!', '/'), ('0', 'z'), (' ', 'Z'), ("\x[1]", "\x[7f]")).List, -> $a, $b { alike(($a .. $b).list.List, ($a.ord .. $b.ord).map(*.chr).List) };
law 'a range of whole numbers with something in it is true', @whole.grep({ members(|$_).elems }).List, -> $a, $b, $xa, $xb { range-of($a, $b, $xa, $xb).Bool === True && ($a .. *).Bool === True && ('a' .. 'a').Bool === True && (1 ^.. 2).Bool === True && (1 ..^ 2).Bool === True };
law 'a range matches what lies between its ends, as a matcher for grep too', (|(((1, 3, False, False), (0, 1, 2, 3, 4, 5)),), |pairs-of(@whole, int-lists(:n(40)), :n(60))).List, -> $k, $l { my $r = range-of(|$k); my ($a, $b, $xa, $xb) = |$k; my @in = $l.grep({ ($xa ?? $_ > $a !! $_ >= $a) && ($xb ?? $_ < $b !! $_ <= $b) });
    alike($l.grep($r).List, @in.List) && alike((grep $r, $l.list).List, @in.List) && alike((grep $r, -15 .. 15).List, members($a, $b, $xa, $xb)) };

# Not to be changed.
law 'no method changes a range',          <push pop shift unshift append prepend>, -> $m { my $r = 1 .. 5; my $e = exception-of({ $r."$m"(42) }); ('throws' => $e ~~ X::Immutable, 'names the method' => $e.?method eq $m, 'typename' => $e.?typename eq 'Range', 'as it was' => alike($r, 1 .. 5)) };
law 'no end and no exclusion of a range can be assigned', (1,), -> $ { my $r = 1 .. 5;
    ('min' => throws-a({ $r.min = 2 }, X::Assignment::RO), 'max' => throws-a({ $r.max = 4 }, X::Assignment::RO), 'excludes-min' => throws-a({ $r.excludes-min = True }, X::Assignment::RO), 'excludes-max' => throws-a({ $r.excludes-max = True }, X::Assignment::RO), 'as it was' => alike($r, 1 .. 5)) };

# Subscripts.
law 'a starred subscript counts from the end, and before the start is out of range', (|(((1, 8, False, False), 1),), |pairs-of(@whole, (1 .. 30).list)).List, -> $k, $i { my $r = range-of(|$k); my @m = members(|$k); $i <= @m ?? same($r[*-$i], @m[@m - $i]) !! throws-a({ $r[*-$i] }, X::OutOfRange) };
law 'past the end of a range there is Nil, whatever its numbers are', triples-of((2, 2.1, 2e0, 3, 0.5).list, (0 .. 4).list, (0 .. 6).list), -> $a, $n, $i { my $empty = $a .. $a - 1; my $r = $a ..^ $a + $n; my int $one = $n + $i; my int $two = $n + $i + 3; my int $zero = 0;
    ('slice' => alike($empty[^2], (Nil, Nil)), 'one' => $r[$n + $i] === Nil, 'native index' => alike($empty[$i == 0 ?? 1 !! $one, $two], (Nil, Nil)) && $r[$one] === Nil && alike($r[$one, $two], (Nil, Nil))) };

# Moving and scaling.
law 'adding, taking away, scaling and dividing move both ends and keep what is excluded', pairs-of((|@whole, (1, 10, False, True), (1, 10, True, False), (1, 10, True, True)).List, (1 .. 6).list), -> $k, $n { my ($a, $b, $xa, $xb) = |$k; my $r = range-of(|$k);
    ('r + n' => alike($r + $n, range-of($a + $n, $b + $n, $xa, $xb)), 'n + r' => alike($n + $r, range-of($a + $n, $b + $n, $xa, $xb)), 'r - n' => alike($r - $n, range-of($a - $n, $b - $n, $xa, $xb)),
     'r * n' => alike($r * $n, range-of($a * $n, $b * $n, $xa, $xb)), 'n * r' => alike($n * $r, range-of($a * $n, $b * $n, $xa, $xb)), 'r / n' => alike($r / $n, range-of($a / $n, $b / $n, $xa, $xb)),
     'gist' => same-str(($r / $n).gist, ($a / $n).raku ~ dots($xa, $xb) ~ ($b / $n).raku) && same-str(($r * $n).gist, range-of($a * $n, $b * $n, $xa, $xb).raku)) };
law 'a range moved and halved lists the halves from its first one', pairs-of((1 .. 12).list, (0 .. 9).list), -> $n, $k { alike((eager (^$n + $k) / 2).List, members($k / 2, ($n + $k) / 2, False, True)) && alike((eager (^10 + 5) / 2).List, (2.5, 3.5, 4.5, 5.5, 6.5)) };

# Smallest and largest, with adverbs.
my @sorts = (|pairs-of(@ends, (0 .. 15).list, :n(80)), (2, 4), (1, Inf)).List;
law 'min and max with :k, :kv and :p give the place too', @sorts, -> $a, $n { my $r = $a .. $a + $n; my $b = $a + $n;
    ('min :k' => same($r.min(:k), 0) && same(min($r, :k), 0), 'min :kv' => alike($r.min(:kv), (0, $a)) && alike(min($r, :kv), (0, $a)), 'min :p' => alike($r.min(:p), Pair.new(0, $a)) && alike(min($r, :p), Pair.new(0, $a)),
     'max :k' => same($r.max(:k), $n) && same(max($r, :k), $n), 'max :kv' => alike($r.max(:kv), ($n, $b)) && alike(max($r, :kv), ($n, $b)), 'max :p' => alike($r.max(:p), Pair.new($n, $b)) && alike(max($r, :p), Pair.new($n, $b))) };
law 'min and max with an adverb switched off are min and max', @sorts, -> $a, $n { my $r = $a .. $a + $n; my $b = $a + $n;
    ('min' => so(($r.min(:!k), $r.min(:!kv), $r.min(:!p), min($r, :!k), min($r, :!kv), min($r, :!p)).all === $a), 'max' => so(($r.max(:!k), $r.max(:!kv), $r.max(:!p), max($r, :!k), max($r, :!kv), max($r, :!p)).all === $b)) };
law 'minmax is the two ends, and for Ints the first and last member', @kinds.grep({ !(.[2] || .[3]) || .[0] ~~ Int && members(|$_).elems }).List, -> $a, $b, $xa, $xb { alike(range-of($a, $b, $xa, $xb).minmax, $xa || $xb ?? (members($a, $b, $xa, $xb)[0], members($a, $b, $xa, $xb)[*-1]) !! ($a, $b)) };
law 'minmax with an excluded end that has no neighbour dies', ((0, Inf, False, True), (1.5, 3, True, False), (1, 2.5, False, True), (1e0, 2e0, True, True)).List, -> $a, $b, $xa, $xb { throws-a({ range-of($a, $b, $xa, $xb).minmax }) };
law 'int-bounds: a broken end from a whole start is rounded down', pairs-of(@ends, (0 .. 12).list), -> $a, $n { alike(($a .. $a + $n + 0.5).int-bounds, ($a, $a + $n)) && alike((0 .. 5.5).int-bounds, (0, 5)) };
law 'int-bounds of a range with an end that is infinite or NaN throws', ((NaN, NaN), (NaN, 1), (1, NaN), (NaN, Inf), (NaN, -Inf), (-Inf, -Inf), (-Inf, 1), (1, -Inf), (-Inf, NaN), (-Inf, Inf), (Inf, Inf), (Inf, 1), (1, Inf), (Inf, NaN)).List, -> $a, $b { throws-a({ ($a .. $b).int-bounds }) };

# Ends that are not finite.
law 'every real is in -Inf .. Inf and in * .. *', (|finite-reals(:n(30)), 42, .2, -2, -.2).List, -> $x { my $inf = -Inf .. Inf; my $star = * .. *; ?($x ~~ $inf) && ?($x ~~ $star) && ?($x ~~ (* .. *)) };
law '* .. * goes from -Inf to Inf and cannot be counted', (1,), -> $ { my $r = * .. *; my $e = exception-of({ $r.elems }); same($r.min, -Inf) && same($r.max, Inf) && $e ~~ X::Cannot::Lazy && $e.action eq '.elems' };
law 'a range that starts at NaN or -Inf stays there', (1050, 2000).List, -> $n { my sub at($r) { my $i = 0; my $v; for $r.list { if $i++ == $n { $v = $_; last } }; $v }; same(at(NaN .. NaN), NaN) && same(at(-Inf .. 0), -Inf) && same((-Inf .. 0).map(* + 0)[$n], -Inf) };
law 'counting ranges with infinite ends', (|@ends).List, -> $n { ('to -Inf' => equal(+($n .. -Inf), 0), 'from Inf' => equal((Inf .. $n).elems, 0), 'one infinity' => +(-Inf .. -Inf) == Inf && +(Inf .. Inf) == Inf, 'backwards' => equal(+(5 .. 2).reverse, 0)) };
law 'Inf .. Inf and Inf .. NaN hold nothing to take', (1 .. 6).list, -> $n { alike((Inf .. Inf)[^$n].List, (Nil xx $n).List) && alike((Inf .. NaN)[^$n].List, (Nil xx $n).List) };
law 'a Complex matches a range as its real part does, when it has no imaginary part', pairs-of((|@whole, (1, 10, False, False), (40, 50, False, False), (10e0, 50e0, False, False), (-1, 10, False, False)).List, (0, 42, 3, -7, 10).List, :n(40)), -> $k, $x { my $r = range-of(|$k);
    ('real' => ($x + 0i ~~ $r) === ($x ~~ $r), 'nearly real' => (Complex.new($x, 1e-16) ~~ $r) === ($x ~~ $r), 'not real' => ($x + 1i ~~ $r) === False && (i ~~ $r) === False) };
law 'a Complex off the real line matches no range, of text or of huge numbers either', (i, 3+1i, 42-2i).List, -> $z { ($z ~~ 'a' .. 'z') === False && ($z ~~ 'a' .. Inf) === False && ($z ~~ -2e300.Int .. 2e300.Int) === False && ($z ~~ -Inf .. Inf) === False };

# By chance: these hold whatever is drawn.
my @drawn = (|(^40).map({ my $a = rnd(200) - 100; ($a, $a + 25 + rnd(80), Int) }).eager, (1, 100, Int), |(^12).map({ (@letters[rnd(5)], @letters[18 + rnd(6)], Str) }).eager, ('b', 'y', Str)).List;
law 'pick from a range: different elements of it, as many as asked', @drawn, -> $a, $b, $T { my $r = $a .. $b; my @all = $r.list; my $one = $r.pick; my $few = $r.pick(1); my @two = $r.pick(2); my @text = $r.pick('10'); my @sub = pick('10', $r<>); my @whole = $r.pick(*); my @sub-whole = pick(*, $r<>); my @over = $r.pick(@all + 5);
    ('one' => $one.WHAT === $T && $one ~~ $r, 'one in a Seq' => $few.WHAT === Seq && $few.List[0] ~~ $r, 'two' => @two == 2 && @two[0] !eqv @two[1], 'count as text' => @text == 10 && @sub == 10, 'members' => so((|@two, |@text, |@sub).map({ .WHAT === $T && @all.grep(* eqv $_).elems == 1 || $_ ~~ $r }).all),
     'different' => @text.unique == 10 && @sub.unique == 10, 'all' => alike(@whole.sort.List, @all.List) && alike(@sub-whole.sort.List, @all.List), 'no more than there are' => @over == @all, 'type' => so(@whole.map({ .WHAT === $T }).all)) };
law 'roll from a range: elements of it, as many as asked', @drawn, -> $a, $b, $T { my $r = $a .. $b; my $one = $r.roll; my $few = $r.roll(1); my @two = $r.roll(2); my @many = $r.roll(100); my @sub = roll(100, $r<>); my @text = $r.roll('10'); my @sub-text = roll('10', $r<>); my @star = $r.roll(*)[^10];
    ('one' => $one.WHAT === $T && $one ~~ $r, 'one in a Seq' => $few.WHAT === Seq && $few.List[0] ~~ $r, 'counts' => @two == 2 && @many == 100 && @sub == 100 && @star == 10, 'count as text' => @text == 10 && @sub-text == 10, 'members' => so((|@two, |@many, |@sub, |@text, |@star).map({ .WHAT === $T && $_ ~~ $r }).all)) };
law 'pick and roll from a range too long to list', (64, 125, 200).List, -> $bits { my $r = 1 +< $bits .. 1 +< ($bits + 1) - 1; my @p = $r.pick(42); my @x = (($r.roll) xx *).head(10); my @y = $r.roll(42);
    my &inside = { so(.map({ $_ ~~ Int && $_ ~~ $r }).all) };
    ('pick' => @p == 42 && inside(@p), 'all different' => @p.unique == 42, 'roll over and over' => @x == 10 && inside(@x), 'roll' => @y == 42 && inside(@y)) };
law 'roll(*) from a range too long to list goes on for ever', (64, 125, 200).List, -> $bits { my $r = 1 +< $bits .. 1 +< ($bits + 1) - 1; my @p = $r.roll(*).head(10); equal(@p.elems, 10) && so(@p.map({ $_ ~~ $r }).all) };
law 'rand from a range is inside it, and never at an end that is excluded', (|(^40).map({ my $a = (rnd(80) - 40) / 4; ($a, $a + (1 + rnd(20)) / 4, |one-of(@flags)) }), (0, 10, False, True), (1, 10, False, False), (0.1, 0.3, True, False)).List, -> $a, $b, $xa, $xb { my $r = range-of($a, $b, $xa, $xb);
    so((^40).map({ my $x = $r.rand; ($xa ?? $x > $a !! $x >= $a) && ($xb ?? $x < $b !! $x <= $b) }).all) };
law 'rand between two ends that are almost the same still leaves out the excluded', @flags.grep(*.any).List, -> $xa, $xb { my $r = range-of(1, 1 + 10e-15, $xa, $xb); so((^2000).map({ my $x = $r.rand; !($xa && $x == 1) && !($xb && $x == 1 + 10e-15) }).all) };

done-laws;
