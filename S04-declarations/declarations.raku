# Laws behind roast/S04-declarations/multiple.t, our.t and will.t
# (my-6e.t is about v6.e and has no laws here)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @counts = (0 .. 8).list;
my @ints   = flat small-ints(:max(9)), ints(:n(30));
my @lists  = int-lists;
my @two    = pairs-of(@ints, @ints, :n(150));

package Kept {
    our $value;
    our @list;
    our sub get { $value }
    sub set($v) is export { our $value = $v }
    our sub set-inside($v) { our $value = $v }
}

# A compile-time error of a class, alone or among those reported together.
sub is-error($e, $type) {
    $e ~~ $type || ($e.^name eq 'X::Comp::Group' && ?($e.panic ~~ $type || $e.sorrows.first($type).defined))
}

# ---- my ----

law 'a my in an inner block hides the outer variable, which is as it was afterwards', @two, -> $a, $b {
    my $v = $a;
    my $inner;
    { my $v = $b; $inner = $v }
    ('inner' => $inner === $b, 'outer' => $v === $a) };
law 'a block that does not declare the name changes the outer variable', @two, -> $a, $b {
    my $v = $a;
    { $v = $b }
    $v === $b };
law 'every entry of a block makes a new my variable', @counts, -> $n {
    my @subs;
    for ^$n { my $v = $_; @subs.push: { $v++ } }
    my @first  = @subs.map({ $_() });
    my @second = @subs.map({ $_() });
    ('first' => alike(@first, [^$n]), 'second' => alike(@second, [(^$n).map(* + 1)])) };
law 'a my variable without a value is the undefined Any; with a type, that type', [1], -> $x {
    my $plain; my Int $int; my @array; my %hash;
    ('Any' => $plain === Any, 'Int' => $int === Int, 'array' => @array ~~ Array && @array.elems == 0,
     'hash' => %hash ~~ Hash && %hash.elems == 0) };
law 'two my of one name in a scope are one variable', @two.head(8), -> $a, $b {
    my $got = quietly EVAL "my \$x = $a; my \$y := \$x; my \$x = $b; \$y";
    equal($got, $b) };

# ---- several at once ----

law 'my ($a, $b, $c) takes the first three items; missing ones are undefined', @lists, -> @l {
    my ($a, $b, $c) = @l;
    my @got = ($a, $b, $c).grep(*.defined);
    alike(@got, [@l.head(3)]) };
law 'an array in a list declaration takes all that is left', @lists, -> @l {
    my ($first, @rest) = @l;
    ('first' => (@l ?? $first === @l[0] !! !$first.defined), 'rest' => alike(@rest, [@l.skip(1)])) };
law 'a list assignment evaluates its right side first: a swap', @two, -> $a, $b {
    my ($x, $y) = $a, $b;
    ($x, $y) = $y, $x;
    $x === $b && $y === $a };
law 'chained declarations give every variable the value', @ints, -> $x {
    my $a = my $b = my $c = $x;
    $a === $x && $b === $x && $c === $x };
law 'a declaration is a value: the variable it made', @ints, -> $x {
    (my $a = $x) += 1;
    my @b = (my $c = $x), (my $d = $x + 1);
    equal($a, $x + 1) && alike(@b, [$x, $x + 1]) && $c === $x };
law 'my ($a, $b) with types checks each', @two, -> $a, $b {
    my (Int $i, Str $s) = $a, "$b";
    my $bad = try { my (Int $j, Int $k) = $a, "$b"; 'lived' };
    $i === $a && $s eq "$b" && !$bad.defined };
law 'two subs of one name need multi', <foo bar some-name>, -> $name {
    my $plain = try EVAL "sub $name \{ 1 \}; sub $name\(\$x) \{ 2 \}; 'lived'";
    my $error = $!;
    my $multi = EVAL "multi sub $name \{ 1 \}; multi sub $name\(\$x) \{ 2 \}; {$name}() + {$name}(0)";
    ('plain' => !$plain.defined && is-error($error, X::Redeclaration), 'says multi' => ?$error.message.contains('multi'), 'multi' => equal($multi, 3)) };

# ---- our ----

law 'an our variable is the variable of its package, under both names', @ints, -> $x {
    $Kept::value = $x;
    my $by-sub = Kept::get();
    Kept::set-inside($x + 1);
    ('sub sees it' => $by-sub === $x, 'sub sets it' => equal($Kept::value, $x + 1)) };
law 'our in two scopes names one variable', @two, -> $a, $b {
    my ($seen, $after);
    { our $shared-law-var = $a }
    { our $shared-law-var; $seen = $shared-law-var; $shared-law-var = $b }
    { our $shared-law-var; $after = $shared-law-var }
    $seen === $a && $after === $b };
law 'an our variable outlives the call that set it', @counts, -> $n {
    my sub bump { our $law-bumped; ++$law-bumped }
    my $before = $OUR::law-bumped // 0;
    bump() for ^$n;
    equal(($OUR::law-bumped // 0) - $before, $n) };
law 'a my hides an our of the same name in its block only', @two, -> $a, $b {
    our $law-hidden = $a;
    my $inner;
    { my $law-hidden = $b; $inner = $law-hidden }
    $inner === $b && $law-hidden === $a && $OUR::law-hidden === $a };
law 'our arrays and hashes are an Array and a Hash of the package', @lists, -> @l {
    our @law-array = @l;
    our %law-hash = @l.map({ "k$_" => $_ });
    ('Array' => @law-array ~~ Array, 'by package' => alike(@OUR::law-array, [@l]), 'Hash' => %law-hash ~~ Hash,
     'keys' => equal(%OUR::law-hash.elems, @l.unique.elems)) };
law 'an our variable of a package is not seen outside it by its short name', <d1 d2 d3>, -> $name {
    my $inside  = EVAL "my \$got; package LawP \{ our \$$name = 7; \$got = \$$name \}; \$got";
    my $by-name = EVAL "package LawQ \{ our \$$name = 8 \}; \$LawQ::$name";
    my $outside = try EVAL "package LawR \{ our \$$name = 9 \}; \$$name";
    ('inside' => equal($inside, 7), 'qualified' => equal($by-name, 8), 'short' => !$outside.defined && is-error($!, X::Undeclared)) };

# ---- will ----

law 'will leave fires each time the block of the variable is left', @counts, -> $n {
    my $left = 0;
    for ^$n { my $x will leave { $left++ } = 42 }
    equal($left, $n) };
law 'will enter, will leave and will keep fire as the phasers of the block do', @counts, -> $n {
    my @t;
    for ^$n {
        my $a will enter { @t.push: 'enter' };
        my $b will leave { @t.push: 'leave' };
        my $c will keep  { @t.push: 'keep' };
        my $d will undo  { @t.push: 'undo' };
        @t.push: 'body';
        1
    }
    alike(@t, [|<enter body keep leave> xx $n]) };
law 'will first, will next and will last fire as the phasers of the loop do', @counts, -> $n {
    my @t;
    for ^$n {
        my $a will first { @t.push: 'first' };
        my $b will next  { @t.push: 'next' };
        my $c will last  { @t.push: 'last' };
        @t.push: 'body';
    }
    alike(@t, $n ?? ['first', |(|<body next> xx $n), 'last'] !! []) };
law 'an unknown will is an error, and its block does not run', <foo bar sometime>, -> $what {
    my $ran = False;
    my $r = try EVAL "my \$a will $what \{ \$ran = True \}; 'lived'";
    !$r.defined && !$ran };

law 'will begin fires as a BEGIN and will check as a CHECK, in their order among them', (^20).map({ (^(1 + rnd(6))).map({ rnd(4) }).eager.List.item }).list, -> $l { my @order = $l.list; our $law-trace = '';
    my @code = ('BEGIN $OUR::law-trace ~= "%d,";', 'CHECK $OUR::law-trace ~= "%d,";', 'my $v%d will begin { $OUR::law-trace ~= "%d," };', 'my $v%d will check { $OUR::law-trace ~= "%d," };');
    EVAL @order.kv.map(-> $i, $k { @code[$k].subst('%d', $i, :g) }).join(' ') ~ ' 1';
    same-str($law-trace, (|@order.keys.grep({ @order[$_] %% 2 }), |@order.keys.grep({ @order[$_] % 2 }).reverse).map({ "$_," }).join) };

# The outer variable is read inside before anything happens to it.
law 'a block of any kind reads the outer variable, and what it assigns is there after it', @two.head(60).List, -> $a, $b { my %see; my %end; { my $v = $a; { %see<bare> = $v; $v = $b }; %end<bare> = $v }; { my $v = $a; if 1 { %see<if> = $v; $v = $b }; %end<if> = $v }; { my $v = $a; unless 0 { %see<unless> = $v; $v = $b }; %end<unless> = $v }; { my $v = $a; for 1 { %see<for> = $v; $v = $b }; %end<for> = $v }; { my $v = $a; given 1 { %see<given> = $v; $v = $b }; %end<given> = $v };
    { my $v = $a; my $go = 1; while $go { %see<while> = $v; $v = $b; $go = 0 }; %end<while> = $v }; { my $v = $a; do { %see<do> = $v; $v = $b }; %end<do> = $v }; { my $v = $a; my sub f { %see<sub> = $v; $v = $b }; f(); %end<sub> = $v }; { my $v = $a; if 0 { } else { %see<else> = $v; $v = $b }; %end<else> = $v }; { my $v = $a; { { %see<deep> = $v; $v = $b } }; %end<deep> = $v };
    ('seen' => %see == 10 && so(%see.values.map(* === $a).all), 'after' => %end == 10 && so(%end.values.map(* === $b).all)) };
law 'my hides a my and an our from its own block inwards, and the blocks around it read their own', @two.head(20).List, -> $a, $b { my $d = $a; our $law-depth = $a; my (@my, @our); { @my.push: $d; { my $d = $b; @my.push: $d; { @my.push: $d }; { my $d = $a; @my.push: $d }; @my.push: $d }; @my.push: $d }; @my.push: $d; { @our.push: $law-depth; { my $law-depth = $b; @our.push: $law-depth; { @our.push: $law-depth }; { my $law-depth = $a; @our.push: $law-depth }; @our.push: $law-depth }; @our.push: $law-depth }; @our.push: $law-depth;
    my @want = $a, $b, $b, $a, $b, $a, $a; ('my' => alike(@my, @want), 'our' => alike(@our, @want), 'EVAL' => equal((quietly EVAL "my \$d = $a; \{ my \$d = $b \}; \$d"), $a)) };
my $fresh = 0;
law 'our again, in a block or a sub, is the same variable: its value is the one it has, and the outer scope sees the new one', @two.head(6).List, -> $a, $b { my $n = "our-again{++$fresh}"; my @r = quietly EVAL "our \${$n} = $a; my \@s = \${$n}; \{ our \${$n} = $b; \@s.push(\${$n}) \}; \@s.push(\${$n}); \@s.push((our \${$n})); \@s.push(\${$n}); \@s"; my @f = quietly EVAL "sub foo \{ our \${$n}f = $b \}; my \@s = foo(); \@s.push((our \${$n}f)); \@s.push(\${$n}f); \@s";
    ('block' => alike(@r, [$a, $b, $b, $b, $b]), 'sub' => alike(@f, [$b, $b, $b])) };
law 'in packages inside packages, the short name of an our variable is known from its package inwards and nowhere else', (1 .. 4).list, -> $n { my $tag = "Nest$n"; my $src = 'my $none;'; for (1 .. $n).reverse -> $i { my $ask = (1 .. $n).map(-> $j { "my \$r$j = (try EVAL '\$v$j'); \@got.push: ($i, $j, \$!.defined ?? \$!.^name !! \$r$j);" }).join(' '); $src = "package {$tag}P$i \{ our \$v$i = {10 * $i}; $src $ask \};" }
    my @got = EVAL "my \@got; $src \@got"; my @out = (1 .. $n).map({ exception-of { EVAL "my \$x = \$v$_; 1" } }); ('asked' => equal(@got.elems, $n * $n), 'known' => so(@got.grep({ $_[1] <= $_[0] }).map({ $_[2] eqv 10 * $_[1] }).all), 'unknown' => so(@got.grep({ $_[1] > $_[0] }).map({ $_[2] eq 'X::Undeclared' }).all), 'outside' => so(@out.map({ is-error($_, X::Undeclared) }).all)) };

done-laws;
