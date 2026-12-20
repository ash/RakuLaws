# Laws behind roast/S04-declarations/my-6e.t and our.t: where a my variable is seen, in blocks, closures, conditions and
# loop headers, and what a declaration of several variables does with types, anonymous and sigilless ones.
# (my-6e.t asks for v6.e, but what is here is so in every version.)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = (1 .. 9, 42, 2**40).flat.List;
my @two   = pairs-of(@ints, @ints, :n(30));

# ---- where it is seen ----

law 'a my variable is not known before its declaration, in its own statement or an earlier one', ('$foo; my $foo = 42', '$seen = $foo ~ my $foo', '$seen = 1; $foo = 2; my $foo', 'my @b = @foo; my @foo').list, -> $p { my $seen = 42;
    ('undeclared' => throws-a({ EVAL $p }, X::Undeclared), 'nothing ran' => equal($seen, 42)) };
law 'a my variable is known right after it is declared, in the same expression too', @ints, -> $x { my $sum; { $sum = (my $v = $x) + $v }; my $empty = quietly { (my $u) ~ $u };
    ('same expression' => equal($sum, 2 * $x), 'without a value' => same-str($empty, ''), 'next statement' => equal(EVAL("my \$x = $x; \$x"), $x), 'in a list' => equal(EVAL("my \$x = $x, my \$y = 2; \$y"), 2) && equal(EVAL("my \$x = $x, my \$y = 2; \$x"), $x)) };
law 'a my variable is not known after the block it is declared in', ('{ my $inner = 1 }; $inner', 'if 1 { my $inner = 1 }; $inner', 'for 1 { my $inner = 1 }; $inner', 'sub f { my $inner = 1 }; $inner', '{ { my $inner } ; $inner }', 'my $f; { my $inner = 0; $f = { $inner++ } }; $inner').list, -> $p { throws-a({ EVAL $p }, X::Undeclared) };
law 'a my & holds code, called with or without the sigil, and is not known outside its block', @ints, -> $x { my $seen; my ($with, $without, $bound);
    { my sub answer { $x }; my &held = &answer; $with = &held(); $without = held(); my &other := -> $arg { $seen = $arg }; other($x); my & = { 1 } }
    ('with' => same($with, $x), 'without' => same($without, $x), 'bound' => same($seen, $x), 'outside' => throws-a({ EVAL '{ my &held-inside = { 1 } }; held-inside(42)' }, X::Undeclared::Symbols)) };
law 'a my in a do block gives the block its value', @ints, -> $x { equal(do { my $a = $x; $a }, $x) && equal(do { 1; my $a = $x; $a }, $x) && equal(do { my $a = $x }, $x) };
law 'closures made in one block share its variable, and each run of the block makes another', pairs-of((0 .. 5).list, (0 .. 5).list), -> $m, $n { my @made; for ^2 { my $e = 0; @made.push: (sub { $e++ }, sub { $e }).item }
    my ($before, $other) = @made[0][1](), @made[1][1](); @made[0][0]() for ^$m; @made[1][0]() for ^$n;
    ('before' => equal($before + $other, 0), 'shared' => equal(@made[0][1](), $m), 'apart' => equal(@made[1][1](), $n)) };

# A my in the head of a statement belongs to the block around the statement.
my @heads = (('while my $x = V { $seen = $x; last }', 1), ('until not my $x = V { $seen = $x; last }', 1), ('if my $x = V { $seen = $x }', 1), ('if not my $x = V { $seen = -1 } else { $seen = $x }', 1), ('if 0 { } elsif my $x = V { $seen = $x }', 1),
    ('unless not my $x = V { $seen = $x }', 1), ('given my $x = V { $seen = $x }', 1), ('given my $x = V { $seen = $_ }', 1), ('with my $x = V { $seen = $x }', 1), ('for my $x = V { $seen = $x }', 1), ('for (my $x = V) { $seen = $_ }', 1),
    ('loop (my $x = V; $x > 0; $x--) { $seen = $x; last }', 1), ('loop (my $x = V, my $y = 2; $x > 0; $x--) { $seen = $x * $y; last }', 2), ('loop (my $y = 2, my $x = V; $x > 0; $x--) { $seen = $x * $y; last }; $y == 2 or $seen = -1', 2)).map(*.List.item).List;
law 'a my in the head of if, unless, given, with, while, until, for or loop is seen in the block and after the statement', @heads, -> $h { my $v = 7;
    my $got = EVAL "my \$seen; {$h[0].subst('V', $v)}; (\$seen, \$x)"; ('in the block' => equal($got[0], $v * $h[1]), 'after' => equal($got[1], $v)) };

law 'a variable cannot be used to make itself', (('my $z = $z', '$z'), ('my %h is default(%h<foo>)', '%h'), ('my @foo := 1..3, (@foo Z+ 100)', '@foo'), ('my $q = 1 + $q * 2', '$q')).map(*.List.item).List, -> $p { my $e = exception-of({ EVAL $p[0] });
    ('type' => $e ~~ X::Syntax::Variable::Initializer || Mismatch.new(got => $e.^name, want => 'X::Syntax::Variable::Initializer'), 'names it' => $e.?name eq $p[1]) };
law 'but a block in its initializer may have a variable of the same name', @ints, -> $x { my $py = 0 && try { my $py = 42; $py.bla }; my $q = do { my $q = $x; $q + 1 }; equal($py, 0) && equal($q, $x + 1) };

# ---- several at once ----

law 'my and our with a list of arrays and hashes declare each, empty and usable', pairs-of(int-lists(:n(20)), int-lists(:n(20)), :n(40)), -> $m, $n { my ($mine, $ours);
    { my (@a, @b, %h); my $was = @a + @b + %h; @a.push($_) for $m.list; @b.push($_) for $n.list; %h<k> = 1; $mine = ($was, [@a], [@b], %h.elems) }
    { our (@law-a, @law-b, %law-h); @law-a = (); @law-b = (); @law-a.push($_) for $m.list; @law-b.push($_) for $n.list; %law-h<k> = 1; $ours = (0, [@law-a], [@law-b], %law-h.elems) }
    ('my' => alike($mine, (0, [$m.list], [$n.list], 1)), 'our' => alike($ours, (0, [$m.list], [$n.list], 1)), 'in the package' => alike([@OUR::law-a], [$m.list])) };
package Paint { our ($red, $green, $blue) = 1 .. *; our ($one, $two) = <x y z> }
law 'our ($a, $b, $c) = list takes as many items as it has names, also from an endless list', (1,), -> $ { ($Paint::red, $Paint::green, $Paint::blue) eqv (1, 2, 3) && ($Paint::one, $Paint::two) eqv ('x', 'y') };

# Each typed variable of a list takes values of its type and refuses others, with the types inside the parentheses or before them.
my %good = int => '42', num => '4e2', str => '"s"', Int => '42', Num => '4e2', Str => '"s"';
my %bad  = int => 'S', num => 'S', str => 'N', Int => 'S', Num => 'S', Str => 'N';
my @typed = (|(<int num str Int Num Str> X <int num str Int Num Str>).map({ ("my ($_[0] \$a, $_[1] \$b)", $_[0], $_[1]) }), |<int num str Int Num Str>.map({ ("my $_ (\$a, \$b)", $_, $_) }), |<int num Int Str>.map({ ("my $_ (\$a, \$b, \$c)", $_, $_) })).map(*.List.item).List;
law 'every variable of a list is held to its type, written inside the parentheses or before them', @typed, -> $t { my ($decl, $ta, $tb) = $t.list; my $S = 'str'; my $N = 5;
    my $got = EVAL "my \$S = 'text'; my \$N = 5; my \$ok = False; try \{ $decl; \$a = %good{$ta}; \$b = %good{$tb}; \$ok = \$a === %good{$ta} && \$b === %good{$tb} \}; my \$x = True; try \{ $decl; \$a = \$%bad{$ta}; \$x = False \}; my \$y = True; try \{ $decl; \$b = \$%bad{$tb}; \$y = False \}; (\$ok, \$x, \$y)";
    ('takes' => $got[0], 'first refuses' => $got[1], 'second refuses' => $got[2]) };
law 'a wrong value for a typed variable is an X::TypeCheck, also in a list and at once', ('my Int $x = $bad', 'my Int $x; $x = $bad', 'my (Int $x); $x = $bad', 'my (Int $x, Num $y); $x = $bad', 'my (Int $x, Num $y); $y = $bad', 'my (Int $x) = $bad', 'my Int ($x); $x = $bad', 'my Int ($x, $y); $x = $bad', 'my Int ($x, $y); $y = $bad').list, -> $p { my $bad = 'abc'; throws-a({ EVAL $p }, X::TypeCheck) };
law 'a wrong literal for a typed variable is an X::TypeCheck', ('my Int $x = "abc"', 'my (Str $x) = 3', 'my Str $x = 3', 'my Int $x = 1.5').list, -> $p { throws-a({ EVAL $p }, X::TypeCheck) };

# ---- without a name ----

law 'an anonymous $, @ or % holds what it is assigned', int-lists(:n(60)), -> $l { my %want = $l.map({ "k$_" => $_ });
    ('$' => same((my $ = $l.elems), $l.elems), '@' => alike((my @ = $l.list), [$l.list]), '%' => alike((my % = %want.pairs), %want)) };
law 'every anonymous variable is a new one', @ints, -> $x { my @ = $x, 2, 3; my % = a => $x; my & = { $_ - 5 }; my $ = $x;
    ('@' => alike((my @), []), '%' => alike((my %), {}), '&' => (my &) === Callable, '$' => !(my $).defined) };

# ---- without a sigil ----

law 'a sigilless variable in a declaration is its value for good', @two, -> $x, $y { my \alone = $x; my (\one) = $x; my ($var, \two) = $x, $y; my (\three, \four) = $x, $y; my (\five, \six) := $x, $y; my \bound := $y; $var = 0;
    ('alone' => equal(alone, $x) && equal(one, $x) && equal(bound, $y), 'with a variable' => equal(two, $y) && equal($var, 0), 'several' => alike((three, four), ($x, $y)), 'bound' => alike((five, six), ($x, $y)),
     'cannot be assigned' => throws-a({ one = 2 }) && throws-a({ two = 4 }) && throws-a({ four = 4 }) && throws-a({ alone = 4 }), 'the same after' => alike((one, two, four), ($x, $y, $y))) };
law 'a sigilless variable in a declaration needs a value', ('my (\a)', 'my (\a, \b)', 'my \a', 'my ($x, \b)').list, -> $p { throws-a({ EVAL $p }, X::Syntax::Term::MissingInitializer) };
law 'a nested declaration of sigilless variables takes a nested list apart', (':=', '=').list, -> $op { alike(EVAL("my (\\d, (\\e, (\\f, (\\g, \\h)))) $op 1, (2, (3, (4, 5))); (d, e, f, g, h)"), (1, 2, 3, 4, 5)) };

# ---- our ----

law 'an our variable is known by its short name in its own block only, and by its full name everywhere', (1,), -> $ {
    my $got = EVAL q:to/END/;
        my @short; my @full;
        package Outer::LawBox {
            our $own = 8;
            { our $deep = 9 }
            @short.push: (try { EVAL '$own' });
            { @short.push: ?(try { EVAL '$deep'; 1 }); @full.push: $Outer::LawBox::deep;
              package Child { @short.push: ?(try { EVAL '$deep'; 1 }); @full.push: $Outer::LawBox::deep } }
            @full.push: $Outer::LawBox::deep;
        }
        @short.push: ?(try { EVAL '$own'; 1 }); @full.push: $Outer::LawBox::own;
        (@short, @full)
        END
    ('in its block, a sibling, a child package, outside' => alike($got[0], [8, False, False, False]), 'by the full name' => alike($got[1], [9, 9, 9, 8])) };

done-laws;
