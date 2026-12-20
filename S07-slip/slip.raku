# Laws behind roast/S07-slip/slip.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(80));
my @three = triples-of(@lists, @lists, @lists, :n(150));

# A Slip in a list becomes its elements. The model is a loop that pushes them one by one.
sub joined(**@parts) { my @v; for @parts -> $p { @v.push($_) for $p.list }; @v.List }

law 'a Slip disappears into the list around it, however it is made', @three, -> $a, $b, $c { my $want = joined(0, $a, 1, $b, $c, 2);
    ('|'       => alike((0, |$a, 1, |$b, |$c, 2).List, $want),
     'slip()'  => alike((0, slip($a.list), 1, slip($b.list), slip($c.list), 2).List, $want),
     'Slip()'  => alike((0, Slip($a), 1, Slip($b), Slip($c), 2).List, $want),
     '.Slip'   => alike((0, $a.Slip, 1, $b.Slip, $c.Slip, 2).List, $want)) };
law 'in an array, in arguments and in push as well', @three, -> $a, $b, $c { my sub all(**@x) { @x.List }; my @p; @p.push(0, |$a); @p.push($b.Slip); my $want = joined($a, $b, $c);
    ('[ ]' => alike([|$a, |$b, |$c].List, $want), 'call' => alike(all(|$a, |$b, |$c), $want), 'push' => alike(@p.List, joined(0, $a, $b)), '[,]' => alike([|$a, |$b].List, joined($a, $b))) };
law 'Empty is the Slip with nothing in it', @lists, -> $l { ('around' => alike((Empty, |$l, Empty).List, $l.List), 'one' => alike((Empty, 1).List, (1,)), 'is' => Empty ~~ Slip && Empty.elems == 0, 'slip()' => slip() === Empty) };
law 'a Slip is a List of the same elements', @lists, -> $l { my $s = $l.Slip;
    ('type' => $s ~~ Slip && $s ~~ List, 'List' => alike($s.List, $l.List), 'elems' => equal($s.elems, $l.elems), 'index' => so((^$l.elems).map({ $s[$_] === $l[$_] }).all), 'sum' => equal($s.sum, $l.sum)) };
law 'only one level is slipped', @three, -> $a, $b, $c { my $r = (1, |($a.List, $b.List), 2).List;
    ('elems' => equal($r.elems, 4), 'inner' => alike($r[1], $a.List) && alike($r[2], $b.List)) };
law 'slip inside slip goes all the way', @three, -> $a, $b, $c { alike((|(|$a, |$b), |(|$c,)).List, joined($a, $b, $c)) };
law 'a map whose block slips gives a flat list', @lists, -> $l { my $want = do { my @v; for $l.list { @v.push($_); @v.push(-$_) }; @v.List };
    ('slip()' => alike($l.map({ slip($_, -$_) }).List, $want), '|' => alike($l.map({ |($_, -$_) }).List, $want), 'Empty' => alike($l.map({ $_ > 0 ?? $_ !! Empty }).List, $l.grep(* > 0).List)) };
law 'a slip in gather and in a for loop', @lists, -> $l { my @f = do for $l.list { slip($_, $_) }; alike(@f.List, $l.map({ |($_, $_) }).List) && equal(@f.elems, 2 * $l.elems) };
law 'assigning a Slip to an array gives its elements; in a scalar it stays one thing', @lists, -> $l { my @a = $l.Slip; my $s = $l.Slip;
    ('array' => alike(@a.List, $l.List), 'scalar' => $s ~~ Slip && equal($s.elems, $l.elems)) };
law 'slip as a list operator takes the whole list after it', @lists, -> $l { my @x = 1, slip $l.List, 4; my @y = 1, slip $l.List;
    ('a list and more: one level' => equal(@x.elems, 3) && alike(@x[1], $l.List) && @x[2] == 4, 'one list: its elements' => alike(@y.List, joined(1, $l)), 'flat' => alike((1, slip flat ($l.List, 4)).List, joined(1, $l, 4))) };
law 'a Slip of an array does not follow the array', @lists, -> $l { my @a = $l.list; my $s := @a.Slip; @a.push(99); alike($s.List, $l.List) };
law '.raku of a Slip calls slip', @lists.grep(*.elems).List, -> $l { $l.Slip.raku.starts-with('slip(') && slip($l.list).raku.starts-with('slip(') };
law 'Slips of the same elements are eqv, whatever they were made from', @lists, -> $l { my @v = $l.list; my $x = (|@v.map(* + 0),).Slip;
    ('of Seqs' => ?($l.map(* + 0).Slip eqv $l.map(* + 0).Slip), 'of an Array and of a List' => ?($l.Slip eqv $x)) };
law 'a lazy list can be slipped', pairs-of((0 .. 5).list, (0 .. 300).list, :n(80)), -> $k, $i { my $head = (^$k).map(-*).List;
    ('.Slip' => equal((|$head, (1 .. *).Slip)[$k + $i], $i + 1), 'Slip()' => equal((|$head, Slip(1 .. *))[$k + $i], $i + 1),
     'slip' => equal((|$head, slip 1 .. *)[$k + $i], $i + 1), '|' => equal((|$head, |(1 .. *))[$k + $i], $i + 1)) };
law 'a slip far into a lazy list', [100000], -> $i { equal((0, |([\+] 1 .. *))[$i], $i * ($i + 1) div 2) };
law 'a named argument can be slipped from a hash, a positional from a list', pairs-of(@lists, words-domain(:n(20)), :n(80)), -> $l, $w { my sub f(*@p, *%n) { (@p.List, %n.Map) }; my %h = $w => 1;
    alike(f(|$l, |%h), ($l.List, %h.Map)) };

law 'a Slip in a scalar is one element of [ ], and so is its .raku read back', (|@lists.grep(*.elems).head(30).List, <a b c>, (1,), ('x', 2, 3.5)).List, -> $l { use MONKEY-SEE-NO-EVAL; my $s = slip(|$l.map({ $_ })); my $back = [$s.raku.EVAL]; my $plain = [$s];
    ('read back' => alike($back, $plain), 'one element' => equal($plain.elems, 1), 'the Slip' => $plain[0] ~~ Slip && alike($plain[0].List, $l.List)) };

law 'the text of a list with a slip in the middle, at the left and at the right', (|('|(2,3)', 'slip(2,3)', 'Slip(2,3)', '(2,3).Slip', 'slip flat (2,3)').map({ ($_, '(1 2 3 4)', '(2 3 4)', '(1 2 3)').item }).List, ('slip (2,3)', '(1 (2 3) 4)', '((2 3) 4)', '(1 2 3)')), -> $slip, $middle, $left, $right { use MONKEY-SEE-NO-EVAL;
    ('middle' => same-str(EVAL("(1, $slip, 4)").gist, $middle), 'left' => same-str(EVAL("($slip, 4)").gist, $left), 'right' => same-str(EVAL("(1, $slip)").gist, $right)) };
law 'a long lazy list behind a value, slipped in every way, at any index', (7, 100000), -> $i { my $want = $i * ($i + 1) div 2; my \a = 0, ([\+] 1 .. *).Slip; my \b = 0, Slip([\+] 1 .. *); my \c = 0, slip [\+] 1 .. *; my \d = 0, |[\+] 1 .. *;
    ('.Slip' => equal(a[$i], $want), 'Slip()' => equal(b[$i], $want), 'slip' => equal(c[$i], $want), '|' => equal(d[$i], $want)) };

done-laws;
