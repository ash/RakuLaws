# Laws behind roast/S04-statement-parsing/hash.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @words = words-domain(:n(60)).unique.list;
my @kv    = pairs-of(@words, small-ints, :n(150));
# Lists of (key, value). Not lists-of: its one-item list would flatten the pair it holds.
my @lists = (^100).map({ [ (^rnd(7)).map({ (one-of(@words), rnd(61) - 30) }) ].item }).list;

law 'hash() of a key and a value is a Hash with that key and value', @kv, -> $k, $v {
    my $h = hash($k, $v);
    ('type' => $h ~~ Hash, 'elems' => equal($h.elems, 1), 'key' => same-str($h.keys[0], $k), 'value' => equal($h{$k}, $v)) };
law 'hash() takes a pair as it takes a key and a value', @kv, -> $k, $v {
    alike(hash($k => $v), hash($k, $v)) };
law 'hash() of a flat list and of a list of pairs are the same Hash as assignment makes', @lists, -> @l {
    my @flat  = @l.map({ |($_[0], $_[1]) });
    my @pairs = @l.map({ $_[0] => $_[1] });
    my %model = @pairs;
    ('flat' => alike(hash(@flat), %model), 'pairs' => alike(hash(@pairs), %model), '%()' => alike(%(@pairs), %model)) };
law 'hash() keeps the last value given for a key', @lists, -> @l {
    my $h = hash(@l.map({ $_[0] => $_[1] }));
    my %last;
    for @l { %last{$_[0]} = $_[1] }
    ('elems' => equal($h.elems, @l.map(*[0]).unique.elems), 'values' => alike($h, %last)) };
law 'hash() of an odd number of items is an error', @lists, -> @l {
    my @flat = flat @l.map({ |($_[0], $_[1]) }), 'odd';
    my $r = try { my $h = hash(@flat); $h.elems };
    !$r.defined };
law 'a word before => is a key, even when it is the name of a quote operator', <q qq qw m s tr y rx Q a k j>, -> $w {
    use MONKEY-SEE-NO-EVAL;
    my %h = EVAL "my %v = $w => 10; %v";
    ('key' => same-str(%h.keys[0], $w), 'value' => equal(%h{$w}, 10)) };
law 'braces with pairs or a hash make a Hash; braces with statements make a Block', (0 .. 9).list, -> $i {
    use MONKEY-SEE-NO-EVAL;
    my @source = '{ a => 1 }', '{ a => 1, b => 2 }', '{ }', '{ %h }', '{ :a, :b }',
                 '{ $_ => 1 }', '{ 1; }', '{ say 1 }', '{ my $x = 1; $x }', '{ $^a => 1 }';
    my $made = EVAL "my %h = a => 1; my \$made = @source[$i]; \$made";
    $i < 5 ?? $made ~~ Hash !! $made ~~ Block };

# The programs of the file as they stand there.
law 'hash of a key and a value, of a pair, and of a pair written with a bare word', ('hash("a", 1)', 'hash("a" => 1)', 'hash(a => 1)'), -> $src {
    use MONKEY-SEE-NO-EVAL;
    my $h = EVAL $src;
    ('type' => $h.WHAT === Hash, 'elems' => same($h.elems, 1), 'key' => same-str($h.keys[0], 'a'), 'value' => same($h<a>, 1)) };
law 'j, q, k and a right before => without a space are keys', ('my %v=j=>10,q=>10,k=>10,a=>1|11;%v', 'my @r=2..10,<j q k a>;my %v=j=>10,q=>10,k=>10,a=>1|11;%v'), -> $src {
    use MONKEY-SEE-NO-EVAL;
    my %v = EVAL $src;
    ('keys' => same-str(%v.keys.sort.join(' '), 'a j k q'), 'values' => alike((%v<j>, %v<q>, %v<k>), (10, 10, 10)), 'the junction' => ?(%v<a> == 1) && ?(%v<a> == 11) && !(%v<a> == 10)) };

done-laws;
