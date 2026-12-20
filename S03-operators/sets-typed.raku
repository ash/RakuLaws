# Laws behind roast/S03-operators/set_addition.t, set_difference.t, set_elem.t, set_equality.t, set_intersection.t, set_multiply.t, set_proper_subset.t, set_subset.t, set_symmetric_difference.t and set_union.t:
# the set operators on every mix of Set, Bag, Mix, their Hash kinds, hashes, lists and single things: which weights, and which type.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# An operand is made from pairs of a key and a weight. Beside it goes what it should count for:
# its level (0 for a Set and for anything that is not yet one of these, 1 for a Bag, 2 for a Mix), whether it can change, and its weights.
class Operand { has $.kind; has $.value; has Int $.level; has Bool $.mutable; has $.w;
    # a new one every time for a Mix, as an operator must not, but might, change it
    method fresh { $!kind.starts-with('Mix') ?? $!w.map({ .key => .value })."$!kind"() !! $!value }
    method raku { "$!kind {$!value.raku}" } }
my %level = Set => 0, SetHash => 0, Bag => 1, BagHash => 1, Mix => 2, MixHash => 2;
my @typed = <Set SetHash Bag BagHash Mix MixHash>;
my @loose = <words pairs held hash objects>;
my @kinds = (|@typed, |@loose, 'thing');
my @things = 42, 666, 'x', 0, '', 2.5;
my @keys = 'a', 'b', 'c', 'd', 42;
sub made($kind, @p) {
    my %w{Mu}; my $v;
    given $kind {
        when 'Set' | 'SetHash'  { %w{.key} = 1 for @p.grep(*.value); $v = %w.keys."$kind"() }
        when 'Bag' | 'BagHash'  { %w{.key} += .value.abs.Int for @p; $v = @p.map({ .key => .value.abs.Int })."$kind"() }
        when 'Mix' | 'MixHash'  { %w{.key} += .value for @p; $v = @p."$kind"() }
        when 'words'            { %w{.key} += .value.abs.Int min 3 for @p; $v = @p.map({ |(.key xx (.value.abs.Int min 3)) }).List }
        when 'pairs'            { %w{.key} += .value.abs.Int for @p; $v = @p.map({ .key => .value.abs.Int }).List }
        when 'held'             { %w{.key} += .value.abs.Int for @p; $v = @p.map({ my $held = .key => .value.abs.Int; $held }).Array.List }
        when 'hash'             { my %h = @p.map({ .key => .value.abs.Int }); %w{.key} = .value for %h; $v = %h }
        when 'objects'          { my %h{Any} = @p.map({ .key => .value.abs.Int }); %w{.key} = .value for %h; $v = %h }
        when 'thing'            { $v = @things[@p.elems]; %w{$v} = 1 }
        when 'emptied'          { $v = <a>."@p[0]"(); $v<a>:delete; return Operand.new(kind => "emptied @p[0]", value => $v, level => %level{@p[0]}, mutable => True, :%w) }
    }
    %w{$_}:delete for %w.keys.grep({ %w{$_} == 0 }).eager;
    Operand.new(:$kind, value => $v, level => %level{$kind} // 0, mutable => $kind.ends-with('Hash'), :%w)
}
my @emptied = <SetHash BagHash MixHash>.map({ made('emptied', [$_]) });
sub some-pairs($kind) { my @k = @keys.grep({ rnd(2) }); my $wide = $kind.starts-with('Mix'); @k.map({ $_ => $wide ?? one-of((0, 1, 2, -1, -42, 0.5, 2.25, 42, 3)) !! one-of((0, 1, 1, 1, 2, 3, 42)) }).Array.List }
sub operand($kind) { rnd(20) ?? made($kind, some-pairs($kind)) !! one-of(@emptied) }

my @none = @typed.map({ made($_, ()) });
my @one  = |@none, |@emptied, |@loose.map({ made($_, ()) }), |(^6).map({ made('thing', (1 xx $_).List) }), |(^60).map({ operand(one-of(@kinds)) });
my @two  = |(@none X @none), |(@emptied X @none), |(@none X @emptied), |(@kinds X @kinds).map(-> ($k, $l) { (made($k, (a => 1, b => 2, c => 1)), made($l, (b => 1, c => 3, d => 1))) }), |(^220).map({ (operand(one-of(@kinds)), operand(one-of(@kinds))) });

# What each operator does with the weights of one key, and the least level of its result.
my %rule =
    '(|)' => -> @w { @w.max }, '(&)' => -> @w { @w.min }, '(-)' => -> @w { @w[0] - @w.skip.sum },
    '(^)' => -> @w { my @s = @w.sort(-*); @s[0] - @s[1] }, '(+)' => -> @w { @w.sum }, '(.)' => -> @w { [*] @w };
my %infix = '(|)' => (&infix:<(|)>, &infix:<∪>), '(&)' => (&infix:<(&)>, &infix:<∩>), '(-)' => (&infix:<(-)>, &infix:<∖>), '(^)' => (&infix:<(^)>, &infix:<⊖>), '(+)' => (&infix:<(+)>, &infix:<⊎>), '(.)' => (&infix:<(.)>, &infix:<⊍>);
my @ops = %rule.keys.sort.List;
my $types = ((Set, SetHash), (Bag, BagHash), (Mix, MixHash));
sub at-level($o, $level, $k) { my $w = $o.w{$k} // 0; $level == 0 ?? ($w ?? 1 !! 0) !! $w }
sub expected($op, @o, :$mutable is copy = @o[0].mutable) {
    my $level = max(@o.map(*.level).max, $op eq '(+)' | '(.)' ?? 1 !! 0); my %r{Mu};
    for @o.map({ |.w.keys }) -> $k {
        my @w = @o.map({ at-level($_, $level, $k) });
        my $w = $op eq '(&)' && @w.grep(* == 0) ?? 0 !! %rule{$op}(@w); $w = max($w, 0) if $level < 2; %r{$k} = $w if $w != 0 }
    # A SetHash and a hash or a list make a Set with (^), as Roast has it. A negative weight left alone by the others of a union has no agreed answer, so (|) is asked about the others only.
    $mutable = False if $op eq '(^)' && @o[0].kind.ends-with('SetHash') && @o.skip.grep({ .kind eq any(|@loose, 'thing') });
    ($types[$level][$mutable.Int], %r)
}
sub askable($op, @o) { !($op eq '(|)' && @o.grep({ .w.values.grep(* < 0) }) || $op ne '(|)' && @o[0].mutable && @o[1].kind eq 'thing' || unsettled($op, @o) || zeros($op, @o) || spoils($op, @o)) }
# A Mix less a list or hash with weights above one: Roast has those tests commented out. The other two have laws of their own below.
sub unsettled($op, @o) { $op eq '(-)' && @o[0].level == 2 && @o[1].kind eq any(|@loose) && (@o[1].w.values.max // 0) > 1 }
sub spoils($op, @o) { $op eq '(-)' && @o > 2 && !@o[0].w && @o[0].level == 0 && @o.grep(*.level == 2) }
sub zeros($op, @o) { $op eq '(&)' && @o[0].kind eq 'hash' && @o[1].kind eq 'hash' && (|@o[0].value.keys, |@o[1].value.keys).grep({ (@o[0].value{$_}:exists) && (@o[1].value{$_}:exists) && !(@o[0].value{$_} && @o[1].value{$_}) }) }
sub agrees($got, ($T, %w)) { my $ok = $got.WHAT === $T && $got.elems == %w && so(%w.keys.map(-> $k { near($got{$k}.Numeric, %w{$k}.Numeric) }).all) || !%w && $got.WHAT === $T && $got.elems == 0;
    $ok || Mismatch.new(got => $got, want => ($T, %w.pairs.List)) }

law 'two operands of any kinds: the weights and the type of the result', (|(@ops X @two.head(230)), |(^300).map({ (one-of(@ops), one-of(@two)) })).grep({ askable(.[0], .[1]) }).List, -> $op, ($a, $b) { my $want = expected($op, ($a, $b)); ("$op" => agrees(%infix{$op}[0]($a.fresh, $b.fresh), $want), 'Unicode' => agrees(%infix{$op}[1]($a.fresh, $b.fresh), $want)) };
law 'the operators written between their operands', @two, -> $a, $b { my ($x, $y) = $a.value, $b.value; my &want = { expected($_, ($a, $b)) };
    ('(|)' => !askable('(|)', ($a, $b)) || agrees($x (|) $y, want('(|)')), '(&)' => !askable('(&)', ($a, $b)) || agrees($x (&) $y, want('(&)')), '(-)' => !askable('(-)', ($a, $b)) || agrees($x (-) $y, want('(-)')), '(^)' => !askable('(^)', ($a, $b)) || agrees($a.fresh (^) $b.fresh, want('(^)')), '(+)' => !askable('(+)', ($a, $b)) || agrees($x (+) $y, want('(+)')), '(.)' => !askable('(.)', ($a, $b)) || agrees($x (.) $y, want('(.)'))) };
law 'one operand of any kind: itself, as a Set, Bag or Mix', (@ops X @one).List, -> $op, $a { my $x = $a.value; my $want = expected($op, ($a, $a.clone(w => do { my %h{Mu}; %h })), mutable => $op eq '(+)' | '(-)' ?? False !! $a.mutable);
    my %own{Mu} = $a.w.keys.map({ $_ => at-level($a, $want[0] === Set | SetHash ?? 0 !! 1, $_) }); my $w = ($want[0], %own); ("$op" => agrees(%infix{$op}[0]($x.item), $w), 'Unicode' => agrees(%infix{$op}[1]($x.item), $w)) };
law 'one operand three times over is a union of itself', @one, -> $a { my $want = expected('(|)', ($a, $a, $a)); agrees(infix:<(|)>($a.value, $a.value, $a.value), $want) && agrees(infix:<∪>($a.value, $a.value, $a.value), $want) };
law 'no operand: the empty Set, or the empty Bag for the two that count', @ops, -> $op { my $want = $op eq '(+)' | '(.)' ?? bag() !! set(); alike(%infix{$op}[0](), $want) && alike(%infix{$op}[1](), $want) };
law 'three empty ones of any type are the empty one, a Bag where the operator counts', (@ops X (|@none, |@emptied)).List, -> $op, $a { my $T = $types[max($a.level, $op eq '(+)' | '(.)' ?? 1 !! 0)][$a.mutable.Int]; alike(%infix{$op}[0]($a.value, $a.value, $a.value), $T.new) && alike(%infix{$op}[1]($a.value, $a.value, $a.value), $T.new) };

# Three operands, of weight one where they are not typed, as the order of the steps is not laid down.
sub plain-pairs { @keys.grep({ rnd(3) }).map({ $_ => 1 }).Array.List }
sub third { my $k = one-of(@kinds.grep({ !.ends-with('Hash') && $_ ne 'thing' })); rnd(3) ?? made($k, plain-pairs()) !! made(one-of(<Set Bag Mix>), some-pairs('Bag')) }
my @three = |(((a => -42,), (a => 1,), (a => 42,)), ((a => -42,), (), (a => 42,)), ((a => -42,), (b => 1,), (a => 42,)), ((a => -42,), (b => 1,), (a => -42,))).map(-> $t { $t.map({ made('Mix', $_) }).List }), |(((a => 42,), (a => 7,), (a => 43,)), ((a => 42,), (), (a => 43,)), ((a => 2,), (a => 7,), (a => 3,)), ((a => 42,), (a => 7,), (a => 41,))).map(-> $t { $t.map({ made('Bag', $_) }).List }), |(^90).map({ (third(), third(), third()) });
law 'three operands in any order', (@ops X @three).grep({ askable(.[0], .[1]) }).List, -> $op, $t { my @orders = $op eq '(-)' ?? (($t.list),) !! $t.permutations; my @bad;
    for @orders -> $o { my $want = expected($op, $o); for %infix{$op}.list -> &f { my $r = agrees(f(|$o.map(*.fresh)), $want); @bad.push: $r unless $r } }; !@bad || @bad[0] };
law 'reducing lists that are the same, zero among them, with (^) gives nothing', (0 .. 5).List, -> $n { my $l = (^$n).List; alike(([⊖] $l, $l, $l), set()) && alike(([(^)] $l, $l), set()) };

# A list of operands.
law 'Z with a set operator works on the first of each, then the second', (@ops X (1 .. 25)).List, -> $op, $n { my sub r { my $from = ($n * 7 + $++) % 5; ($from .. $from + ($n + $++) % 4).List }; my ($a, $b, $c, $d, $e, $f) = r, r, r, r, r, r; my &f = %infix{$op}[0];
    my ($two, $u, $three) = do given $op { when '(|)' { ($a, $b Z(|) $c, $d), ($a, $b Z∪ $c, $d), ($a, $b Z(|) $c, $d Z(|) $e, $f) }; when '(&)' { ($a, $b Z(&) $c, $d), ($a, $b Z∩ $c, $d), ($a, $b Z(&) $c, $d Z(&) $e, $f) }; when '(-)' { ($a, $b Z(-) $c, $d), ($a, $b Z∖ $c, $d), ($a, $b Z(-) $c, $d Z(-) $e, $f) };
        when '(^)' { ($a, $b Z(^) $c, $d), ($a, $b Z⊖ $c, $d), ($a, $b Z(^) $c, $d Z(^) $e, $f) }; when '(+)' { ($a, $b Z(+) $c, $d), ($a, $b Z⊎ $c, $d), ($a, $b Z(+) $c, $d Z(+) $e, $f) }; when '(.)' { ($a, $b Z(.) $c, $d), ($a, $b Z⊍ $c, $d), ($a, $b Z(.) $c, $d Z(.) $e, $f) } };
    my &o = -> @l { Operand.new(kind => 'list', value => @l, level => 0, mutable => False, w => do { my %h{Mu}; %h{$_} = 1 for @l; %h }) };
    my &all = -> @got, *@want { @got.elems == 2 && agrees(@got[0], @want[0]) && agrees(@got[1], @want[1]) };
    ('two' => all($two, expected($op, (o($a), o($c))).item, expected($op, (o($b), o($d))).item), 'Unicode' => all($u, expected($op, (o($a), o($c))).item, expected($op, (o($b), o($d))).item), 'three' => all($three, expected($op, (o($a), o($c), o($e))).item, expected($op, (o($b), o($d), o($f))).item)) };
law 'Z with the operators as Roast has it', [1], -> $ { alike((1..3, 1..3 Z(+) 2..4, 1..4).List, ((1,2,2,3,3,4).Bag, (1,1,2,2,3,3,4).Bag)) && alike((1..3, 1..3 Z⊖ 2..4, 1..4 Z⊖ 2..3, 2..3).List, ((1,4).Set, (4,).Set)) && alike((1..3, 1..3 Z(|) 2..4, 2..5 Z(|) 0..2, 5..7).List, ((0,1,2,3,4).Set, (1,2,3,4,5,6,7).Set)) };
law 'X and cross with a set operator work on every pair', pairs-of(@ops, lists-of(<a b c 1 2>.map(~*).List, :n(12), :max(4))), -> $op, $l { my @l = ($l.List.Bag, <a 1>.Bag); my @r = (<a 2>.Bag, <b c c>.Bag); my &f = %infix{$op}[1]; my @want = @l.map(-> $x { |@r.map(-> $y { f($x, $y) }) });
    my @x = do given $op { when '(|)' { @l X∪ @r }; when '(&)' { @l X∩ @r }; when '(-)' { @l X∖ @r }; when '(^)' { @l X⊖ @r }; when '(+)' { @l X⊎ @r }; when '(.)' { @l X⊍ @r } }; ('X' => alike(@x, @want), 'cross' => alike(cross(@l, @r, :with(&f)).Array, @want), 'cross by *' => $op ne '(|)' && $op ne '(.)' || alike(($op eq '(|)' ?? cross(@l, @r, :with(* ∪ *)) !! cross(@l, @r, :with(* ⊍ *))).Array, @want)) };
law 'a pair kept in a variable and put in a list is a key and its weight', (1, 5, 42).List, -> $n { my sub held { ($ = :foo($n),) }; ('(|)' => alike(1 (|) held, Set.new(1, 'foo')), '(&)' => alike(1 (&) held, set()), '(-)' => alike(1 (-) held, Set.new(1)), '(^)' => alike(1 (^) held, Set.new(1, 'foo')), '(+)' => alike(1 (+) held, (1 => 1, 'foo' => $n).Bag), '(.)' => alike(1 (.) held, bag()),
    '(elem)' => (1 (elem) held) === False, '(==)' => (1 (==) held) === False, '(<)' => (1 (<) held) === False, '(>)' => (1 (>) held) === False, '(<=)' => (1 (<=) held) === False, '(>=)' => (1 (>=) held) === False) };
law 'whether a value is true decides, for a hash that is to be a Set', ((:{ 42 => 'a', 666 => '' }, :{ 55 => 'c', 66 => 1 }), (:{ 42 => 'a', 666 => '' }, :{ 55 => 'c', 666 => 1 }), (:{ 42 => 'a', 666 => '' }, :{ 42 => 'c', 666 => 1 }), (:{ 42 => 'a', 666 => '' }, { c => 1, d => 42 }), (:{ a => 42, 666 => '' }, { a => 1, d => 42 }), (:{ a => 42, 666 => '' }, <a b c>), (:{ 42 => 'a', 666 => '' }, <a b c>)).List, -> $a, $b { my &s = { $_ ~~ Associative ?? .pairs.grep(*.value).map(*.key).Set !! .Set };
    @ops.grep({ $_ ne '(+)' && $_ ne '(.)' }).map(-> $op { my &f = %infix{$op}[0]; $op => alike(f($a, $b), f(s($a), s($b))) }).List };
law 'a type object is one element', ((Set, Bag, Mix) X (Set, Bag, Mix, set(), bag(), mix())).List, -> $t, $u { my $one = !$u.defined; my $T = $one ?? Set !! $u.WHAT; my &all = -> \got, *@k { my @got = got.keys; got.WHAT === $T && @got == @k && so(@k.map(-> \k { @got.first({ $_ === k }, :k).defined }).all) || Mismatch.new(got => got, want => @k) };
    ('(&)' => all($t (&) $u, |($t if $one && $t === $u)), '(|)' => all($t (|) $u, $t, |($u if $one && $u !=== $t))) };

# Comparing. A law of its own below is for what is neither under nor over, for weights above one.
sub compared($a, $b) { my $level = max($a.level, $b.level); my $le = True; my $ge = True; for (|$a.w.keys, |$b.w.keys) -> $k { my ($p, $q) = at-level($a, $level, $k), at-level($b, $level, $k); $le = False if $p > $q; $ge = False if $p < $q }; ($le, $ge) }
# Left out, as Roast says nothing of them: a list of pairs against a hash, and a hash of strings against the number that one of its keys looks like.
sub comparable($a, $b) { !($a.kind eq 'pairs' | 'held' && $b.kind eq 'hash' | 'objects' || $a.kind eq 'hash' && ?$b.w{42} && $b.kind ne 'hash') }
law 'equal, under and over, of operands of any kinds, by the weight of every key', (|@two, |(^200).map({ my $p = some-pairs('Bag'); (made(one-of(@kinds), $p), made(one-of(@kinds), $p)) }).eager, |((-2, -1, 0, 1, 2) X (-2, -1, 0, 1, 2)).map(-> ($p, $q) { (made(one-of(<Mix MixHash>), (a => $p,)), made(one-of(<Mix MixHash>), (a => $q,))) }).eager).grep({ comparable(.[0], .[1]) && comparable(.[1], .[0]) }).List, -> $a, $b { my ($x, $y) = $a.value, $b.value; my ($le, $ge) = compared($a, $b); my $eq = $le && $ge; my $sure = max($a.level, $b.level) != 1 || !$a.w || !$b.w || ($a.w == $b.w == 1 && $a.w.keys[0] === $b.w.keys[0]) || (|$a.w.values, |$b.w.values).max <= 1;
    ('(==)' => same($x (==) $y, $eq), '≡' => same($x ≡ $y, $eq), '≢' => same($x ≢ $y, !$eq), '(<=)' => same($x (<=) $y, $le), '⊆' => same($x ⊆ $y, $le), '⊈' => same($x ⊈ $y, !$le), '(>=)' => same($x (>=) $y, $ge), '⊇' => same($x ⊇ $y, $ge), '⊉' => same($x ⊉ $y, !$ge),
     |('(<)' => same($x (<) $y, $le && !$ge), '⊂' => same($x ⊂ $y, $le && !$ge), '⊄' => same($x ⊄ $y, !($le && !$ge)), '(>)' => same($x (>) $y, $ge && !$le), '⊃' => same($x ⊃ $y, $ge && !$le), '⊅' => same($x ⊅ $y, !($ge && !$le)) if $sure)) };
law 'anything compared with itself is equal, under and over, and not properly', (|@one.map(*.value), Nil, 42, (), {}, %(a => 42), <a b>, (a => -1).Mix, (a => -1).MixHash).List, -> $x {
    ('equal' => ($x (==) $x) === True && ($x ≡ $x) === True && ($x ≢ $x) === False, 'under' => ($x (<=) $x) === True && ($x ⊆ $x) === True && ($x ⊈ $x) === False, 'over' => ($x (>=) $x) === True && ($x ⊇ $x) === True && ($x ⊉ $x) === False,
     'properly under' => ($x (<) $x) === False && ($x ⊂ $x) === False && ($x ⊄ $x) === True, 'properly over' => ($x (>) $x) === False && ($x ⊃ $x) === False && ($x ⊅ $x) === True) };

# Membership.
sub member($x, $c, $t) { ('(elem)' => same($x (elem) $c, $t), '∈' => same($x ∈ $c, $t), '∉' => same($x ∉ $c, !$t), '(cont)' => same($c (cont) $x, $t), '∋' => same($c ∋ $x, $t), '∌' => same($c ∌ $x, !$t)) }
law 'a key is an element of any kind of operand if it has a weight', pairs-of(@one.grep({ .kind ne 'thing' }), (|@keys, 'marmoset', '42', 999), :n(300)), -> $o, $k { my $there = $o.kind eq 'pairs' | 'held' ?? False !! ?$o.w{$k}; member($k, $o.value, $o.kind eq 'hash' && $k ~~ Int ?? False !! $there) };
law 'an element of a Map, a hash of any keys, a list', (('factual', Map.new((effective => 42, factual => 666)), True), ('marmoset', Map.new((effective => 42)), False), ('marmoset', Map.new, False), (13, Hash[Any, Any].new((ideas => 56, 13 => 'jocular')), True), ('13', Hash[Any, Any].new((ideas => 56, 13 => 'jocular')), False), (999, %(global => 77, 999 => 'happiness'), False), ('999', %(999 => 'happiness'), True), ('quick', <the quick brown fox>, True), ('marmoset', List.new, False), ('x', mix, False)).List, -> $x, $c, $t { member($x, $c, $t) };
law 'an element of a range is one of the values it steps through', ((1, 2), (0, 10 ** 42), (41.5, 50), (41.5e0, 50), (-1, 0), (0, 1)).map(-> ($a, $b) { |($a, $a + 1, $b, $b + 1, $a - 1, |($a + 0.5, $a + 0.25 if $b < 100)).map({ ($_, $a, $b) }) }).List, -> $x, $a, $b { my $t = $a <= $x <= $b && $x.WHAT === $a.WHAT && ($x - $a) %% 1; member($x, $a .. $b, $t) };
law 'a letter in a range of letters', <a b c d>.List, -> $x { member($x, 'a' .. 'c', $x ne 'd') };
law 'a key with a false value in either of two hashes is in neither the intersection nor the rest', (0, '', False, 0e0).List, -> $f { ('(&)' => alike({ a => $f, b => 1 } (&) { a => 'x', b => 2 }, <b>.Set), 'other way' => alike({ a => 'x', b => 1 } (&) { a => $f, b => 2 }, <b>.Set), '(|)' => alike({ a => $f } (|) { a => $f, b => 2 }, <b>.Set), '(-)' => alike({ a => 1 } (-) { a => $f }, <a>.Set), '(^)' => alike({ a => 1 } (^) { a => $f }, <a>.Set)) };
law 'a Bag is properly under another if it is under it, and not equal', ((<a b>, <a a b>), (<a b>, <a b b>), (<a a b>, <a a a c>), (<a b>, <a a a c>), (<a b c>, <b c c d>), (<a b b c>, <b c c c d>), (<a>, <a a b>), (<a a b>, <a b b>), (<a a b b>, <a a b b c>), (<a b>, <a a b b>)).map(-> ($p, $q) { |(($p, $q), ($q, $p)) }).List, -> $p, $q { my $want = so($p.Bag (<=) $q.Bag) && $p.Bag !eqv $q.Bag;
    ('Bag' => same($p.Bag (<) $q.Bag, $want), 'BagHash' => same($p.BagHash (<) $q.BagHash, $want), 'list' => same($p (<) $q.Bag, $want), '⊄' => same($p.Bag ⊄ $q.Bag, !$want), 'from over' => same($q.Bag (>) $p.Bag, $want), '⊅' => same($q.Bag ⊅ $p.Bag, !$want)) };
law 'an operator leaves its operands as they were', (@ops X (<a b>.Set, <a b b>.Bag, (a => -1, b => 2).Mix, (a => -1, b => 2).MixHash, <a b>.SetHash) X (set(), <a>.Set, <b c>.Bag, (b => -1).Mix)).List, -> $op, $a, $b { my ($p, $q) = $a.raku, $b.raku; my ($was, $will) = ($a, $b).map({ .pairs.map({ .key => .value }).List.Map }); %infix{$op}[0]($a, $b).elems; alike($a.pairs.Map, $was) && alike($b.pairs.Map, $will) };
law 'an empty Mix is empty also after others were taken from an empty Set', (1, 2).List, -> $n { my $m = <a b>.Mix; my $got = infix:<(-)>(set(), $m, $m); alike($got, (a => -2, b => -2).Mix) && alike(mix().elems, 0) && alike(set() (-) $m, (a => -1, b => -1).Mix) };

done-laws;
