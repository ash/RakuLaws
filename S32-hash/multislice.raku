# Laws behind roast/S32-hash/multislice-6e.t and hyperslice.t
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Hashes of hashes of hashes, generated as lists of paths ('a.c.b'), so that a domain value is
# written the same way on every implementation. The leaf of the n-th path is n.
my @names = <a b c>;
my @trees = flat ['a.a.a'].item, (^80).map({ [ (^(1 + rnd(8))).map({ (one-of(@names), one-of(@names), one-of(@names)).join('.') }).unique ].item });
sub tree($paths) { my %h; my $n = 0; for @$paths { my ($x, $y, $z) = .split('.'); %h{$x}{$y}{$z} = ++$n }; %h }
sub leaf($paths, $x, $y, $z) { my $at = $paths.first("$x.$y.$z", :k); $at.defined ?? $at + 1 !! Nil }

# A tree and three keys, each one of the names or a key no tree has.
my @at = (^300).map({ (one-of(@trees), one-of(<a b c q>), one-of(<a b c q>), one-of(<a b c q>)) });
my @inside = (^200).map({ my $t = one-of(@trees); ($t, |one-of($t).split('.')) });

# ---- one element ----

law '%h{x;y;z} is %h{x}{y}{z}',                   @inside, -> $t, $x, $y, $z { my %h = tree($t);
    ('three' => %h{$x;$y;$z} === %h{$x}{$y}{$z}, 'leaf' => %h{$x;$y;$z} === leaf($t, $x, $y, $z), 'two' => %h{$x;$y} === %h{$x}{$y}) };
law 'a path that is not there gives Any and creates nothing', @at, -> $t, $x, $y, $z { my %h = tree($t); my $v = leaf($t, $x, $y, $z); my $got = %h{$x;$y;$z};
    ('value' => $v.defined ?? $got === $v !! $got === Any, 'unchanged' => alike(%h, tree($t))) };
law 'assigning to %h{x;y;z} assigns to %h{x}{y}{z}, making the path', @at, -> $t, $x, $y, $z { my %a = tree($t); my %b = tree($t);
    my $got = (%a{$x;$y;$z} = 999); %b{$x}{$y}{$z} = 999; ('returned' => $got === 999, 'hash' => alike(%a, %b)) };
law ':exists says whether the whole path is there', @at, -> $t, $x, $y, $z { my %h = tree($t); my $in = leaf($t, $x, $y, $z).defined;
    ('exists' => (%h{$x;$y;$z}:exists) === $in, '!exists' => (%h{$x;$y;$z}:!exists) === !$in, 'unchanged' => alike(%h, tree($t))) };
law ':k, :kv, :p and :v name an element by all its keys', @at, -> $t, $x, $y, $z { my %h = tree($t); my $v = leaf($t, $x, $y, $z); my $in = $v.defined;
    ('k' => $in ?? alike(%h{$x;$y;$z}:k, ($x, $y, $z)) !! !(%h{$x;$y;$z}:k).defined,
     'kv' => alike(%h{$x;$y;$z}:kv, $in ?? (($x, $y, $z), $v) !! ()),
     'p' => $in ?? alike(%h{$x;$y;$z}:p, Pair.new(($x, $y, $z), $v)) !! !(%h{$x;$y;$z}:p).defined,
     'v' => $in ?? (%h{$x;$y;$z}:v) === $v !! !(%h{$x;$y;$z}:v).defined) };
law ':exists with :kv and :p',                    @at, -> $t, $x, $y, $z { my %h = tree($t); my $in = leaf($t, $x, $y, $z).defined;
    ('kv' => alike(%h{$x;$y;$z}:exists:kv, $in ?? (($x, $y, $z), True) !! ()),
     'p' => $in ?? alike(%h{$x;$y;$z}:exists:p, Pair.new(($x, $y, $z), True)) !! !(%h{$x;$y;$z}:exists:p).defined) };
law ':delete returns the leaf and deletes as the nested form does', @at, -> $t, $x, $y, $z { my %a = tree($t); my %b = tree($t);
    my $v = leaf($t, $x, $y, $z); my $got = %a{$x;$y;$z}:delete; %b{$x}{$y}{$z}:delete if $v.defined;
    ('returned' => $v.defined ?? $got === $v !! !$got.defined, 'hash' => alike(%a, %b), 'gone' => (%a{$x;$y;$z}:exists) === False) };
law ':delete:exists, :delete:k and :delete:p',    @at, -> $t, $x, $y, $z { my %a = tree($t); my %b = tree($t); my %c = tree($t); my %d = tree($t);
    my $v = leaf($t, $x, $y, $z); my $in = $v.defined; my $e = %a{$x;$y;$z}:delete:exists; my $key = %b{$x;$y;$z}:delete:k; my $p = %d{$x;$y;$z}:delete:p; %c{$x;$y;$z}:delete;
    ('exists' => $e === $in, 'k' => $in ?? alike($key, ($x, $y, $z)) !! !$key.defined, 'p' => $in ?? alike($p, Pair.new(($x, $y, $z), $v)) !! !$p.defined,
     'deleted' => alike(%a, %c) && alike(%b, %c) && alike(%d, %c)) };

# ---- Whatever and lists of keys ----

law 'a * runs over every key of a level',         @inside, -> $t, $x, $y, $z { my %h = tree($t);
    ('last' => alike(%h{$x;$y;*}.sort.List, %h{$x}{$y}.values.sort.List),
     'middle' => alike(%h{$x;*;$z}.List, %h{$x}.values.map({ $_{$z} }).List),
     'all' => alike(%h{*;*;*}.sort.List, (1 .. $t.elems).List)) };
law 'lists of keys give every combination, the last key fastest, Any where there is nothing', @inside, -> $t, $x, $y, $z { my %h = tree($t);
    my @x = 'a', $x; my @y = $y, 'b'; my @z = $z, 'c', 'a';
    alike(%h{@x;@y;@z}.List, (@x X @y X @z).map(-> ($p, $q, $r) { leaf($t, $p, $q, $r) // Any }).List) };
law 'adverbs over a * give one entry for each element', @inside, -> $t, $x, $y, $z { my %h = tree($t); my @mid = %h{$x}.keys.grep({ %h{$x}{$_}{$z}:exists });
    ('k' => alike((%h{$x;*;$z}:k).List, @mid.map({ ($x, $_, $z) }).List),
     'v' => alike((%h{$x;*;$z}:v).List, @mid.map({ %h{$x}{$_}{$z} }).List),
     'kv' => alike((%h{$x;*;$z}:kv).List, @mid.map({ |(($x, $_, $z), %h{$x}{$_}{$z}) }).List),
     'p' => alike((%h{$x;*;$z}:p).List, @mid.map({ Pair.new(($x, $_, $z), %h{$x}{$_}{$z}) }).List)) };

# ---- %h{**}: every leaf, however deep ----

law '{**}:v is every leaf',                       @trees, -> $t { my %h = tree($t); alike((%h{**}:v).sort.List, (1 .. $t.elems).List) };
law '{**}:k is the last key of every leaf',       @trees, -> $t { my %h = tree($t); alike((%h{**}:k).sort.List, $t.map(*.split('.')[2]).sort.List) };
law '{**}:kv is :k and :v in step',               @trees, -> $t { my %h = tree($t);
    alike((%h{**}:kv).List, ((%h{**}:k) Z (%h{**}:v)).flat.List) && so all((%h{**}:kv).map(-> $k, $v { $t[$v - 1].ends-with(".$k") })) };
law '{**}:deepk is the whole path of every leaf', @trees, -> $t { my %h = tree($t);
    alike((%h{**}:deepk).map(*.join('.')).sort.List, $t.sort.List) && so all((%h{**}:deepk).map(*.elems == 3)) };
law '{**}:deepkv gives each path with its leaf',  @trees, -> $t { my %h = tree($t);
    ('pairs' => alike((%h{**}:deepkv).map(-> @k, $v { @k.join('.') => $v }).sort(*.value).List, $t.kv.map(-> $i, $p { $p => $i + 1 }).List),
     'in step' => alike((%h{**}:deepkv).map(-> @k, $v { $v }).List, (%h{**}:v).List)) };
law '{||path} reads the leaf a :deepkv path names', @trees, -> $t { my %h = tree($t);
    so all((%h{**}:deepkv).map(-> $deepkey, $value { %h{||$deepkey} === $value })) };
law '{||path} is the path written out',           @at, -> $t, $x, $y, $z { my %h = tree($t); my @path = $x, $y, $z; my $v = leaf($t, $x, $y, $z);
    ('value' => $v.defined ?? %h{||@path} === $v !! !%h{||@path}.defined, 'exists' => (%h{||@path}:exists) === $v.defined, 'unchanged' => alike(%h, tree($t))) };
law '{**}:tree visits every node, a hash before what is in it', @trees, -> $t { my %h = tree($t);
    my @seen = (%h{**}:tree).map(-> $k, $v { $k => $v }); my $nodes = $t.map({ my @p = .split('.'); |(@p[0], @p[0, 1].join('.'), $_) }).unique.elems;
    ('count' => equal(+@seen, $nodes), 'leaves' => alike(@seen.map(*.value).grep(Int).sort.List, (1 .. $t.elems).List),
     'subtrees' => so all(@seen.grep({ .value ~~ Hash }).map({ .value.elems > 0 }))) };

# ---- all of it together ----

# The answer that a multislice with adverbs should give: one entry for each path its levels name, in order.
# A level is one key, a list of keys, or * for all there are. Nothing is there below what is not there.
my @said = |(('', ':!delete', ':delete', ':delete(True)', ':delete(False)') X~ ('', ':k', ':v', ':kv', ':p', ':exists', ':exists:kv', ':exists:p')), ':!exists';
my %code = EVAL 'use v6.e.PREVIEW; Map.new(' ~ @said.map({ "'$_' => -> \\h, \\x, \\y, \\z \{ h\{x<>;y<>;z<>\}$_ \}" }).join(",\n") ~ ')';
sub named($node, $level) { $level ~~ Whatever ?? ($node ~~ Associative ?? $node.keys.sort.List !! ()) !! $level ~~ List ?? $level !! ($level,) }
sub shown(Mu $x) { $x ~~ Pair ?? $x.key.join('.') ~ ' => ' ~ $x.value.raku !! $x<>.raku }
sub paths-of(%h, $x, $y, $z) { named(%h, $x).map(-> $a { my $n = %h{$a}; |named($n, $y).map(-> $b { my $m = $n ~~ Associative ?? $n{$b} !! Any; |named($m, $z).map(-> $c { ($a, $b, $c) }) }) }).eager.List }
sub holds($t, $x, $y, $z, $text) { my %h = tree($t); my %m = tree($t); my @paths = paths-of(%m, $x, $y, $z); my $one = !($x | $y | $z ~~ Whatever | List);
    my $exists = $text.contains('!exists') ?? False !! $text.contains('exists') ?? True !! Any; my $form = $text.comb(/ ':' <( kv | k | v | p )> » /)[0] // '';
    my @want = @paths.map(-> $p { my $v = leaf($t, |$p); my $in = $v.defined; my $s = $exists.defined ?? $in === $exists !! $v // Any;
        $form eq '' ?? ($s,) !! !$in ?? () !! $form eq 'k' ?? ($p,) !! $form eq 'v' ?? ($s,) !! $form eq 'kv' ?? ($p, $s) !! (Pair.new($p, $s),) }).map(*.item).eager.List;
    my $gone = False; if $text ~~ / ':delete' [ <!before '('> | '(T' ] / { for @paths -> ($a, $b, $c) { %m{$a}{$b}{$c}:delete if leaf($t, $a, $b, $c).defined }; $gone = True };
    my Mu $got := %code{$text}(%h, $x, $y, $z); $got := $got.grep(*.defined).List if $gone && !$one && $text !~~ / 'exists' /; @want = @want.grep({ !.elems || .[0].defined }) if $gone; my $left = alike(%h, %m);
    $one ?? ('answer' => ($form eq 'kv' ?? alike($got.List, @want[0].List) !! @want && @want[0].elems ?? alike($got<>, @want[0][0]) !! !$got.defined), 'left' => $left)
         !! ('answer' => alike(($form eq 'kv' ?? $got.rotor(2).map({ .[0].join('.') ~ ' ' ~ .[1].raku }) !! $got.map({ shown($_ // Any) })).sort.List, @want.grep(*.elems).map({ $form eq 'kv' ?? .[0].join('.') ~ ' ' ~ .[1].raku !! shown(.[0] // Any) }).sort.List), 'left' => $left) }
my sub level($way) { $way == 0 ?? one-of(<a b c q>) !! $way == 1 ?? * !! <a b c q>.grep({ rnd(2) }).eager.List || ('b',) }
law 'every adverb, with one key, a list of keys or a * at every level', (@said X (^12)).map({ (one-of(@trees), level(rnd(3)), level(rnd(3)), level(rnd(3)), .[0]) }).List, &holds;
my @lists = (^120).map({ (one-of(@trees), |(^3).map({ <a b c q>.grep({ rnd(2) }).eager.List || ('c',) }).eager) }).List;
law 'a list assigned to a multislice fills the paths in order, and :delete gives it back', @lists, -> $t, $x, $y, $z { my %h = tree($t); my %m = tree($t); my @p = ($x.list X $y.list X $z.list); my @v = 101 .. 100 + @p;
    my @got = (%h{$x<>;$y<>;$z<>} = @v).List; for @p Z @v -> (($a, $b, $c), $v) { %m{$a}{$b}{$c} = $v }; my $filled = alike(%h, %m); my $levels := ($x<>, $y<>, $z<>); my $path = alike(%h{||$levels}.List, @v.List);
    my %g = tree($t); %g{||$levels} = @v; my $same = alike(%g, %m); my @back = (%h{$x<>;$y<>;$z<>}:delete).List; %g{||$levels}:delete; for @p -> ($a, $b, $c) { %m{$a}{$b}{$c}:delete };
    ('returned' => alike(@got.List, @v.List), 'filled' => $filled, '|| reads' => $path, '|| fills' => $same, 'given back' => alike(@back.List, @v.List), 'left' => alike(%h, %m), '|| left' => alike(%g, %m)) };

done-laws;
