# Laws behind roast/S04-statements/for.t, for_with_only_one_item.t, label.t, last.t, loop.t, redo.t, repeat.t, while.t, sink.t and once.t:
# k items at a time from any kind of list, changing what is looped over, labels traced through nested loops, and the value of each kind of loop.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @counts = (0 .. 12).list;
my @ints   = small-ints(:max(9));
my @lists  = int-lists;

# ---- several items at a time ----

# A for with k parameters, plain and with the last one given a default, each adding the items of one turn to a list.
my %by = (1 .. 5).map(-> $k { my @p = (1 .. $k).map({ "\$p$_" }); $k => (('', '= 7', '?').map(-> $end { EVAL "my \$f = sub (Mu \\src, \@got) \{ for src -> {@p.join(', ')}{$end} \{ \@got.push: ({@p.join(', ')},) \} \}; \$f" })).List });
my %sources = array => { [1 .. $_] }, range => { 1 .. $_ }, list => { (1 .. $_).List }, seq => { (1 .. $_).map(* + 0) }, gathered => { my $n = $_; gather { take $_ for 1 .. $n } }, lazy => { (1 .. $_).lazy };
law 'for with k parameters takes the items k at a time from any kind of list, runs the full turns, and dies on one that is not full', triples-of(%sources.keys.sort.List, (1 .. 5).list, @counts, :n(390)), -> $from, $k, $n { my @got; my $died = exception-of({ %by{$k}[0](%sources{$from}($n), @got); 1 }).defined;
    ('turns' => alike(@got, [(1 .. $n div $k).map(-> $t { (1 .. $k).map({ ($t - 1) * $k + $_ }).List })]), 'dies' => $died === !($n %% $k)) };
law 'the last parameter may have a default or be optional: it stands in for a missing item', triples-of(%sources.keys.grep(* ne 'gathered').sort.List, (2 .. 5).list, @counts, :n(300)).grep({ ($_[2] % $_[1]) == 0 || ($_[2] % $_[1]) == $_[1] - 1 }).List, -> $from, $k, $n { my (@seven, @any); %by{$k}[1](%sources{$from}($n), @seven); %by{$k}[2](%sources{$from}($n), @any);
    my @want = (1 .. $n).rotor($k, :partial).map({ $_ == $k ?? .List !! (|$_, 7) }); ('default' => alike(@seven, @want), 'optional' => alike([@any.map({ .map({ $_ // 7 }).List })], @want)) };
law 'an optional last parameter at the end of a gather is undefined too', (1, 3, 5).list, -> $n { my @got; for (gather { take $_ for 1 .. $n }) -> $x, $y? { @got.push: ($x, $y // 7) }; @got.elems == ($n + 1) div 2 && @got[* - 1] eqv ($n, 7) };
law 'for over a zip: the parts in parentheses, or all in a row', lists-of((^9).List, :n(60)), -> $l { my @a = $l.list; my @b = @a.map(* + 1); my (@apart, @row, @five); for zip(@a, @b) -> ($x, $y) { @apart.push: ($x, $y) }; for flat @a Z @b -> $x, $y { @row.push: ($x, $y) }; for flat @a Z @a Z @b Z @a Z @b -> $p, $q, $r, $s, $t { @five.push: $p * $q * $r * $s * $t }
    my @want = @a.keys.map({ (@a[$_], @a[$_] + 1) }); ('apart' => alike(@apart, @want), 'in a row' => alike(@row, @want), 'five' => alike(@five, [@a.map({ $_ ** 3 * ($_ + 1) ** 2 })])) };
law 'for over a range without end, or a huge one, starts at once and stops at last', (1 .. 9).list, -> $n { my ($a, $b, $c) = 0 xx 3; for 1 .. 10 ** 18 { $a++; last if $a == $n }; for 1 .. Inf { $b++; last if $b == $n }; for 1 .. * -> $x, $y { $c = $y; last if $x >= $n }; equal($a, $n) && equal($b, $n) && equal($c, $n + ($n % 2 ?? 1 !! 2)) };

# ---- changing what is looped over ----

law 'a parameter marked is rw, <-> and $_ are the elements themselves', lists-of(@ints, :n(60)).grep(*.elems %% 2).List, -> $l { my @want = $l.map(* + 1); my %h = $l.kv.map(-> $i, $v { "k$i" => $v }); my (@a, @b, @c, @d); @a = $l.list; @b = $l.list; @c = $l.list; @d = $l.list;
    for @a <-> $x, $y { $x++; $y++ }; for @b.kv -> $i, $v is rw { $v++ }; for @c.values -> $v is rw { $v++ }; $_++ for @d; for %h.kv -> $k, $v is rw { $v++ }
    ('<-> two' => alike(@a, @want), '.kv' => alike(@b, @want), '.values' => alike(@c, @want), '$_' => alike(@d, @want), 'hash .kv' => alike(%h, %($l.kv.map(-> $i, $v { "k$i" => $v + 1 })))) };
law 'for over variables changes the variables, also over just one', triples-of(@ints, @ints, @ints, :n(60)), -> $x, $y, $z { my ($a, $b, $c) = $x, $y, $z; for ($a, $b, $c) { $_++ }; my $first = ($a, $b, $c).List.map(*.self).List; for ($a, $b, $c) -> $v is rw { $v++ }; my $d = $x; for ($d,) -> $v is rw { $v++ }; for ($d) -> $v is rw { $v++ }; for $d -> $v is rw { $v++ }; for $d <-> $v { $v++ }; $_++ for $d;
    ('three' => alike(($a, $b, $c), ($x + 2, $y + 2, $z + 2)), 'one' => equal($d, $x + 5)) };
my class Item { has $.key is rw }
law 'for gives the object itself: its attributes can be set through the topic', lists-of((1, 2, Any), :n(60)), -> $l { my @o = $l.map({ Item.new(key => $_) }); my $i = 0; for @o { .key //= ++$i + 10 }; my $k = 0; my @want = $l.map({ $_ // ++$k + 10 }); my @got = @o.map(*.key); .key = 5 for @o; my @five = @o.map(*.key); $_.key = 6 for @o;
    ('//=' => alike(@got, @want), '.key =' => alike(@five, [5 xx $l]), '$_.key =' => so(@o.map(*.key).all == 6) || !@o) };
law 'a slurpy that is raw holds the variables of the caller, for a for too', pairs-of(@ints, @ints, :n(40)), -> $x, $y { my sub one(*@v is raw) { @v[0]++; @v[1]++ }; my sub two(*@v is raw) { for @v { $_++ } }; my sub three(*@v is raw) { for @v -> $e is rw { $e++ } }; my sub four(*@v is raw) { for @v -> $e { $e++ } }; my ($a, $b) = $x, $y; my @seen;
    for &one, &two, &three { $_($a, $b); @seen.push: ($a - $x, $b - $y) }; alike(@seen, [(1, 1), (2, 2), (3, 3)]) && throws-a({ four($a, $b) }) };
law 'the topic of a for over values that cannot change is read-only', (^8, (1, 2), 1 .. 2, <a b>, (3,)).list, -> $src { my $c = 0; ('.=' => throws-a({ for $src.list { .=fmt('%03s'); $c++ } }), '=' => throws-a({ for $src.list { $_ = 1; $c++ } }), 'nothing ran' => equal($c, 0)) };
law 'a for over an array that grows in its body visits what was added', @lists.grep(*.elems).head(60).List, -> $l { my @a = $l.list; my $turns = 0; for @a -> $n { $turns++; @a.push: $n if $turns % 2 && @a < 40 }
    my @b = $l.list; my $i = 0; while $i < @b { $i++; @b.push(@b[$i - 1]) if $i % 2 && @b < 40 }; equal($turns, @b.elems) && alike(@a, @b) };

# ---- what the items are ----

law 'for flattens nothing by itself: arrays are items, flat takes them apart, an itemized one is one item', pairs-of(@lists, @lists, :n(60)), -> $l, $m { my @a = $l.list; my @b = $m.list; my (@whole, @flat, $one, $cap); for @a, @b { @whole.push: .^name }; for (1 .. 3, 4 .. 6) { @whole.push: .^name }; for flat @a.List, 1 .. 3 { @flat.push: $_ }; my $array = @a; $one++ for $array; my $capture = \(@a); $cap++ for $capture;
    ('items' => alike(@whole, [<Array Array Range Range>.map(*.Str)]), 'flat' => alike(@flat, [|@a, 1, 2, 3]), 'in a scalar' => equal($one, 1), 'a Capture' => equal($cap, 1)) };
law 'an anonymous sub can be called in the body of a for', @counts, -> $n { alike([(for ^$n { (sub ($s) { $s + 1 })($_) })], [1 .. $n]) && alike([(for 5 { (sub { 'hai' })() })], ['hai']) };
law 'a for in a sub that calls itself runs in full at every level', pairs-of((0 .. 4).list, (1 .. 3).list), -> $depth, $width { my $t = ''; my sub f($l) { return if $l <= 0; $t ~= $l; for 1 .. $width { f($l - 1); $t ~= '.' } }; f($depth); my $want = ''; $want = $_ ~ ($want ~ '.') x $width for 1 .. $depth;
    my $u = ''; my $c = 0; my sub r($x) { my $h = $c++; r($x - 1) if $x; for 1 { $u ~= $h } }; r($depth); same-str($t, $want) && same-str($u, (0 .. $depth).reverse.join) };

# ---- last, next and redo ----

law 'last may stand after &&, after and, in a sub, and before anything else in the body', pairs-of((1 .. 9).list, (1 .. 12).list, :n(108)), -> $n, $k { my ($a, $b, $c, $d, $e, $f) = 0 xx 6; my sub mylast { last }; for 1 .. $n { $a = $_; $_ == $k && last }; for 1 .. $n { $b = $_; $_ == $k and last }; for 1 .. $n { $c = $_; mylast() if $_ == $k }; DONE: for 1 .. $n { last DONE; $d++ }; OUT: for 1 .. $n { for 1 .. $n { last OUT }; $e++ }; for 1 .. $n { last; $f++ }
    ('&&' => equal($a, min($n, $k)), 'and' => equal($b, min($n, $k)), 'in a sub' => equal($c, min($n, $k)), 'first' => equal($d + $f, 0), 'out of two' => equal($e, 0)) };
law 'a loop that last ends leaves its counter where it was', pairs-of((1 .. 12).list, (0 .. 9).list, :n(120)), -> $n, $k { my $i = 0; loop ($i = 0; $i < $n; $i++) { last if $i == $k }; my $j = 0; loop (;;) { $j++; last if $j > $k }; my $m = 0; loop { last if ++$m == $n }; my $s = 'none'; loop (my $a = 1, my $b = 2; $a < $n; $a++, $b++) { $s = "$a $b" }
    ('three parts' => equal($i, min($n, $k)), 'empty parts' => equal($j, $k + 1), 'bare' => equal($m, $n), 'two variables' => same-str($s, $n > 1 ?? "{$n - 1} $n" !! 'none')) };
law 'redo in any repeat runs the body again without asking the condition', (1 .. 12).list, -> $n { my ($a, $b, $c, $d) = 0 xx 4; my $asked = 0; my sub no { $asked++; False }; repeat { $a++; redo if $a < $n } while no(); repeat { $b++; redo if $b < $n } until !no(); repeat while no() { $c++; redo if $c < $n }; repeat until !no() { $d++; redo if $d < $n }
    alike(($a, $b, $c, $d), ($n, $n, $n, $n)) && equal($asked, 4) };
law 'redo in a while goes on with the variables as they are: the sums of the sums', (0 .. 12).list, -> $n { my ($sum, $j, $i) = 0, 0; while do { $i = $j; $j++ <= $n } { $sum += $i; $i -= 1; redo if $i > 0 }; equal($sum, (0 .. $n).map({ (0 .. $_).sum }).sum) };

# Loops of each kind, one in another, each adding its letter and running its body once; the innermost says redo to one of them the first time.
my %open = for => 'for 1', while => 'while $V++ < 1', until => 'until $V++ >= 1', loop => 'loop (; $V++ < 1;)';
my @nests = (^30).map({ my $depth = 2 + rnd(3); ((^$depth).map({ one-of(<for while until loop>) }).eager.List, rnd($depth)).eager.List.item }).List;
law 'redo with a label runs the body of that loop again, whatever kinds of loops are between', @nests, -> $t { my ($kinds, $to) = $t.list; my @l = <A B C D>.head($kinds.elems); my $code = "redo @l[$to] unless \$i++;"; $code = "@l[$_]: {%open{$kinds[$_]}.subst('$V', '$v' ~ $_)} \{ \$t ~= '@l[$_]'; {$_ < $kinds.end ?? "\$v{$_ + 1} = 0; " !! ''}$code \};" for $kinds.keys.reverse;
    same-str(EVAL("my (\$t, \$i) = '', 0; my ({(^4).map({ "\$v$_" }).join(', ')}) = 0 xx 4; $code \$t"), @l.join ~ @l.skip($to).join) };
my @forever = 'while True', 'until False', 'loop', 'for 1 .. *', 'repeat while True';
my @left = EVAL 'my @r; ' ~ (@forever X @forever).kv.map(-> $i, $t { "\@r.push: do \{ my \$n = 0; my \@got = (L$i: $t[0] \{ \$n++; $t[1] \{ \$n++; last L$i \}; \$n = 100 \}).head(9); (\$n, \@got.grep(*.defined).elems) \};" }).join("\n") ~ ' @r';
law 'last with a label ends that loop from a loop of any kind inside it, also when the value is wanted', (^@left).List, -> $i { alike(@left[$i], (2, 0)) };
law 'a while with a label, redone once and then left', (1,), -> $ { my ($t, $x, $y) = '', 0, 0; A: while $x++ < 2 { $t ~= "A$x"; B: while $y++ < 2 { $t ~= "B$y"; redo A if $y++ == 1; last A } }; same-str($t, 'A1B1A1A2') };
law 'next with a label leaves the inner loop and goes on with the outer, with any block', pairs-of((2 .. 4).list, (2 .. 4).list), -> $p, $q { my @all = (^10).grep({ $_ % $p && $_ % $q }); my (@a, @b, @c, @d);
    @ = (MEOW0: for ^10 { eager MOO0: for 'a' .. 'c' -> $n { next MEOW0 if $_ %% $p; next MOO0 if $_ %% $q; @a.push: "$_$n" } }); @ = (MEOW1: for ^10 -> $_ --> List { eager MOO1: for 'a' .. 'c' -> $n --> Array { next MEOW1 if $_ %% $p; next MOO1 if $_ %% $q; @b.push: "$_$n" } });
    @ = (MEOW2: for ^10 -> $, $x --> Array { next MEOW2 if $x %% $p; @c.push: $x }); FOO: for ^10 -> $_ --> Array { next FOO if $_ %% $p; @d.push: $_ }
    my @want = @all.map({ |("{$_}a", "{$_}b", "{$_}c") }); ('two loops' => alike(@a, @want), 'with types' => alike(@b, @want), 'two parameters' => alike(@c, [(1, 3 ... 9).grep(* % $p)]), 'one loop' => alike(@d, [(^10).grep(* % $p)])) };

# ---- the value of a loop ----

law 'the value of while, until and loop is the list of the values of the body, undefined ones too, and UNDO fires for those', pairs-of(@counts, (1, 'x', Nil, Any, Failure).list, :n(65)), -> $n, $v { my $u = 0; my sub val($i) { $v === 1 ?? $i !! $v === Failure ?? Failure.new !! $v };
    my ($x, $y) = 0, 0; my @w := (while ++$x <= $n { UNDO ++$u; val($x) }).List; my @u := (until ++$y > $n { UNDO ++$u; val($y) }).List; my @l := (loop (my $z = 1; $z <= $n; ++$z) { UNDO ++$u; val(+$z) }).List; my @i := (loop (my int $k = 1; $k <= $n; $k++) { val(+$k) }).List;
    my $ok = -> @g { @g.elems == $n && so((^$n).map({ $v === 1 ?? @g[$_] === $_ + 1 !! $v === Failure ?? @g[$_] ~~ Failure !! @g[$_] === $v }).all) || !$n }; my $r = ('while' => $ok(@w), 'until' => $ok(@u), 'loop' => $ok(@l), 'native counter' => $ok(@i), 'UNDO' => equal($u, $v.defined ?? 0 !! 3 * $n)); if $v === Failure { .so for |@w, |@u, |@l, |@i }; $r };
law 'a statement with if inside while or until is a grep', @counts, -> $n { $_ = 0; my @w = (+$_ if $_ %% 2 while ++$_ < $n); $_ = 0; my @u = (+$_ if $_ %% 2 until ++$_ >= $n); my @want = (1 ..^ $n).grep(* %% 2); ('while' => alike(@w, @want), 'until' => alike(@u, @want)) };
law 'next leaves nothing in the value of a for', triples-of(@counts, @counts, (1,)), -> $n, $k, $unused { alike((for ^$n { $n + 41; next if $_ == $k; $_ }).List, (^$n).grep(* != $k).List) };
law 'a lazy for runs a body only for the values asked for', (0 .. 10).list, -> $k { my $loops = 0; my @v = lazy for ^10 { $loops++; $_ }; my $before = $loops; my @got = @v[^$k]; ('before' => equal($before, 0), 'values' => alike(@got, [^$k]), 'loops' => equal($loops, $k)) };
law 'a for whose value nobody wants runs everything in it: a map, an operator, the loop of a sub', @counts, -> $n { my @r = gather for 1 .. 1 { ^$n .map: *.take }; my $a; $a Z+= 2 for ^$n; my $b; for ^$n { $b Z+= 2 }; my $seen = 0; my sub foo { loop (my $i = 0; $i < $n; $i++) { ++$seen } }; for 42 { foo }; my sub bad { fail 'x' };
    ('map' => alike(@r, [^$n]), 'Z+= after it' => !$n || $a.sum == 2 * $n, 'Z+= in it' => !$n || $b.sum == 2 * $n, 'loop in a sub' => equal($seen, $n), 'a Failure is thrown' => throws-a({ for ^1 { bad }; Nil }) && throws-a({ bad for ^1; Nil })) };
law 'each once of a block runs at the first call only, in its place among the rest', pairs-of((1 .. 4).list, (1 .. 5).list), -> $rounds, $calls { my @got; for ^$rounds { my $sub = { my $str = 'o'; once { $str ~= 'I' }; $str ~= '-'; once { $str ~= 'i' }; ":$str" }; @got.push: [(^$calls).map({ $sub() })] }; alike(@got, [[':oI-i', |(':o-' xx $calls - 1)] xx $rounds]) };

done-laws;
