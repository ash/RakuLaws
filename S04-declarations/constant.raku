# Laws behind roast/S04-declarations/constant.t and constant-6.d.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(9)), ints(:n(25));
my @counts = (0 .. 6).list;
my @words  = words-domain(:n(30)).grep(/^ <[a..zA..Z]>+ $/).list;
my @lists  = int-lists(:n(40));

constant Three = 3;
constant Six   = Three * 2;
constant @Pair = 1, 2;
constant %Map  = a => 1, b => 2;
constant $scalar = 7;
package Holder { our constant Kept = 11; constant AlsoKept = 12 }

law 'a constant has the value it was given', @ints, -> $x {
    ('term' => equal(EVAL("constant K = $x; K"), $x), 'sigil' => equal(EVAL("constant \$k = $x; \$k"), $x),
     'backslash' => equal(EVAL("constant \\k = $x; k"), $x), 'my' => equal(EVAL("my constant K = $x; K"), $x)) };
law 'a constant may be made from constants', @ints, -> $x {
    equal(EVAL("constant A = $x; constant B = A * 2 + 1; B"), $x * 2 + 1) && equal(Six, 6) };
law 'a constant cannot be assigned to', @ints.head(20), -> $x {
    my $r = try EVAL "constant K = $x; K = 1; 'lived'";
    my $s = try EVAL "constant \$k = $x; \$k = 1; 'lived'";
    !$r.defined && !$s.defined };
law 'a constant is set when the program is compiled, also in code that never runs', @ints.head(20), -> $x {
    my $id = $++;
    ('if 0' => equal(EVAL("if 0 \{ constant NeverIf$id = $x \}; NeverIf$id"), $x),
     'sub'  => equal(EVAL("sub never \{ constant NeverSub$id = $x \}; NeverSub$id"), $x)) };
law 'the value of a constant is computed once, however often its block runs', @counts, -> $n {
    my $got = EVAL "my \$made; my @v; for ^$n \{ my constant Once = ++\$made; @v.push: Once \}; (\$made, @v.elems, @v.unique.elems)";
    ('made' => equal($got[0], 1), 'runs' => equal($got[1], $n), 'one value' => equal($got[2], min($n, 1))) };
law 'a constant with @ made from a list is a List; one made from a Map is that Map; neither can be changed', @lists, -> @l {
    my $items = @l.elems ?? '(' ~ @l.join(', ') ~ ',)' !! '()';
    my $list = EVAL "my constant @k = $items; @k";
    my $map  = EVAL "my constant %k = {@l.map({ "k$_" => $_ }).Hash.raku}.Map; %k";
    my $push = try EVAL "my constant @k = $items; \@k.push(1); 'lived'";
    my $key  = try EVAL "my constant %k = Map.new((a => 1)); \%k<b> = 2; 'lived'";
    ('List' => $list ~~ List && $list !~~ Array, 'items' => alike([$list.list], [@l]),
     'Map' => $map ~~ Map && $map !~~ Hash, 'keys' => equal($map.elems, @l.unique.elems),
     'push' => !$push.defined, 'store' => !$key.defined) };
law 'a constant is our by default: its package holds it', @words, -> $name {
    my $id  = $++;
    my $got = EVAL "package LawOur$id \{ constant $name = '$name' \}; LawOur{$id}::$name";
    my $my  = try EVAL "package LawMy$id \{ my constant $name = '$name' \}; LawMy{$id}::$name";
    same-str($got, $name) && !$my.defined };
law 'the constants of this file', [1], -> $x {
    ('Three' => equal(Three, 3), '@' => alike(@Pair, (1, 2)), '%' => equal(%Map<b>, 2), '$' => equal($scalar, 7),
     'our' => equal(Holder::Kept, 11), 'package' => equal(Holder::AlsoKept, 12)) };
law 'a constant is seen in the blocks inside its scope and not outside', @ints.head(20), -> $x {
    my $inner = EVAL "my constant Seen = $x; \{ \{ Seen \} \}";
    my $outer = try EVAL "\{ my constant Unseen = $x \}; Unseen";
    equal($inner, $x) && !$outer.defined };
law 'a constant takes a type, and the type is checked', @ints.head(20), -> $x {
    my $ok  = EVAL "my Int constant K = $x; K";
    my $bad = try EVAL "my Str constant K = $x; K";
    equal($ok, $x) && !$bad.defined };
law 'a constant interpolates in a string as its value', @ints.head(20), -> $x {
    same-str(EVAL("constant \$k = $x; \"v=\$k\""), "v=$x") && same-str(EVAL("constant K = $x; \"v=\{K\}\""), "v=$x") };

done-laws;
