# Laws behind roast/S02-names/identifier.t, name.t and bare-sigil.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

# Identifiers: alphabetic segments joined by a hyphen or an apostrophe.
my @letters = flat 'a' .. 'z', 'A' .. 'Z', '_', 'é', 'Ж';
sub segment(:$digits = True) { one-of(@letters) ~ (^rnd(4)).map({ $digits && rnd(4) == 0 ?? rnd(10) !! one-of(@letters) }).join }
my @idents = (^150).map({ 'i' ~ (^(1 + rnd(3))).map({ segment() }).join(one-of(('-', "'", '-'))) }).unique.list;
my @joined = @idents.grep({ .contains('-') || .contains("'") }).list;
my @iv = pairs-of(@idents, (0 .. 99).list, :n(200));
my @two = pairs-of((0 .. 99).list, (0 .. 99).list, :n(150));

law 'hyphens and apostrophes between letters are part of a name', @iv, -> $n, $v {
    ('$' => equal(EVAL("my \$$n = $v; \$$n"), $v), '@' => equal(EVAL("my \@$n = $v, 1; \@{$n}[0]"), $v), 'sub' => equal(EVAL("sub $n \{ $v \}; {$n}()"), $v),
     'sub arg' => equal(EVAL("sub $n (\$x) \{ \$x + 1 \}; {$n}($v)"), $v + 1), 'named' => equal(EVAL("sub f(:\$$n) \{ \$$n \}; f($n => $v)"), $v),
     'colon pair' => equal(EVAL("sub f(:\$$n) \{ \$$n \}; f(:{$n}($v))"), $v), 'method' => equal(EVAL("my class K \{ method $n \{ $v \} \}; K.$n"), $v),
     'key' => str-is(EVAL("($n => $v).key"), $n), 'constant' => equal(EVAL("my constant $n = $v; $n"), $v), 'term' => equal(EVAL("my \\$n = $v; $n"), $v)) };
law 'the name of a variable or routine is the identifier as written', @iv, -> $n, $v {
    ('$' => str-is(EVAL("my \$$n = $v; \$$n.VAR.name"), '$' ~ $n), '@' => str-is(EVAL("my \@$n; \@$n.VAR.name"), '@' ~ $n), '%' => str-is(EVAL("my \%$n; \%$n.VAR.name"), '%' ~ $n),
     '&' => str-is(EVAL("my \&$n; \&$n.VAR.name"), '&' ~ $n), 'sub' => str-is(EVAL("sub $n \{ \}; \&$n.name"), $n), 'typed' => str-is(EVAL("my Int \$$n = $v; \$$n.VAR.name"), '$' ~ $n),
     'after assignment' => str-is(EVAL("my \$$n; \$$n = $v; \$$n++; \$$n.VAR.name"), '$' ~ $n)) };
law 'a hyphen before a digit or a sigil is a minus, with spaces or not', @two, -> $a, $b { my ($x, $y) = $a, $b;
    ('$x-1' => equal(EVAL("\$x-$b"), $a - $b), '$x-$y' => equal(EVAL('$x-$y'), $a - $b), '$x - $y' => equal(EVAL('$x - $y'), $a - $b), '$x -$y' => equal(EVAL('$x -$y'), $a - $b),
     '$x- $y' => equal(EVAL('$x- $y'), $a - $b), 'x-y' => !(try EVAL('$x-y')).defined) };
law 'a name with a hyphen is one name: $a-b is not $a - b', @two, -> $a, $b { EVAL("my \$p = $a; my \$q = $b; my \$p-q = 7; (\$p-q, \$p - \$q)") eqv (7, $a - $b) };
law 'a name cannot end in a hyphen or apostrophe, nor have a digit right after one', @iv, -> $n, $v {
    ('ends -' => !(try EVAL("sub {$n}- (\$x) \{ 1 \}; 1")).defined, "ends '" => !(try EVAL("my \${$n}' = 1; 1")).defined,
     '-digit' => !(try EVAL("sub {$n}-$v (\$x) \{ 1 \}; 1")).defined, '--' => !(try EVAL("my \${$n}--x = 1; 1")).defined) };
law 'a keyword followed by a hyphen or apostrophe starts an ordinary name', <if unless while until for given when do loop redo last next my our sub method class try gather say return not so and or>, -> $kw {
    ('sub -' => str-is(EVAL("sub {$kw}-check \{ '{$kw}-check' \}; {$kw}-check()"), "{$kw}-check"), "sub '" => str-is(EVAL("sub {$kw}'s \{ 'yes' \}; {$kw}'s()"), 'yes'),
     'variable' => equal(EVAL("my \${$kw}-x = 5; \${$kw}-x"), 5), 'no parens' => str-is(EVAL("sub {$kw}-check \{ 'called' \}; {$kw}-check"), 'called')) };
law 'a sub named as a keyword can be called with parentheses', <loop if do last next redo>, -> $kw { equal(EVAL("sub $kw\(\$x) \{ \$x + 1 \}; $kw\(5)"), 6) };
law "don't and friends are subs like any other",      @two, -> $a, $b { sub don't($x) { !$x }; sub isn't($x, $y) { $x != $y }; don't($a) === !$a && isn't($a, $b) === ($a != $b) };

# ---- no name at all (bare-sigil.t) ----
law 'my $, my @ and my % declare anonymous variables', (0 .. 60).list, -> $v {
    ('$' => equal((my $ = $v), $v), '@' => (my @ = $v, 2).elems == 2, '%' => (my % = a => $v)<a> == $v, 'bare' => ((my $) === Any) && (my @).elems == 0) };
law 'an anonymous state scalar keeps its value between calls', (1 .. 30).list, -> $n {
    my &f = sub { ++state $ }; my &g = sub { ++state $ = 3 }; my &h = sub { $++ };
    alike((f() xx $n).List, (1 .. $n).List) && alike((g() xx $n).List, (4 .. $n + 3).List) && alike((h() xx $n).List, (^$n).List) };
law 'an anonymous state array grows between calls',    (1 .. 30).list, -> $n { my &d = sub { state $i = 0; (state @).push($i++) }; my @last = (d() xx $n).tail.list; alike(@last, [^$n]) };
law 'each anonymous variable is its own',              (1 .. 30).list, -> $n { my &two = sub { ($++, $++) }; alike((two() xx $n).tail, ($n - 1, $n - 1)) };

done-laws;
