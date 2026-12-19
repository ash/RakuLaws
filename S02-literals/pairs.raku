# Laws behind roast/S02-literals/pairs.t, pair-boolean.t and adverbs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @keys   = words-domain(:n(60)).grep({ $_ ne 'k' }).list;
my @ints   = ints(:n(50));
my @kv     = pairs-of(@keys, @ints, :n(200));
my @words  = lists-of(words-domain(:n(30)), :n(60), :max(4)).grep(*.elems >= 2).list;

# ---- every spelling of a pair ----
law ':k(v), k => v and "k" => v are the same Pair', @kv, -> $k, $v { my $want = Pair.new($k, $v);
    (':k(v)' => alike(EVAL(":{$k}($v)"), $want), 'k => v' => alike(EVAL("$k => $v"), $want), "'k' => v" => alike(EVAL("'$k' => $v"), $want),
     '(k) => v' => alike(EVAL("('$k') => $v"), $want), 'Pair.new' => alike(EVAL("Pair.new('$k', $v)"), $want)) };
law ':k is k => True and :!k is k => False',        @keys, -> $k { alike(EVAL(":$k"), $k => True) && alike(EVAL(":!$k"), $k => False) };
law ':5k is k => 5',                                pairs-of(@keys, naturals(:n(50)), :n(200)), -> $k, $n { alike(EVAL(":{$n}{$k}"), $k => $n) };
law ':k<word> is k => "word" and :k<a b> is k => <a b>', pairs-of(@keys, @words, :n(150)), -> $k, $w {
    alike(EVAL(":{$k}<$w[0]>"), $k => $w[0]) && alike(EVAL(":{$k}<$w.join(' ')>"), $k => $w.List) };
law ':k[...] holds an Array and :k{...} a Hash or a Block', @kv, -> $k, $v {
    ('[]' => alike(EVAL(":{$k}[$v, 1]"), $k => [$v, 1]), '{}' => alike(EVAL(":{$k}\{ a => $v \}"), $k => { a => $v }),
     'block' => EVAL(":{$k}\{ $v + 1 \}").value ~~ Callable && equal(EVAL(":{$k}\{ $v + 1 \}").value.(), $v + 1)) };
law ':$name is name => $name, for every sigil',     @ints, -> $v { my $name = $v; my @name = $v, 1; my %name = a => $v; my &name = { $v };
    ('$' => alike((:$name), (name => $v)), '@' => alike((:@name).value, @name) && (:@name).key eq 'name', '%' => alike((:%name).value, %name), '&' => (:&name).value.() == $v) };
law 'adjacent colon pairs are a list of pairs',     @kv, -> $k, $v { alike(EVAL("(:{$k}($v) :k :!z)"), ($k => $v, k => True, z => False)) };
law 'the key of k => v is a Str even when it looks like something else', ('if', 'for', 'my', 'sub', 'say', 'Int', 'q', 'x', 'True', 'self', 'pi', 'e', 'now', 'i', 'Nil'), -> $k {
    my $p = EVAL("($k => 1)"); $p.key.WHAT === Str && $p.key eq $k };

# ---- what a pair is ----
law 'key and value',                                @kv, -> $k, $v { my $p = $k => $v;
    ('key' => $p.key eq $k, 'value' => same($p.value, $v), 'kv' => alike($p.kv.List, ($k, $v)), 'elems' => equal($p.elems, 1), 'pairs' => alike($p.pairs.List, ($p,))) };
law 'a Pair is always true',                        (flat @ints, 0, '', False, Nil, Any), -> $v { ?(k => $v) && ((k => $v) ?? True !! False) === True && so (:k($v)) };
law 'Pair.raku EVALs back to the Pair',             (|@kv, |pairs-of(('a b', '1', '', 'é', "q'q"), @ints, :n(40))), -> $k, $v { alike(($k => $v).raku.EVAL, $k => $v) };
law 'pairs with other things as keys and values round-trip too', @ints, -> $v {
    alike(($v => 'x').raku.EVAL, $v => 'x') && alike(('k' => ('a' => $v)).raku.EVAL, 'k' => ('a' => $v)) && alike(((Int) => $v).raku.EVAL, (Int) => $v) };
law '=> is right associative',                      @kv, -> $k, $v { my $p = EVAL("a => $k => $v"); $p.key eq 'a' && alike($p.value, $k => $v) };
law 'a pair in a hash is one entry',                @kv, -> $k, $v { my %h = :a(1), $k => $v; equal(%h{$k}, $v) && equal(%h.elems, $k eq 'a' ?? 1 !! 2) };

# ---- named or positional ----
sub named(:$a, *@rest, *%others) { "named={$a // 'none'} positional={+@rest} others={%others.keys.sort.join(',')}" }
law 'a pair written in the argument list is a named argument', @ints, -> $v {
    my $want = "named=$v positional=0 others=";
    ('a => v' => named(a => $v) eq $want, ':a(v)' => named(:a($v)) eq $want, '|%h' => named(|%(a => $v)) eq $want, '|pair' => named(|(a => $v)) eq $want) };
law 'a quoted key, a parenthesised pair or a pair in a variable is positional', @ints, -> $v { my $p = a => $v;
    my $want = 'named=none positional=1 others=';
    ('"a" => v' => named('a' => $v) eq $want, '(a => v)' => named((a => $v)) eq $want, '(:a(v))' => named((:a($v))) eq $want, '$p' => named($p) eq $want) };
law ':a and :!a pass True and False',               [1], -> $ { named(:a) eq 'named=True positional=0 others=' && named(:!a) eq 'named=False positional=0 others=' };
law 'an adverb may follow the closing parenthesis', @ints, -> $v { (named(1):a($v)) eq "named=$v positional=1 others=" && (named(1, 2):z) eq 'named=none positional=2 others=z' };
law 'the last of repeated named arguments wins',    pairs-of(@ints, @ints, :n(100)), -> $v, $w { named(:a($v), :a($w)) eq "named=$w positional=0 others=" };

table 'pairs', (':a', ':!a', ':a(1)', ':a<b>', ':a<b c>', ':a[1,2]', ':a{b => 1}', ':42a', ':a(:b)', '(:a :b)', ':a.raku', '(:!a).raku', '(a => 1).raku', '("a b" => 1).raku', '(1 => 2).raku',
    '(a => 1 => 2).raku', '((a => 1) => 2).raku', '(:a(1)).gist', '(:a).Str', ':a()', ':a[]', ':a<>', ':!a(1)', ':0a', ':00a', ':a(1,2)', ':a(1).WHAT', '(:a) eqv (:a)', '(:a) === (:a)',
    ':๔߂nd', ':a«b c»', ':a<1>', ':a<1 2>', '(a => 1, b => 2).raku', '(:a(1)).antipair', '(a => (1,2)).value.raku', '(:a).value.WHAT', '(Nil => 1).raku', '((Any) => 1).raku'),
    -> $s { EVAL $s };

done-laws;
