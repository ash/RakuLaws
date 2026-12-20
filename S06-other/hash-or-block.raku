# Laws behind roast/S06-other/anon-hashes-vs-blocks.t and pairs-as-lvalues.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @lists = int-lists;

# What stands between the braces, and whether it makes a hash.
my @texts = ('', True), ('a => 1', True), ('a => 1, b => 2', True), (':a', True), (':a(1), :b', True), ('"a" => 1', True), ('%h', True), ('%h, a => 1', True), ('1 R=> "a"', True), ('a => { b => 1 }', True),
    ('; a => 1', False), (';', False), ('$^a => 1', False), ('a => $^x', False), ('b => 3, a => $^x, 4 => 5', False), ('a => $_', False), ('$_ => 1', False), ('$_ => $_ * 2', False), ('1', False), ('1, 2', False),
    ('say 1', False), ('my $v = 1; a => $v', False);
law 'braces hold a hash when they begin with a pair or a hash and mention no parameter', @texts, -> $text, $is-hash {
    my $v = EVAL 'my %h = x => 1; my $r = { ' ~ $text ~ ' }; $r';
    $is-hash ?? same-str($v.^name, 'Hash') !! same-str($v.^name, 'Block') };
law 'what composes a hash is what is between the braces', @lists, -> @l {
    my %h = @l.kv.map(-> $i, $v { "k$i" => $v });
    ('%h' => alike({ %h }, %h), 'with another pair' => equal({ %h, new => 1 }.elems, @l + 1), '%( )' => alike(%( %h ), %h), 'a later pair wins' => @l == 0 || equal({ %h, k0 => 'x' }.elems, +@l) && same-str({ %h, k0 => 'x' }<k0>, 'x')) };
law 'hashes inside hashes keep their shape', pairs-of((1 .. 9).list, (1 .. 9).list, :n(81)), -> $a, $b {
    my $h = { x => { y => $a, z => [$b, $a] }, $a => { 1 => $b } };
    equal($h<x><y>, $a) && equal($h<x><z>[0], $b) && equal($h{$a}<1>, $b) && equal(+$h, 2) && do {
        my $keys-in-quotes = {
            '1' => { '2' => $a, '4' => $b },
        };
        my $array-only = {
            x => [$a, $b]
        };
        equal($keys-in-quotes<1><2>, $a) && equal($keys-in-quotes<1><4>, $b) && equal($array-only<x>[0], $a) && equal($array-only<x>[1], $b) } };
law 'a block that makes pairs, given to map, makes a hash of a list', @lists, -> @l {
    my %square = @l.map({ $_ => $_ * $_ });
    my %index = @l.map({ (state $n)++ => $_ });
    ('$_' => @l.map({ %square{$_} == $_ ** 2 }).all.so || !@l, 'elems' => equal(+%square, +@l.unique), 'state' => alike((^@l).map({ %index{$_} }).List, @l.List)) };
law 'code kept in a hash is called from it', (0 .. 9).list, -> $n {
    my %f = (^10).map(-> $k { "f$k" => { $k * $n } });
    equal((^10).map({ %f{"f$_"}() }).sum, 45 * $n) };
law 'a pair is no place to assign to, but its value is when it is a variable', pairs-of(@lists[^20], (1 .. 9).list, :n(30)), -> @l, $x {
    my $v = 'old';
    my $p = k => $v;
    my $refused = exception-of({ EVAL 'my $w; (k => $w) = "value"' }) ~~ X::Assignment::RO;
    $p.value = $x;
    ('pair' => $refused, 'value' => $v === $x, 'constant value' => throws-a({ (k => 5).value = $x })) };
law 'a signature binds a capture: the variables are then the same', (1 .. 9).list, -> $x {
    my ($a, $b);
    $b = $x;
    :(:$a is raw) := \(:a($b));
    my $first = $a;
    $b = 'changed';
    $first === $x && same-str($a, 'changed') };

done-laws;
