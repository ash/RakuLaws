# Laws behind roast/S06-signature/unpack-array.t, unpack-object.t, tree-node-parameters.t and outside-subroutine.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints  = flat small-ints(:max(9)), ints(:n(40));
my @lists = int-lists;

law 'an array unpacks into as many parameters as it has elements, or not at all', @lists, -> @l {
    my sub three([$a, $b, $c])       { "$a $b $c" }
    my sub upto([$a, $b?, $c?])      { ($a, $b, $c).grep(*.defined).join(' ') }
    my sub head([$a, *@r])           { "$a|{@r.join(' ')}" }
    my sub gists([$a, $b?, $c?])     { "$a|$b.gist()|$c.gist()" }
    my sub after($x, [$y, *@z])      { "$x|$y|" ~ @z.join(';') }
    my sub lives(&f) { !exception-of({ f(@l) }).defined }
    ('exact' => (@l == 3 ?? same-str(three(@l), @l.join(' ')) !! !lives(&three)), 'optional' => (1 <= @l <= 3 ?? same-str(upto(@l), @l.join(' ')) !! !lives(&upto)),
     'head and tail' => (@l ?? same-str(head(@l), "@l[0]|{@l.skip.join(' ')}") !! !lives(&head)),
     'what is not there' => (1 <= @l <= 3 ?? same-str(gists(@l), (|@l, '(Any)', '(Any)').head(3).join('|')) !! !lives(&gists)), 'a slice' => (@l < 3 || same-str(three(@l[0 .. 2]), "@l[0] @l[1] @l[2]")),
     'after another parameter' => (@l ?? same-str(after(1, @l), "1|@l[0]|{@l.skip.join(';')}") !! throws-a({ after(1, @l) }))) };
law 'a named array is there next to its parts', @lists.grep(*.elems).list, -> @l {
    my sub f($x, @a [$h, *@t]) { "$x {@a.elems} $h {@t.elems}" }
    same-str(f(7, @l), "7 {+@l} @l[0] {@l - 1}") };
law 'quicksort by unpacking, as a sub and as a multi', (|@lists, (4, 2, 3, 4)).List, -> @l {
    my sub only([$p?, *@r])       { $p.defined ?? (|only(@r.grep(* <= $p)), $p, |only(@r.grep(* > $p))) !! () }
    my multi many([])             { () }
    my multi many([$p, *@r])      { (|many(@r.grep(* <= $p)), $p, |many(@r.grep(* > $p))) }
    alike(only(@l).List, @l.sort.List) && alike(many(@l).List, @l.sort.List) };
law 'unpacking goes as deep as it is written', triples-of(@ints, @ints, @ints, :n(100)), -> $a, $b, $c {
    my sub f([$x, [$y, [$z]]]) { "$x $y $z" }
    my sub g([[$x, $y], *@r]) { "$x $y {@r.join(' ')}" }
    same-str(f([$a, [$b, [$c]]]), "$a $b $c") && same-str(g((($a, $b), $c)), "$a $b $c") };
law 'a for loop unpacks each element', pairs-of(@lists, @lists, :n(80)), -> @a, @b {
    my @pairs = (@a Z @b).map(*.List);
    my @sums;
    for @pairs -> [$x, $y] { @sums.push($x + $y) }
    my @also = @pairs.map(-> ($x, $y) { $x + $y });
    alike(@sums, [@a Z+ @b]) && alike(@also, [@a Z+ @b]) };
law 'a hash unpacks by name; names left over need *%', pairs-of(@ints, @ints, :n(80)), -> $l, $r {
    my sub f(%h (:$left, :$right, *%rest)) { "$left $right {%rest.keys.sort.join(',')} {+%h}" }
    my sub g(% (:$left, :$right)) { "$left $right" }
    ('exact' => same-str(g({ left => $l, right => $r }), "$l $r"), 'more' => same-str(f({ left => $l, right => $r, a => 0, b => 0 }), "$l $r a,b 4"),
     'more without *%' => throws-a({ g({ left => $l, right => $r, a => 0 }) })) };

# Objects unpack by their public attributes.
my class Point { has $.x; has $.y }
my class Tree  { has $.value; has $.left; has $.right }
law 'an object unpacks by its attributes', pairs-of(@ints, @ints, :n(80)), -> $x, $y {
    my sub f(Point $p (:$x, :$y)) { ($x, $y, $p.x) }
    my sub g($ (:$y, *%)) { $y }
    my $p = Point.new(:$x, :$y);
    alike(f($p), ($x, $y, $x)) && g($p) === $y };
law 'a Pair unpacks into key and value', pairs-of(words-domain(:n(30)), @ints, :n(80)), -> $k, $v {
    my sub f((:$key, :$value)) { "$key $value" }
    my multi t((Int :$value, *%)) { 'Int' }
    my multi t((Str :$value, *%)) { 'Str' }
    my $seen = '';
    for ($k => $v,) -> (:$key, :$value) { $seen = "$key $value" }
    ('sub' => same-str(f(($k => $v)), "$k $v"), 'for' => same-str($seen, "$k $v"), 'by type' => same-str(t(($k => $v)), 'Int') && same-str(t(($k => ~$v)), 'Str')) };
law 'a tree sort that takes its nodes apart in the signature', @lists, -> @l {
    my sub insert($t, $v) { !$t.defined ?? Tree.new(value => $v) !! $v < $t.value
        ?? Tree.new(value => $t.value, left => insert($t.left, $v), right => $t.right) !! Tree.new(value => $t.value, left => $t.left, right => insert($t.right, $v)) }
    my multi walk(Tree:U $) { () }
    my multi walk(Any:U $)  { () }
    my multi walk(Tree:D $ (:$value, :$left, :$right)) { (|walk($left), $value, |walk($right)) }
    my $root;
    $root = insert($root, $_) for @l;
    alike(walk($root).List, @l.sort.List) };

# Binding to a signature without a sub.
law 'a signature binds a list or a capture to variables', triples-of(@ints, @ints, @ints, :n(100)), -> $a, $b, $c {
    my ($x, $y, $n);
    :($x, $y, $) := ($a, $b, $c);
    my ($p, $q);
    :($p, :name($q)) := \($a, name => $b);
    my ($h, @t) := ($a, ($b, $c));
    ('list' => $x === $a && $y === $b, 'capture' => $p === $a && $q === $b, 'my (...) :=' => $h === $a && alike(@t.List, ($b, $c))) };
law 'signatures of literals match when the literals are the same', pairs-of((1 .. 4).list, (1 .. 4).list, :n(30)), -> $a, $b {
    use MONKEY-SEE-NO-EVAL;
    ('Int' => equal(EVAL(":($a) ~~ :($b)"), $a == $b), 'Str' => equal(EVAL(":('$a') ~~ :('$b')"), $a == $b), 'two' => equal(EVAL(":($a, 'x') ~~ :($b, 'x')"), $a == $b)) };

law 'quicksort by one candidate whose first element is optional, as a sub and as a multi', (|@lists, (4, 2, 3, 4)).List, -> @l {
    my sub one([$p?, *@r])       { return flat one(@r.grep({ $_ <= $p })), $p, one(@r.grep({ $_ > $p })) if $p.defined || @r; () }
    my multi opt([$p?, *@r])     { return |opt(@r.grep({ $_ <= $p })), $p, |opt(@r.grep({ $_ > $p })) if $p.defined || @r; () }
    ('sub' => alike(one(@l).List, @l.sort.List), 'multi' => alike(opt(@l).List, @l.sort.List)) };

done-laws;
