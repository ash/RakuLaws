# Laws behind roast/S04-statement-modifiers/if.t, unless.t, for.t, given.t, while.t, until.t,
# with.t, without.t and values_in_bool_context.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @counts = (0 .. 10).list;
my @ints   = flat small-ints(:max(12)), ints(:n(40));
my @lists  = int-lists;
my @values = 0, 1, -1, 42, '', '0', 'a', '0.0', 'False', 0.0, 0.5, 0e0, 1e0, NaN, True, False,
             Int, Str, Any, (), (0,), [], [0], {}, { a => 1 }, 'x' => 0, 1 .. 0, 1 .. 3, 0i, 1i;
my @maybe  = 0, 1, '', 'x', False, True, 5.5, [], Int, Str, Any, Num, Rat;

# ---- if, unless ----

law 'a statement with if runs when the block form would', @ints, -> $x {
    my ($mod, $block) = 0, 0;
    $mod = 1 if $x > 0;
    if $x > 0 { $block = 1 }
    equal($mod, $block) && equal($mod, $x > 0 ?? 1 !! 0) };
law 'a statement with unless runs when the block form would', @ints, -> $x {
    my ($mod, $block) = 0, 0;
    $mod = 1 unless $x > 0;
    unless $x > 0 { $block = 1 }
    equal($mod, $block) && equal($mod, $x > 0 ?? 0 !! 1) };
law 'the value of a statement with if is the statement or nothing', @ints, -> $x {
    my @if     = ($x if $x > 0);
    my @unless = ($x unless $x > 0);
    my @do     = do $x * 2 if $x > 0;
    ('if' => alike(@if, $x > 0 ?? [$x] !! []), 'unless' => alike(@unless, $x > 0 ?? [] !! [$x]),
     'do' => alike(@do, $x > 0 ?? [$x * 2] !! [])) };
law 'the condition is evaluated once, and before the statement', @ints, -> $x {
    my @t;
    my &c = -> $v { @t.push: 'cond'; $v };
    @t.push('stmt') if c($x > 0);
    alike(@t, $x > 0 ?? ['cond', 'stmt'] !! ['cond']) };
law 'if and unless as modifiers take the truth of any value', @values, -> $v {
    my ($if, $unless) = False, False;
    $if = True if $v;
    $unless = True unless $v;
    ('if' => $if === $v.so, 'unless' => $unless === !$v.so, 'apart' => $if !=== $unless) };

# ---- for ----

law 'a statement with for runs once for each item, with the item as topic', @lists, -> @l {
    my (@mod, @block);
    @mod.push($_) for @l;
    for @l { @block.push($_) }
    alike(@mod, @block) && alike(@mod, [@l]) };
law 'the value of a statement with for is the list of its values', @lists, -> @l {
    my @a = ($_ * 2 for @l);
    my @b = do $_ * 2 for @l;
    ('(for)' => alike(@a, [@l.map(* * 2)]), 'do for' => alike(@b, [@l.map(* * 2)])) };
law 'if inside for is a grep', @lists, -> @l {
    my @got = ($_ if $_ > 0 for @l);
    my @seen;
    @seen.push($_) if $_ %% 2 for @l;
    ('value' => alike(@got, [@l.grep(* > 0)]), 'statement' => alike(@seen, [@l.grep(* %% 2)])) };
law 'for as a modifier changes the array through the topic', @lists, -> @l {
    my @a = @l;
    $_ *= 2 for @a;
    alike(@a, [@l.map(* * 2)]) };
law 'a block with for is run for each item', @lists, -> @l {
    my @seen;
    { @seen.push: $_ + 1 } for @l;
    alike(@seen, [@l.map(* + 1)]) };
law 'a pointy block with for takes each item', @lists, -> @l {
    my @seen;
    -> $x { @seen.push: $x + 1 } for @l;
    alike(@seen, [@l.map(* + 1)]) };
law 'for over a range counts', @counts, -> $n {
    my $sum = 0;
    $sum += $_ for 1 .. $n;
    equal($sum, $n * ($n + 1) div 2) };
law 'for as a modifier over one value runs once', @ints, -> $x {
    my @seen;
    @seen.push($_) for $x;
    alike(@seen, [$x]) };
law 'for leaves the outer topic as it was', @lists, -> @l {
    my $after;
    given 42 { my $n = 0; $n += $_ for @l; $after = $_ }
    equal($after, 42) };

# ---- while, until ----

law 'a statement with while runs as the block form does', @counts, -> $n {
    my ($i, $j) = 0, 0;
    $i++ while $i < $n;
    while $j < $n { $j++ }
    equal($i, $n) && equal($j, $n) };
law 'a statement with until runs as the block form does', @counts, -> $n {
    my ($i, $j) = 0, 0;
    $i++ until $i >= $n;
    until $j >= $n { $j++ }
    equal($i, $n) && equal($j, $n) };
law 'while tests before it runs: the statement runs n times', @counts, -> $n {
    my @seen;
    my $i = 0;
    @seen.push($i++) while $i < $n;
    alike(@seen, [^$n]) };
law 'the value of a statement with while is the list of its values', @counts, -> $n {
    my $i = 0;
    my @got = ($i++ while $i < $n);
    my $j = 0;
    my @until = ($j++ until $j >= $n);
    ('while' => alike(@got, [^$n]), 'until' => alike(@until, [^$n])) };

# ---- given ----

law 'a statement with given has the value as its topic', @ints, -> $x {
    my $got;
    $got = $_ + 1 given $x;
    my $value = ($_ * 2 given $x);
    my $method = (.abs given $x);
    ('statement' => equal($got, $x + 1), 'value' => equal($value, $x * 2), 'method' => equal($method, $x.abs)) };
law 'given as a modifier is the block form', @ints, -> $x {
    my ($mod, $block);
    $mod = $_ * $_ given $x;
    given $x { $block = $_ * $_ }
    equal($mod, $block) };
law 'given as a modifier takes a list whole', @lists, -> @l {
    my $n = 0;
    $n = .elems given @l;
    equal($n, @l.elems) };
law 'when as a modifier smartmatches the topic, and does not leave the block', @ints, -> $x {
    my @t;
    given $x { @t.push('pos') when * > 0; @t.push('rest') }
    alike(@t, $x > 0 ?? ['pos', 'rest'] !! ['rest']) };

# ---- with, without ----

law 'a statement with with runs for a defined value, and has it as topic', @maybe, -> $v {
    my $got = 'not run';
    $got = $_ with $v;
    $v.defined ?? $got === $v !! $got eqv 'not run' };
law 'a statement with without runs for an undefined value', @maybe, -> $v {
    my ($with, $without) = False, False;
    $with = True with $v;
    $without = True without $v;
    ('with' => $with === $v.defined, 'without' => $without === !$v.defined) };
law 'the value of a statement with with is the statement or nothing', @maybe, -> $v {
    my @a = (7 with $v);
    my @b = (7 without $v);
    ('with' => alike(@a, $v.defined ?? [7] !! []), 'without' => alike(@b, $v.defined ?? [] !! [7])) };
law 'with and without as modifiers are the block forms', @maybe, -> $v {
    my ($m, $b, $wm, $wb) = 0, 0, 0, 0;
    $m = 1 with $v;
    with $v { $b = 1 }
    $wm = 1 without $v;
    without $v { $wb = 1 }
    equal($m, $b) && equal($wm, $wb) && equal($m + $wm, 1) };
law 'with inside for keeps the defined items', lists-of(@maybe, :n(80)), -> @l {
    my @got = ($_ with $_ for @l);
    equal(+@got, +@l.grep(*.defined)) };

law 'a bare block before a modifier is called: with the value tested, as $_ or as a placeholder', @values, -> $v { my %got; my $d = $v.defined;
    { %got<if> = $^x } if $v; { %got<unless> = $^x } unless $v; { %got<given> = $^x } given $v; { %got<with> = $^x } with $v; { %got<without> = $^x } without $v;
    { %got<given-topic> = $_ } given $v; { %got<with-topic> = $_ } with $v; { %got<plain-with> = 'ran' } with $v; { %got<plain-without> = 'ran' } without $v;
    my %want = given => $v, given-topic => $v, ($v ?? 'if' !! 'unless') => $v; %want<with with-topic plain-with> = $v, $v, 'ran' if $d; %want<without plain-without> = $v, 'ran' unless $d;
    ('which ran' => alike(%got.keys.sort.List, %want.keys.sort.List), 'with what' => so(%want.keys.map({ %got{$_} === %want{$_} }).all)) };
law 'with and without take a Failure as undefined, and do not throw', @ints.head(10), -> $x { my sub f { fail "no $x" }; my ($a, $b) = f(), f(); my @with = 41, ($x with $a), 43; my @without = 41, ($x without $b), 43; my $topic; { $topic = $^t; $topic.so } without f();
    ('with' => alike(@with, [41, 43]), 'without' => alike(@without, [41, $x, 43]), 'the block gets it' => $topic ~~ Failure, 'andthen' => alike([41, (f() andthen $x), 43].grep(Int).List, (41, 43))) };
law 'for as a modifier takes an itemized list as one item', @lists, -> @l { ('$' => equal(($_ for $[|@l]).elems, 1), '.item' => equal(($_ for @l.List.item).elems, 1), 'not itemized' => equal(($_ for [|@l]).elems, @l.elems), 'the item' => alike(($_ for $[|@l])[0], [|@l])) };
law '?? !! gives the left value when the condition is true, the right one otherwise, and works out only that one', @values, -> $v { my @ran; my $got = $v ?? do { @ran.push: 'left'; 42 } !! do { @ran.push: 'right'; 43 }; my $true = False; if $v { $true = True }
    equal($got, $true ?? 42 !! 43) && alike(@ran, [$true ?? 'left' !! 'right']) };
law 'given, with, without and for as modifiers leave the outer topic as it was', @ints, -> $x { my ($sum, @after) = 0; $_ = $x; $sum += $_ with $_ + 3; @after.push: $_; $sum += $_ given $_ + 4; @after.push: $_; $sum += $_ for $_ + 5; @after.push: $_; my $u = $_ without Int; @after.push: $_;
    equal($sum, 3 * $x + 12) && alike(@after, [$x xx 4]) };
law 'without inside for keeps the undefined items', lists-of(@maybe, :n(80)), -> @l { my @kept = do for @l { (.^name without $_) }; alike(@kept, [@l.grep(!*.defined).map(*.^name)]) };
law 'for after a statement goes over an array parameter as a block for does, also when a map or a grep has not been worked out yet', lists-of(small-ints(:max(9)), :n(40), :max(5)), -> $l {
    my sub after(@p) { my @got; @got.push($_) for @p; @got.List }; my sub block(@p) { my @got; for @p { @got.push($_) }; @got.List }; my sub given-list(@p) { my $n = 0; $n++ for @p.list; $n }
    my &mapped = { $l.map(* + 1).List }; my &chosen = { $l.grep(* > 0).List }; my $want = [$l.map({ $_ + 1 })].List; my $m = mapped(); my $c = chosen(); my $b = mapped(); my $n = mapped();
    ('mapped' => alike(after($m), $want), 'given at once' => alike(after(mapped()), $want), 'chosen' => alike(after($c), [$l.grep({ $_ > 0 })].List), 'block' => alike(block($b), $want), 'count' => equal(given-list($n), $l.elems)) };

done-laws;
