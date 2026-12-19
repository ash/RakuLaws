# Laws behind roast/S02-types/capture.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(100), :max(5));
my @names = lists-of(<a b c d e>, :n(100), :max(4));
my @both  = pairs-of(@lists, @names, :n(300));
sub cap($pos, $names) { my %n = $names.unique.map({ $_ => .ord }); \(|$pos, |%n) }

law 'a Capture holds its positionals and its nameds', @both, -> $p, $n { my $c = cap($p, $n);
    ('type' => $c ~~ Capture, 'list' => alike($c.list.List, $p.List), 'hash' => alike($c.hash.keys.sort.List, $n.unique.sort.List), 'elems' => equal($c.elems, $p.elems),
     'each' => so((^$p).map({ $c[$_] === $p[$_] }).all) && so($n.map({ $c{$_} == .ord }).all), 'Bool' => ?$c === ($p.elems + $n.unique.elems > 0)) };
law 'keys, values, kv and pairs: positions first, then names', @both, -> $p, $n { my $c = cap($p, $n);
    ('keys' => alike($c.keys.head($p.elems).List, (^$p.elems).List) && equal($c.keys.elems, $p.elems + $n.unique.elems),
     'values' => alike($c.values.head($p.elems).List, $p.List), 'pairs' => equal($c.pairs.elems, $c.keys.elems), 'antipairs' => equal($c.antipairs.elems, $c.keys.elems)) };
law 'a Capture flattened into a call binds as written', @both, -> $p, $n { my $c = cap($p, $n); my sub f(*@pos, *%named) { (@pos.List, %named.keys.sort.List) }
    alike(f(|$c), ($p.List, $n.unique.sort.List)) };
law 'a call\'s arguments can be taken as a Capture and passed on', @both, -> $p, $n { my sub inner(*@pos, *%named) { @pos.sum + %named.values.sum }
    my sub outer(|c) { inner(|c) }; my sub sig(|c) { c }
    my %n = $n.unique.map({ $_ => .ord });
    equal(outer(|$p, |%n), $p.sum + %n.values.sum) && alike(sig(|$p, |%n), cap($p, $n)) };
law 'captures of the same parts are eqv; .raku round trips', @both, -> $p, $n { use MONKEY-SEE-NO-EVAL; my $c = cap($p, $n);
    alike(cap($p, $n), $c) && alike(EVAL($c.raku), $c) && alike($c.Capture, $c) };
law 'a pair in parentheses is positional in a Capture, a bare one named', pairs-of(<a b c>, (0 .. 9).list), -> $k, $v {
    my $pos = \(($k => $v)); my $nam = \(|%($k => $v)); my $lit = \(:a($v)); my $quoted = \('a' => $v);
    ('pos' => $pos.elems == 1 && $pos.hash.elems == 0 && $pos[0] eqv ($k => $v), 'named' => $nam.elems == 0 && $nam{$k} == $v,
     'literal' => $lit.elems == 0 && $lit<a> == $v, 'quoted' => $quoted.elems == 1) };
law 'a list becomes a Capture of positionals, a hash one of nameds', @both, -> $p, $n { my %h = $n.unique.map({ $_ => 1 });
    alike($p.List.Capture, \(|$p)) && alike(%h.Capture, \(|%h)) && equal($p.List.Capture.elems, $p.elems) && equal(%h.Capture.hash.elems, %h.elems) };
law 'a Capture smart-matches the signatures it binds to', @lists, -> $p { my $c = \(|$p);
    ($c ~~ :(*@)) && (($c ~~ :($x)) === ($p.elems == 1)) && (($c ~~ :($x, $y)) === ($p.elems == 2)) && (($c ~~ :($x?, $y?)) === ($p.elems <= 2)) && (($c ~~ :()) === ($p.elems == 0)) };
law 'a Capture keeps the containers it was given', (0 .. 20).list, -> $n { my $x = $n; my $c = \($x, :named($x)); $c[0]++; $c<named>++;
    equal($x, $n + 2) && !(try { \(1)[0] = 2; 1 }) };
law 'unpacking a Capture in a signature',         @lists.grep(*.elems >= 2).list, -> $p { my sub f(|c ($head, *@rest)) { ($head, +@rest) }; my sub g(Capture $c) { $c.elems }
    alike(f(|$p), ($p[0], $p.elems - 1)) && equal(g(\(|$p)), $p.elems) };
law 'a nested Capture is one positional',         @lists, -> $p { my $c = \(\(|$p), 1); $c.elems == 2 && $c[0] ~~ Capture && equal($c[0].elems, $p.elems) };
law 'a Capture can be bound to a signature with :( ) := ', @lists.grep(*.elems == 2).list, -> $p { my ($a, $b); :($a, $b) := \(|$p); same($a, $p[0]) && same($b, $p[1]) };

table 'capture-gist', (\(), \(1), \(1, 2), \(:a), \(1, :a(2)), \((1, 2)), \([1, 2], 'x'), \(\(1))), -> $c { $c.gist ~ ' | ' ~ $c.raku };

done-laws;
