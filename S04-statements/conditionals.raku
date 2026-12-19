# Laws behind roast/S04-statements/if.t, unless.t, with.t, given.t, when.t and do.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints   = flat small-ints(:max(12)), ints(:n(60));
my @values = 0, 1, -1, 42, '', '0', 'a', '0.0', 'False', 0.0, 0.5, 0e0, 1e0, NaN, True, False,
             Int, Str, Any, (), (0,), [], [0], {}, { a => 1 }, 'x' => 0, 1 .. 0, 1 .. 3, 0i, 1i;
my @maybe  = 0, 1, '', 'x', False, True, 5.5, [], Int, Str, Any, Num, Rat;
my @three  = triples-of(@maybe, @maybe, @maybe, :n(200));

sub sign-word($x) { $x > 0 ?? 'pos' !! $x < 0 ?? 'neg' !! 'zero' }

# ---- if ----

law 'if/elsif/else runs exactly the branch the conditions pick', @ints, -> $x {
    my @ran;
    if $x > 0 { @ran.push: 'pos' } elsif $x < 0 { @ran.push: 'neg' } else { @ran.push: 'zero' }
    alike(@ran, [sign-word($x)]) };
law 'the value of if is the value of the branch it ran', @ints, -> $x {
    my $a = do if $x > 0 { 'pos' } elsif $x < 0 { 'neg' } else { 'zero' };
    my $b = (if $x > 0 { 'pos' } elsif $x < 0 { 'neg' } else { 'zero' });
    ('do if' => same-str($a, sign-word($x)), '(if)' => same-str($b, sign-word($x))) };
law 'an if that runs no branch is an empty list', @ints, -> $x {
    my @a = (if $x > 0 { $x });
    my @b = do if $x > 0 { $x } elsif $x < -3 { $x };
    ('if' => alike(@a, $x > 0 ?? [$x] !! []), 'elsif' => alike(@b, ($x > 0 || $x < -3) ?? [$x] !! [])) };
law 'conditions after the first true one are not evaluated', @ints, -> $x {
    my $tests = 0;
    my &t = -> $c { $tests++; $c };
    if t($x > 0) { } elsif t($x < 0) { } elsif t($x == 0) { } else { }
    equal($tests, $x > 0 ?? 1 !! $x < 0 ?? 2 !! 3) };
law 'if takes the truth of any value', @values, -> $v {
    my $if     = (if $v { True } else { False });
    my $unless = (unless $v { True }) // False;
    my $choice = $v ?? True !! False;
    ('if' => $if === $v.so, 'unless' => $unless === !$v.so, '??' => $choice === $v.so, 'not' => (not $v) === !$v.so) };
law 'a pointy block after if or else gets the value of the condition', @ints, -> $x {
    my $got;
    if $x -> $v { $got = $v } else -> $v { $got = $v }
    $got === $x };
law 'elsif with a pointy block gets its own condition', @ints, -> $x {
    my $got;
    if $x > 100 { $got = 'big' } elsif $x + 1 -> $v { $got = $v } else -> $v { $got = "else $v" }
    $x > 100 ?? $got eq 'big' !! $x == -1 ?? $got eq 'else 0' !! $got === $x + 1 };
law 'if (a) inside if (b) is if (a and b)', pairs-of(@ints, @ints), -> $a, $b {
    my ($nested, $joined) = 0, 0;
    if $a > 0 { if $b > 0 { $nested = 1 } }
    if $a > 0 && $b > 0 { $joined = 1 }
    equal($nested, $joined) };

# ---- unless ----

law 'unless c is if not c', @ints, -> $x {
    my ($u, $i) = 0, 0;
    unless $x > 0 { $u = 1 }
    if !($x > 0)  { $i = 1 }
    equal($u, $i) && equal($u, $x > 0 ?? 0 !! 1) };
law 'the value of unless is its block or nothing', @ints, -> $x {
    my @a = (unless $x > 0 { $x });
    alike(@a, $x > 0 ?? [] !! [$x]) };
law 'unless and without take no else, elsif or orwith', (<unless without> X <else elsif orwith>).list, -> ($kw, $word) {
    use MONKEY-SEE-NO-EVAL;
    my $tail = $word eq 'else' ?? 'else { 2 }' !! "$word 1 \{ 2 \}";
    my $r = try EVAL "$kw 0 \{ 1 \} $tail";
    !$r.defined && $! ~~ X::Comp };

# ---- with, without ----

law 'with tests whether a value is defined, not whether it is true', @maybe, -> $v {
    my $with    = do with $v { 'def' } else { 'undef' };
    my $without = (without $v { 'undef' }) // 'def';
    my $want = $v.defined ?? 'def' !! 'undef';
    ('with' => same-str($with, $want), 'without' => same-str($without, $want)) };
law 'with makes the value the topic of its block and of its else', @maybe, -> $v {
    my $got;
    with $v { $got := $_ } else { $got := $_ }
    $got === $v };
law 'with and a pointy block', @maybe, -> $v {
    my $got;
    with $v -> $w { $got := $w } else -> $w { $got := $w }
    $got === $v };
law 'without makes the undefined value its topic', @maybe, -> $v {
    my $got = 'not run';
    without $v { $got := $_ }
    $v.defined ?? $got eqv 'not run' !! $got === $v };
law 'with / orwith / else runs the block of the first defined value', @three, -> $a, $b, $c {
    my $got = do with $a { 1 } orwith $b { 2 } orwith $c { 3 } else { 0 };
    equal($got, $a.defined ?? 1 !! $b.defined ?? 2 !! $c.defined ?? 3 !! 0) };
law 'orwith after if, and elsif after with', @three, -> $a, $b, $c {
    my $x = do if $a { 1 } orwith $b { 2 } else { 0 };
    my $y = do with $a { 1 } elsif $b { 2 } else { 0 };
    ('if/orwith' => equal($x, $a ?? 1 !! $b.defined ?? 2 !! 0),
     'with/elsif' => equal($y, $a.defined ?? 1 !! $b ?? 2 !! 0)) };
law 'a with that runs no block is an empty list', @maybe, -> $v {
    my @a = (with $v { 7 });
    my @b = (without $v { 7 });
    ('with' => equal(+@a, $v.defined ?? 1 !! 0), 'without' => equal(+@b, $v.defined ?? 0 !! 1)) };

# ---- given, when, default ----

law 'given makes its argument the topic; its value is the value of its block', @ints, -> $x {
    my $seen;
    my $value = do given $x { $seen = $_; $_ + 1 };
    ('topic' => $seen === $x, 'value' => equal($value, $x + 1)) };
law 'given with a pointy block names the value', @ints, -> $x {
    my $r = do given $x -> $y { $y * 2 };
    equal($r, $x * 2) };
law 'given leaves the outer topic as it was', @ints, -> $x {
    my $after;
    for 99 { given $x { }; $after = $_ }
    equal($after, 99) };
law 'given/when/default gives the value of the first when that matches', @ints, -> $x {
    my $r = do given $x {
        when 0     { 'zero' }
        when * > 0 { 'pos' }
        default    { 'neg' }
    };
    same-str($r, sign-word($x)) };
law 'a when that matches ends the block: nothing after it runs', @ints, -> $x {
    my @t;
    given $x {
        @t.push: 'a';
        when * > 0 { @t.push: 'w' }
        @t.push: 'z';
    }
    alike(@t, $x > 0 ?? ['a', 'w'] !! ['a', 'z']) };
law 'proceed goes on to the statements after the when', @ints, -> $x {
    my @t;
    given $x {
        when * > 0  { @t.push: 'pos'; proceed }
        when * %% 2 { @t.push: 'even' }
        default     { @t.push: 'other' }
    }
    my @model;
    @model.push: 'pos' if $x > 0;
    @model.push: $x %% 2 ?? 'even' !! 'other';
    alike(@t, @model) };
law 'succeed leaves the given with a value', @ints, -> $x {
    my $after = False;
    my $r = do given $x { when * > 0 { succeed 'early'; $after = True; 'unreached' }; 'late' };
    ('value' => same-str($r, $x > 0 ?? 'early' !! 'late'), 'rest skipped' => !$after) };
law 'when smartmatches the topic: the chosen when is the first one ~~ accepts', @values, -> $v {
    my $r = do given $v {
        when Int     { 'Int' }
        when Str     { 'Str' }
        when Numeric { 'Numeric' }
        when Positional { 'Positional' }
        default      { 'other' }
    };
    my $model = $v ~~ Int ?? 'Int' !! $v ~~ Str ?? 'Str' !! $v ~~ Numeric ?? 'Numeric' !! $v ~~ Positional ?? 'Positional' !! 'other';
    same-str($r, $model) };
law 'when with a range, a junction, a list of values and a block', @ints, -> $x {
    my $r = do given $x {
        when 1 .. 5        { 'range' }
        when 7 | 9 | -7    { 'junction' }
        when { $_ %% 10 }  { 'block' }
        when * < 0         { 'whatever' }
        default            { 'none' }
    };
    my $model = 1 <= $x <= 5 ?? 'range' !! ($x == 7 || $x == 9 || $x == -7) ?? 'junction'
        !! $x %% 10 ?? 'block' !! $x < 0 ?? 'whatever' !! 'none';
    same-str($r, $model) };
law 'when with a regex matches the string', words-domain(:n(80)), -> $w {
    my $r = do given $w { when /^ <[a..z]>+ $/ { 'lower' }; when /<[A..Z]>/ { 'has upper' }; default { 'other' } };
    my $model = $w ~~ /^ <[a..z]>+ $/ ?? 'lower' !! $w ~~ /<[A..Z]>/ ?? 'has upper' !! 'other';
    same-str($r, $model) };
law 'when in a for loop goes on with the next item', int-lists, -> @l {
    my (@pos, @rest);
    for @l { when * > 0 { @pos.push: $_ }; @rest.push: $_ }
    ('when' => alike(@pos, [@l.grep(* > 0)]), 'rest' => alike(@rest, [@l.grep(* <= 0)])) };
law 'when in a sub with a topic parameter returns from the sub', @ints, -> $x {
    my sub kind($_) { when * > 0 { 'pos' }; when 0 { 'zero' }; 'neg' }
    same-str(kind($x), sign-word($x)) };
law 'a when in an inner given leaves only the inner given', @ints, -> $x {
    my @t;
    given $x {
        given $x + 1 { when * > 0 { @t.push: 'inner' } }
        @t.push: 'outer';
    }
    alike(@t, $x + 1 > 0 ?? ['inner', 'outer'] !! ['outer']) };
law 'default alone always runs, and nothing after it does', @ints, -> $x {
    my @t;
    given $x { default { @t.push: 'd' }; @t.push: 'after' }
    alike(@t, ['d']) };

# ---- do ----

law 'do with a block gives the value of its last statement', @ints, -> $x {
    my $a = do { my $t = 1; $t = 2; $x };
    my $b = do { $x + 1 };
    my @c = do { $x, $x };
    ('last' => $a === $x, 'expr' => equal($b, $x + 1), 'list' => alike(@c, [$x, $x])) };
law 'do with a statement gives its value', @ints, -> $x {
    my $a = do $x + 1;
    my $b = do given $x { $_ * 2 };
    my @c = do for 1, 2 { $x + $_ };
    my $d = do unless $x > 0 { 'non-pos' };
    ('expr' => equal($a, $x + 1), 'given' => equal($b, $x * 2), 'for' => alike(@c, [$x + 1, $x + 2]),
     'unless' => ($x > 0 ?? !$d.defined !! $d eq 'non-pos')) };
law 'a do block runs once, and its variables are its own', @ints, -> $x {
    my $runs = 0;
    my $y = 5;
    my $r = do { my $y = $x; $runs++; $y };
    ('runs' => equal($runs, 1), 'value' => $r === $x, 'outer' => equal($y, 5)) };

done-laws;
