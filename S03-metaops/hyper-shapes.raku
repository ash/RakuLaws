# Laws behind roast/S03-metaops/hyper.t and zip.t: hyper operators on lists that hold lists and hashes, on empty and endless
# lists, on lists that end in *, and on pairs, Maps and typed arrays; and deepmap.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Every operator used here in its four directions, spelled both ways: %form{op}{direction} is the two spellings as functions.
my @ops  = '+' => &[+], '-' => &[-], '*' => &[*], '~' => &[~], 'R~' => -> $a, $b { $b ~ $a }, 'R-' => -> $a, $b { $b - $a };
my @ways = ('»«', '««', '«»', '»»').map(*.item).List;        # a « on the left lets the left side fit itself to the right one, a » on the right the right side
my %form = EVAL '%(' ~ @ops.map(-> $o { "'$o.key()' => " ~ '%(' ~ @ways.map(-> $w { my ($l, $r) = $w.comb; my ($al, $ar) = $w.trans('»' => '>', '«' => '<').comb.map(* x 2);
    "'$w' => (-> \$a, \$b \{ \$a $l$o.key()$r \$b \}, -> \$a, \$b \{ \$a $al$o.key()$ar \$b \})" }).join(', ') ~ ')' }).join(', ') ~ ')';

# What a hyper operator is, written out: lists element by element, hashes key by key, down to the single values.
sub hyper-of($a, $b, &op, $way) {
    return %(($a ~~ Associative ?? $a !! $b).keys.map(-> $k { $k => hyper-of($a ~~ Associative ?? $a{$k} !! $a, $b ~~ Associative ?? $b{$k} !! $b, &op, $way) })) if $a ~~ Associative || $b ~~ Associative;
    return op($a, $b) unless $a ~~ Positional || $b ~~ Positional;
    my ($p, $q) = ($a ~~ Positional ?? $a !! [$a]), ($b ~~ Positional ?? $b !! [$b]);
    my $n = $way eq '«»' ?? max(+$p, +$q) !! $way eq '««' ?? +$q !! +$p;
    [(^$n).map(-> $i { hyper-of($p[$i % $p], $q[$i % $q], &op, $way) })]
}
sub text($v) { $v ~~ Associative ?? '{' ~ $v.keys.sort.map({ "$_=" ~ text($v{$_}) }).join(' ') ~ '}' !! $v ~~ Positional ?? ($v ~~ Array ?? '[' !! '(') ~ $v.map({ text($_) }).join(' ') ~ ']' !! $v.raku }

# Two sides that go together: numbers with anything where that side may fit itself, else the same shape on both.
sub a-hash(@keys) { %(@keys.map({ $_ => rnd(10) })).item }
sub an-array($n) { [(^$n).map({ rnd(5) ?? rnd(10) !! [rnd(10), rnd(10)] })].item }
sub partner($v) { $v ~~ Associative ?? %($v.keys.map({ $_ => rnd(10) })).item !! $v ~~ Positional ?? [$v.map({ partner($_) })].item !! rnd(10) }
sub side($n) { [(^$n).map({ my $k = rnd(4); $k == 0 ?? a-hash(<a b c>.head(1 + rnd(3))) !! $k == 1 ?? an-array(1 + rnd(3)) !! rnd(10) })].item }
my @sides = (^240).map(-> $i { my $way = @ways[$i % 4]; my ($m, $n) = 1 + rnd(5), 1 + rnd(5); my $a = side($m);
    my $b = do given $way { when '»«' { partner($a) }; when '»»' { $i % 8 < 4 ?? partner($a) !! [(^$n).map({ rnd(10) })].item }; when '««' { $i % 8 < 4 ?? partner($a) !! [(^$n).map({ rnd(10) })].item }; default { [(^$n).map({ rnd(10) })].item } };
    ($a, $b) = ($b, $a) if $way eq '««' || $way eq '«»' && rnd(2);
    ($way, $a, $b, one-of(@ops)) }).List;
law 'a hyper operator goes down into lists and hashes on either side', @sides, -> $way, $a, $b, $o { my $want = hyper-of($a, $b, $o.value, $way);
    ('signs' => same-str(text(%form{$o.key}{$way}[0]($a, $b)), text($want)), 'ASCII' => same-str(text(%form{$o.key}{$way}[1]($a, $b)), text($want)), 'on Lists' => same-str(text(%form{$o.key}{$way}[0]($a.List, $b.List).Array), text($want)),
     'deep' => alike([|%form{$o.key}{$way}[0]($a, $b)], $want)) };
law 'where the sides are a list and a number in each other\'s places, both are brought up', pairs-of(small-ints(:max(9)), int-lists(:n(40)).grep(*.elems).List), -> $x, $l { my @l = $l.list; alike([|(([|@l], $x) «+» ($x, [|@l]))], [[@l.map(* + $x)], [@l.map(* + $x)]]) && alike([|((1, 2, [|@l]) »+» (5, 6, $x))], [6, 8, [@l.map(* + $x)]]) };

# Nothing, and no end.
my @some = (|int-lists(:n(40)).grep(*.elems), |<a b c>.map({ [$_, 'x'] })).map(*.item).List;
law 'a hyper operator with an empty list gives the empty list, or fails where no side may fit itself', pairs-of(@some, @ways), -> $l, $way { my &op = %form<~>{$way}[0];
    my $strict = $way eq '»«'; my @try = ($l.List, ()), ((), $l.List), (True, ()), ((), True);
    ('both empty' => alike(op((), ()).List, ()), 'one empty' => so(@try.map(-> ($a, $b) { if $strict { my $e = exception-of({ op($a, $b) }); $e ~~ X::HyperOp::NonDWIM && $e.left-elems == $a.elems && $e.right-elems == $b.elems } else { op($a, $b).List eqv () } }).all)) };
my @endless = ('0 xx *' => -> { 0 xx * }, '1 .. Inf' => -> { 1 .. Inf }, '1 .. *' => -> { 1 .. * }).List;
law 'an endless list fits itself to a finite one when its side may, and is refused otherwise', triples-of(@endless, int-lists(:n(40)).grep(*.elems).List, @ways), -> $e, $l, $way { my &op = %form<+>{$way}[0]; my $want = $l.kv.map(-> $i, $v { $v + $e.value.()[$i] }).List;
    sub refused(&code, $side) { my $x = exception-of(&code); $x ~~ X::HyperOp::Infinite && $x.side eq $side || Mismatch.new(got => $x, want => $side) }
    ('left' => $way eq '««' ?? alike(op($e.value.(), $l.List).List, $want) !! refused({ op($e.value.(), $l.List) }, 'left'), 'right' => $way eq '»»' ?? alike(op($l.List, $e.value.()).List, $want) !! refused({ op($l.List, $e.value.()) }, 'right'),
     'both' => refused({ op($e.value.(), $e.value.()) }, 'both')) };
law 'a list that ends in * goes on with its last element', (|((<A B C D E>, (1, 2, 3)), ((1, 2, 3), <A B C D E>), ((1, 2), (4, 5)), ((1, 2), (4, 5, 6)), (<a b c d>, ('x', 'z')), ((1, 2, 3), (10, 20, 30, 40, 50)), ((2, 10), (3, 4, 5))), |pairs-of(int-lists(:n(60), :max(5)).grep(*.elems).List, int-lists(:n(60), :max(5)).grep(*.elems).List)).List, -> $p, $q { my $pl := $p.List; my $ql := $q.List; my $sums = so (|$p, |$q).all ~~ Int;
    sub at($l, $i) { $l[min($i, $l.end)] }; sub times($a, $b) { my $s = 0; $s = $s + $a for ^$b.abs; $b < 0 ?? -$s !! $s }; sub joined($n) { (^$n).map({ (at($p, $_), at($q, $_)).join }).List }
    ('p »~» q*' => alike(($pl »~» (|$q, *)).List, joined(+$p)), 'p «~» q*' => +$p < +$q || alike(($pl «~» (|$q, *)).List, joined(+$p)), 'p* «~« q' => alike(((|$p, *) «~« $ql).List, joined(+$q)), 'p* «~» q' => +$q < +$p || alike(((|$p, *) «~» $ql).List, joined(+$q)),
     'p* «~» q*' => alike(((|$p, *) «~» (|$q, *)).List, joined(max(+$p, +$q))), 'p Z q*' => alike(($pl Z (|$q, *)).List, (^$p).map({ ($p[$_], at($q, $_)) }).List), 'p* Z q' => alike(((|$p, *) Z $ql).List, (^$q).map({ (at($p, $_), $q[$_]) }).List),
     'p Z~ q*' => alike(($pl Z~ (|$q, *)).List, joined(+$p)), 'p* Z+ q' => !$sums || alike(((|$p, *) Z+ $ql).List, (^$q).map({ at($p, $_) - -$q[$_] }).List),
     'p* Z q*' => alike(((|$p, *) Z (|$q, *)).head(9).List, (^9).map({ (at($p, $_), at($q, $_)) }).List), 'p* Z* q*' => !$sums || alike(((|$p, *) Z* (|$q, *)).head(9).List, (^9).map({ times(at($p, $_), at($q, $_)) }).List)) };

# deepmap: the same way down, with a function.
sub deep($v, &f) { $v ~~ Associative ?? %($v.map({ .key => deep(.value, &f) })) !! $v ~~ Positional ?? [$v.map({ deep($_, &f) })] !! f($v) }
my @trees = (^80).map({ side(1 + rnd(5)) }).List;
law 'deepmap applies a function to every single value, in the same shape', @trees, -> $t { same-str(text($t.deepmap(-*).Array), text(deep($t, -*))) && same-str(text($t.deepmap({ $_ ~ 'x' }).Array), text(deep($t, * ~ 'x'))) };
law 'deepmap hands over the containers: ++ and -- in it change the original', @trees, -> $t { my $up = text(deep($t, * + 1)); my $now = text($t); my @a = [$t, ].deepmap(*.self)[0].list;
    my $r1 = text(@a.deepmap(++*).Array); my $after1 = text(@a); my $r2 = text(@a.deepmap(*--).Array); ('++* gives the new' => same-str($r1, $up), 'and changes' => same-str($after1, $up), '*-- gives the old' => same-str($r2, $up), 'and changes back' => same-str(text(@a), $now)) };

# What else may be on the left.
law 'a hyper operator keeps the precedence of its operator', triples-of(@some.head(30), small-ints(:max(9)), small-ints(:max(9))), -> $l, $x, $y { my @a = (1 .. +$l); alike((@a »+« @a »*« @a), [@a.map({ $_ + $_ * $_ })]) && alike((@a »+» $x »*» $y), [@a.map(* + $x * $y)]) && alike((@a »*» $x »+» $y), [@a.map(* * $x + $y)]) };
law 'on a list of pairs it works on the values, and on a Map too, which stays a Map', pairs-of(int-lists(:n(40)), small-ints(:max(9))), -> $l, $x { my @p = $l.kv.map(-> $i, $v { "k$i" => $v }); my $pairs = @p.List; my $map = Map.new($pairs.list);
    ('pairs' => alike(($pairs >>~>> "foo"), @p.map({ .key => .value ~ 'foo' }).List) && ($pairs >>~>> "foo") ~~ List, 'pairs »+»' => alike(($pairs »+» $x).List, @p.map({ .key => .value + $x }).List), 'True' => alike(((:a, :b) >>~>> "foo"), (a => 'Truefoo', b => 'Truefoo')),
     'Map method' => alike($map>>.Str, Map.new(@p.map({ .key => .value.Str }))) && $map».Str.WHAT === Map) };
law 'on a typed array the result is an array of that type when the values fit, else a List', pairs-of(int-lists(:n(40)).grep(*.elems).List, (1 .. 9).list), -> $l, $x { my Int @a = $l.list; my Int @want = $l.map(* * $x); my $r = @a >>*>> $x; my $q = @a >>/>> 4;
    ('fits' => alike($r, @want) && $r.of === Int, 'does not fit' => alike($q, $l.map(* / 4).List)) };
law 'a hyper assignment to a list of variables assigns each one', (|(('apple', 'blueberry', 'cherry'),), |triples-of(words-domain(:n(40)), words-domain(:n(40)), words-domain(:n(40)))).List, -> $x, $y, $z { my ($a, $b, $c) = $x, $y, $z; my @r = ($a, $b, $c) »~=» ('p', 'q'); my @want = ($x, 'p').join, ($y, 'q').join, ($z, 'p').join; alike(@r, @want) && alike([$a, $b, $c], @want) };
law 'a hyper junction operator gives a junction for each pair', pairs-of(int-lists(:n(60)).grep(*.elems == 3).List, int-lists(:n(60)).grep(*.elems == 3).List), -> $p, $q { my @a = $p.list; my @b = $q.list; my $or := @a »|« @b; my $and := @a >>&<< @b;
    ?(@a »|« @b) && ?(@a >>|<< @b) && ?(@a »&« @b) && ?(@a >>&<< @b) && equal($or.elems, 3) && equal($and.elems, 3) && so((^3).map(-> $i { (so($or[$i] == 1) === (@a[$i] == 1 || @b[$i] == 1)) && (so($and[$i] == 1) === (@a[$i] == 1 && @b[$i] == 1)) }).all) };

done-laws;
