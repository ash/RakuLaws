# Laws behind roast/S06-operator-overloading/circumfix.t and methods.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints = flat small-ints(:max(9)), ints(:n(40));

# The operators live in a block of their own: where a bracket of one's own is known,
# Rakudo parses every nested bracket several times over.
my (&by-name, &spaced, &sum, &nested, &in-sum) = do {
    sub circumfix:<⌊ ⌋>($x) { $x.floor }
    (-> $x { circumfix:<⌊ ⌋>($x) }, -> $x { ⌊ $x ⌋ }, -> $a, $b { ⌊$a + $b⌋ }, -> $a, $b { ⌊⌊$a⌋ + $b⌋ }, -> $a { 1 + ⌊$a⌋ * 2 })
}
my (&post-name, &after, &twice, &multiple) = do {
    sub postcircumfix:<⟨ ⟩>($a, $b) { $a * 100 + $b }
    (-> $a, $b { postcircumfix:<⟨ ⟩>($a, $b) }, -> $a, $b { $a⟨$b⟩ }, -> $a, $b { $a⟨$b⟩⟨1⟩ }, -> $a, $b { 1 + $a⟨$b⟩ * 2 })
}

law 'a circumfix is its sub', small-rats, -> $x { equal(spaced($x), $x.floor) && equal(by-name($x), $x.floor) };
law 'a circumfix holds a whole expression, and others', pairs-of(small-rats, small-rats, :n(100)), -> $a, $b {
    ('sum' => equal(sum($a, $b), ($a + $b).floor), 'nested' => equal(nested($a, $b), ($a.floor + $b).floor), 'in a sum' => equal(in-sum($a), 1 + $a.floor * 2)) };
law 'a postcircumfix stands after its operand, before every infix', pairs-of(@ints, @ints, :n(100)), -> $a, $b {
    ('alone' => equal(after($a, $b), $a * 100 + $b), 'in a sum' => equal(multiple($a, $b), 1 + ($a * 100 + $b) * 2), 'twice' => equal(twice($a, $b), ($a * 100 + $b) * 100 + 1),
     'by name' => equal(post-name($a, $b), $a * 100 + $b)) };

# Subscripts of an object: the AT-KEY and AT-POS it has.
my class Squares { method AT-POS($i) { $i * $i }; method elems { 100 }; method AT-KEY($k) { "key $k" }; method CALL-ME($x) { $x + 1 } }
law 'an object answers [ ], { }, < > and ( ) by its methods', (0 .. 30).list, -> $n {
    my $s = Squares.new;
    ('[ ]' => equal($s[$n], $n * $n), '{ }' => same-str($s{$n}, "key $n"), '< >' => same-str($s<a>, 'key a'), '( )' => equal($s($n), $n + 1), 'slice' => alike($s[$n, 1].List, ($n * $n, 1))) };

done-laws;
