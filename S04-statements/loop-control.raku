# Laws behind roast/S04-statements/next.t, last.t, redo.t and label.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @counts = (0 .. 10).list;
my @lists  = int-lists;
my @cut    = pairs-of(@lists, (0 .. 9).list, :n(200));          # a list and where to stop
my @nk     = pairs-of(@counts, (0 .. 12).list, :n(150));        # a count and where to stop
my @abk    = triples-of(@lists, @lists, (-5 .. 5).list, :n(250));

# The items of @b before the first one equal to $k.
sub before(@b, $k) {
    my @r;
    my $i = 0;
    while $i < @b.elems && @b[$i] != $k { @r.push: @b[$i]; $i++ }
    @r
}

# ---- next ----

law 'next skips the rest of the body: a for with next is a grep', @lists, -> @l {
    my @seen;
    for @l { next if $_ %% 2; @seen.push: $_ }
    alike(@seen, [@l.grep({ $_ !%% 2 })]) };
law 'what stands before next still runs', @lists, -> @l {
    my (@before, @after);
    for @l { @before.push: $_; next if $_ > 0; @after.push: $_ }
    ('before' => alike(@before, [@l]), 'after' => alike(@after, [@l.grep(* <= 0)])) };
law 'next in while, until and repeat goes back to the condition', @counts, -> $n {
    my (@w, @u, @r);
    my $i = 0; while $i < $n  { $i++; next if $i %% 3; @w.push: $i }
    $i = 0;    until $i >= $n { $i++; next if $i %% 3; @u.push: $i }
    $i = 0;    repeat { $i++; next if $i %% 3; @r.push: $i } while $i < $n;
    my @model = (1 .. $n).grep({ $_ !%% 3 });
    my @once  = (1 .. max($n, 1)).grep({ $_ !%% 3 });
    ('while' => alike(@w, @model), 'until' => alike(@u, @model), 'repeat' => alike(@r, @once)) };
law 'next in a three-part loop still runs the third part', @counts, -> $n {
    my @seen;
    loop (my $i = 0; $i < $n; $i++) { next if $i %% 3; @seen.push: $i }
    ('items' => alike(@seen, [(^$n).grep({ $_ !%% 3 })]), 'counter' => equal($i, $n)) };
law 'next in the value of a for leaves nothing in the list', @lists, -> @l {
    my @got = do for @l { next if $_ %% 2; $_ * 10 };
    alike(@got, [@l.grep({ $_ !%% 2 }).map(* * 10)]) };
law 'next in map leaves the item out', @lists, -> @l {
    alike([@l.map({ next if $_ < 0; $_ + 1 })], [@l.grep(* >= 0).map(* + 1)]) };

# ---- last ----

law 'last ends the loop: a for with last is a head', @cut, -> @l, $k {
    my @seen;
    my $i = 0;
    for @l { last if $i++ == $k; @seen.push: $_ }
    alike(@seen, [@l.head($k)]) };
law 'last on the first item equal to k keeps what is before it', @abk, -> @a, @b, $k {
    my @seen;
    for @b { last if $_ == $k; @seen.push: $_ }
    alike(@seen, before(@b, $k)) };
law 'last in while, until, loop and repeat stops at min(n, k)', @nk, -> $n, $k {
    my ($w, $u, $l, $r) = 0, 0, 0, 0;
    my $i = 0; while $i < $n  { last if $i == $k; $w++; $i++ }
    $i = 0;    until $i >= $n { last if $i == $k; $u++; $i++ }
    loop (my $j = 0; $j < $n; $j++) { last if $j == $k; $l++ }
    $i = 0;    repeat { last if $i == $k; $r++; $i++ } while $i < $n;
    my $want = min($n, $k);
    ('while' => equal($w, $want), 'until' => equal($u, $want), 'loop' => equal($l, $want),
     'repeat' => equal($r, $k == 0 ?? 0 !! max($want, 1))) };
law 'last in a three-part loop does not run the third part again', @nk, -> $n, $k {
    loop (my $i = 0; $i < $n; $i++) { last if $i == $k }
    equal($i, min($n, $k)) };
law 'last in map ends the map', @abk, -> @a, @b, $k {
    alike([@b.map({ last if $_ == $k; $_ })], before(@b, $k)) };
law 'last in the value of a for keeps the values made so far', @abk, -> @a, @b, $k {
    my @got = do for @b { last if $_ == $k; $_ * 10 };
    alike(@got, [before(@b, $k).map(* * 10)]) };
law 'last inside when inside for ends the for', @abk, -> @a, @b, $k {
    my @seen;
    for @b { when $k { last }; @seen.push: $_ }
    alike(@seen, before(@b, $k)) };
law 'last and next only reach the innermost loop', @abk, -> @a, @b, $k {
    my (@l, @n);
    for @a -> $x { for @b -> $y { last if $y == $k; @l.push: $x * 100 + $y } }
    for @a -> $x { for @b -> $y { next if $y == $k; @n.push: $x * 100 + $y } }
    my @cut  = before(@b, $k);
    my @rest = @b.grep(* != $k);
    ('last' => alike(@l, [@a.map(-> $x { |@cut.map({ $x * 100 + $_ }) })]),
     'next' => alike(@n, [@a.map(-> $x { |@rest.map({ $x * 100 + $_ }) })])) };

# ---- redo ----

law 'redo runs the body again for the same item', pairs-of(@lists, (0 .. 3).list, :n(150)), -> @l, $again {
    my @seen;
    my %tries;
    for @l.kv -> $i, $v { @seen.push: $v; redo if %tries{$i}++ < $again }
    alike(@seen, [@l.map({ |($_ xx $again + 1) })]) };
law 'redo in while does not test the condition', @counts, -> $n {
    my @seen;
    my ($i, $tests, $twice) = 0, 0, False;
    my &tested = -> $c { $tests++; $c };
    while tested($i < $n) {
        @seen.push: $i;
        unless $twice { $twice = True; redo }
        $twice = False;
        $i++;
    }
    ('items' => alike(@seen, [(^$n).map({ |($_, $_) })]), 'tests' => equal($tests, $n + 1)) };
law 'redo in a three-part loop does not run the third part', @counts, -> $n {
    my ($runs, $twice) = 0, False;
    loop (my $i = 0; $i < $n; $i++) {
        $runs++;
        unless $twice { $twice = True; redo }
        $twice = False;
    }
    ('runs' => equal($runs, 2 * $n), 'counter' => equal($i, $n)) };

# ---- labels ----

law 'next LABEL goes on with the next item of the labelled loop', @abk, -> @a, @b, $k {
    my @seen;
    ROWS: for @a -> $x { for @b -> $y { next ROWS if $y == $k; @seen.push: $x * 100 + $y } }
    my @cut = before(@b, $k);
    alike(@seen, [@a.map(-> $x { |@cut.map({ $x * 100 + $_ }) })]) };
law 'last LABEL ends the labelled loop', @abk, -> @a, @b, $k {
    my @seen;
    ROWS: for @a -> $x { for @b -> $y { last ROWS if $y == $k; @seen.push: $x * 100 + $y } }
    my @cut = before(@b, $k);
    my @model = @cut.elems == @b.elems
        ?? @a.map(-> $x { |@b.map({ $x * 100 + $_ }) })
        !! @a.head(1).map(-> $x { |@cut.map({ $x * 100 + $_ }) });
    alike(@seen, @model) };
law 'a label on the inner loop is the same as none', @abk, -> @a, @b, $k {
    my (@with, @without);
    for @a -> $x { INNER: for @b -> $y { next INNER if $y == $k; @with.push: $x * 100 + $y } }
    for @a -> $x {        for @b -> $y { next       if $y == $k; @without.push: $x * 100 + $y } }
    alike(@with, @without) };
law 'last LABEL leaves a while from inside a loop', @nk, -> $n, $k {
    my ($i, $inner) = 0, 0;
    W: while $i < $n {
        loop { $inner++; last W if $i == $k; last }
        $i++;
    }
    ('outer' => equal($i, min($n, $k)), 'inner' => equal($inner, $k < $n ?? $k + 1 !! $n)) };
law 'redo LABEL runs the body of the labelled loop again', @lists, -> @l {
    my @seen;
    my %tries;
    L: for @l.kv -> $i, $v { @seen.push: $v; for 1 { redo L if %tries{$i}++ < 1 } }
    alike(@seen, [@l.map({ |($_, $_) })]) };
law 'last LABEL through three loops', triples-of(@counts, @counts, @counts, :n(100)), -> $a, $b, $c {
    my $n = 0;
    A: for ^4 -> $x { for ^4 -> $y { for ^4 -> $z { last A if $x == $a % 5 && $y == $b % 5 && $z == $c % 5; $n++ } } }
    my ($p, $q, $r) = $a % 5, $b % 5, $c % 5;
    equal($n, ($p < 4 && $q < 4 && $r < 4) ?? $p * 16 + $q * 4 + $r !! 64) };
law 'a label is a Label that knows its name', <A B LOOP Outer x1>, -> $name {
    use MONKEY-SEE-NO-EVAL;
    my $l = EVAL "my \$got; $name: for 1 \{ \$got = $name \}; \$got";
    ('type' => $l ~~ Label, 'name' => same-str($l.name, $name)) };

done-laws;
