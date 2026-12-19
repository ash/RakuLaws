# Laws behind roast/S02-names/is_default.t and is_dynamic.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = ints(:n(50)).grep(*.abs < 2 ** 60).list;
my @two   = pairs-of(@ints, @ints, :n(150));
my @three = triples-of(@ints, @ints, (0 .. 8).list, :n(150));
my @anyv  = flat @ints.head(20), strings(:n(20)), 1.5, True;

# ---- scalars ----
law 'a variable with is default(d) starts as d',       @ints, -> $d { EVAL("my \$a is default($d); \$a") === $d && EVAL("my \$a is default($d); \$a.VAR.default") === $d };
law 'an initial value wins over the default',          @two, -> $d, $v { EVAL("my \$a is default($d) = $v; (\$a, \$a.VAR.default)") eqv ($v, $d) };
law 'assigning Nil gives the default back',            @two, -> $d, $v { EVAL("my \$a is default($d) = $v; \$a = Nil; \$a") === $d };
law 'the variable is updated as any other',            @two, -> $d, $v { EVAL("my \$a is default($d); \$a++; my \$inc = \$a; \$a = $v; (\$inc, \$a)") eqv ($d + 1, $v) };
law 'the same with a type',                            @two, -> $d, $v {
    EVAL("my Int \$a is default($d); my \$start = \$a; \$a = $v; my \$set = \$a; \$a = Nil; (\$start, \$set, \$a, \$a.VAR.default, \$a.VAR.of)") eqv ($d, $v, $d, $d, Int) };
law 'a default of any kind of value',                  @anyv, -> $d { EVAL("my \$a is default({$d.raku}); my \$start = \$a; \$a = 'other'; \$a = Nil; (\$start, \$a)") eqv ($d, $d) };
law 'without is default: the default is the type, or Any', @ints, -> $v { my $a = $v; my Int $b = $v; $a = Nil; $b = Nil;
    $a === Any && $b === Int && $a.VAR.default === Any && $b.VAR.default === Int };
law 'is default(Nil) makes Nil storable',              [1], -> $ { my $a is default(Nil); $a === Nil && $a.VAR.default === Nil && do { $a = 1; $a = Nil; $a === Nil } };
law 'a typed variable rejects a default of another type', @ints, -> $d { !(try EVAL("my Str \$a is default($d); 1")).defined };

# ---- arrays ----
law 'every missing element of an array with is default(d) is d', @three, -> $d, $v, $i {
    EVAL("my \@a is default($d); (\@a[$i], \@a[$i + 100], \@a.elems, \@a.VAR.default)") eqv ($d, $d, 0, $d) };
law 'an element set to Nil, or deleted, is the default again', @three, -> $d, $v, $i {
    EVAL("my \@a is default($d); \@a[$i] = $v; my \$set = \@a[$i]; \@a[$i] = Nil; my \$nil = \@a[$i]; \@a[$i] = $v; \@a[$i]:delete; (\$set, \$nil, \@a[$i])") eqv ($v, $d, $d) };
law 'holes in an array are the default',               @three, -> $d, $v, $i { EVAL("my \@a is default($d); \@a[$i + 2] = $v; (\@a[$i + 1], \@a[$i + 2], \@a.elems)") eqv ($d, $v, $i + 3) };
law 'elements can be updated in place from the default', @three, -> $d, $v, $i { EVAL("my \@a is default($d); \@a[$i]++; \@a[$i + 1] += $v; (\@a[$i], \@a[$i + 1])") eqv ($d + 1, $d + $v) };
law 'a typed array with a default',                    @three, -> $d, $v, $i { EVAL("my Int \@a is default($d) = $v, $v; \@a[1] = Nil; (\@a[0], \@a[1], \@a[$i + 2], \@a.of)") eqv ($v, $d, $d, Int) };

# ---- hashes ----
my @keys = words-domain(:n(30));
law 'every missing key of a hash with is default(d) is d', pairs-of(@ints, @keys, :n(150)), -> $d, $k {
    EVAL("my \%h is default($d); (\%h<$k>, \%h<$k>:exists, \%h.elems, \%h.VAR.default)") eqv ($d, False, 0, $d) };
law 'a value set to Nil, or deleted, is the default again', triples-of(@ints, @ints, @keys, :n(150)), -> $d, $v, $k {
    EVAL("my \%h is default($d); \%h<$k> = $v; my \$set = \%h<$k>; \%h<$k> = Nil; my \$nil = \%h<$k>; \%h<$k> = $v; \%h<$k>:delete; (\$set, \$nil, \%h<$k>)") eqv ($v, $d, $d) };
law 'values can be updated in place from the default',  triples-of(@ints, @ints, @keys, :n(150)), -> $d, $v, $k {
    EVAL("my \%h is default($d); \%h<$k>++; \%h<other> += $v; (\%h<$k>, \%h<other>)") eqv ($d + 1, $d + $v) };

# ---- attributes ----
law 'an attribute with is default(d)',                 @two, -> $d, $v {
    EVAL("my class A \{ has \$.a is rw is default($d); has \$.b is rw is default($d) = $v; has Int \$.c is rw is default($d) \}; my \$o = A.new;
          my \@r = \$o.a, \$o.b, \$o.c; \$o.a = $v; \$o.b = Nil; \$o.c = Nil; \@r.push(\$o.a, \$o.b, \$o.c); \$o.a = Nil; \@r.push(\$o.a, A.new(a => $v).a); \@r")
        eqv [$d, $v, $d, $v, $d, $d, $d, $v] };

# ---- is dynamic ----
my @declarations = 'my $a is dynamic' => '$a', 'my Int $a is dynamic' => '$a', 'my $a is dynamic = 5' => '$a', 'my @a is dynamic' => '@a', 'my Int @a is dynamic' => '@a',
    'my %a is dynamic' => '%a', 'my Int %a is dynamic' => '%a', 'my $*a' => '$*a', 'my @*a' => '@*a', 'my %*a' => '%*a', 'my @a is dynamic = 1, 2' => '@a';
law 'a variable declared is dynamic, or with the * twigil, says so', @declarations, -> $p { EVAL("{$p.key}; {$p.value}.VAR.dynamic") === True };
law 'a variable declared without it is not dynamic',   ('my $a' => '$a', 'my Int $a = 1' => '$a', 'my @a' => '@a', 'my %a' => '%a', 'my $a is default(1)' => '$a'), -> $p {
    EVAL("{$p.key}; {$p.value}.VAR.dynamic") === False };
law 'the elements of a dynamic array or hash are dynamic too', (0 .. 20).list, -> $i {
    EVAL("my \@a is dynamic; \@a[$i] = 1; my \%h is dynamic; \%h<k$i> = 1; (\@a[$i].VAR.dynamic, \%h<k$i>.VAR.dynamic, \@a[$i + 1].VAR.dynamic)") eqv (True, True, True) };
law 'CALLER:: reaches a caller\'s variable only if it is dynamic', @two, -> $x, $y {
    my $sub = sub { $CALLER::a }; my $plain = sub { $CALLER::b };
    my $a is dynamic = $x; my $b = $x;
    my $inner = do { my $a is dynamic = $y; $sub() };
    ('inner' => $inner === $y, 'outer' => $sub() === $x, 'not dynamic' => !(try { $plain() }).defined) };
law 'CALLER::CALLER:: goes two callers up, DYNAMIC:: as far as needed', @two, -> $x, $y {
    my $two-up = sub { $CALLER::CALLER::a }; my $any-up = sub { $DYNAMIC::a }; my $mid = sub { $two-up() }; my $mid2 = sub { my $unrelated = 1; $any-up() };
    my $a is dynamic = $x; $mid() === $x && $mid2() === $x && do { my $a is dynamic = $y; $mid() === $y } };
law 'a dynamic variable can be changed through CALLER::', @two, -> $x, $y { my $set = sub { $CALLER::a = $y }; my $a is dynamic = $x; $set(); $a === $y };

done-laws;
