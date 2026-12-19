# Laws behind roast/S04-statements/gather.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @counts = (0 .. 10).list;
my @lists  = int-lists;
my @nk     = pairs-of(@counts, @counts, :n(120));

law 'gather with a take in a for gives the list back', @lists, -> @l {
    my @got = gather { for @l { take $_ } };
    my @mod = gather { take $_ for @l };
    my @pre = gather for @l { take $_ };
    ('block' => alike(@got, [@l]), 'modifier' => alike(@mod, [@l]), 'gather for' => alike(@pre, [@l])) };
law 'gather keeps the takes in the order they were made', @lists, -> @l {
    my @got = gather { take 'first'; for @l { take $_ * 2 }; take 'last' };
    alike(@got, ['first', |@l.map(* * 2), 'last']) };
law 'gather with a conditional take is a grep; with a changed value, a map', @lists, -> @l {
    my @g = gather for @l { take $_ if $_ > 0 };
    my @m = gather for @l { take $_ + 1 };
    ('grep' => alike(@g, [@l.grep(* > 0)]), 'map' => alike(@m, [@l.map(* + 1)])) };
law 'gather with a while loop and a counter', @counts, -> $n {
    my $i = 0;
    my @got = gather { while $i < $n { take $i; $i++ } };
    alike(@got, [^$n]) };
law 'a gather without take is empty', @counts, -> $n {
    my $ran = 0;
    my @got = gather { $ran++ for ^$n };
    ('empty' => equal(+@got, 0), 'ran' => equal($ran, $n)) };
law 'gather returns a Seq', @lists, -> @l { (gather { take $_ for @l }) ~~ Seq };
law 'take returns what it takes', @lists, -> @l {
    my @returned;
    my @got = gather { for @l { @returned.push: (take $_) } };
    alike(@returned, [@l]) && alike(@got, [@l]) };
law 'take works from a sub called inside the gather', @lists, -> @l {
    my sub emit($x) { take $x; take -$x }
    my @got = gather { emit($_) for @l };
    alike(@got, [@l.map({ |($_, -$_) })]) };
law 'a take belongs to the innermost gather', @lists, -> @l {
    my @inner;
    my @outer = gather {
        for @l -> $x {
            @inner.push: [gather { take $x; take $x }];
            take $x * 10;
        }
    };
    ('outer' => alike(@outer, [@l.map(* * 10)]), 'inner' => alike(@inner, [@l.map({ [$_, $_] })])) };
law 'take with a list takes one item; with a slip, its items', @lists, -> @l {
    my @list = gather { take (1, 2) for @l };
    my @slip = gather { take slip(1, 2) for @l };
    my @each = gather { take slip(@l) };
    ('list' => equal(+@list, @l.elems), 'slip' => equal(+@slip, 2 * @l.elems), 'slip(@l)' => alike(@each, [@l])) };
law 'gather is lazy: it runs as far as the takes asked for', @nk, -> $n, $k {
    my $made = 0;
    my $s = gather { for ^$n { $made++; take $_ } };
    my $before = $made;
    my @head = $s.head($k);
    ('before' => equal($before, 0), 'head' => alike(@head, [(^$n).head($k)]), 'made' => equal($made, min($n, $k))) };
law 'gather over an infinite loop gives as many as are asked for', @counts, -> $k {
    my @got = (gather { my $i = 0; loop { take $i++ } })[^$k];
    alike(@got, [^$k]) };
law 'eager gather runs everything at once', @counts, -> $n {
    my $made = 0;
    my $s = eager gather { for ^$n { $made++; take $_ } };
    equal($made, $n) && alike([$s.list], [^$n]) };
law 'next and last inside a gathered loop', @nk, -> $n, $k {
    my @next = gather for ^$n { next if $_ == $k; take $_ };
    my @last = gather for ^$n { last if $_ == $k; take $_ };
    ('next' => alike(@next, [(^$n).grep(* != $k)]), 'last' => alike(@last, [^min($n, $k)])) };
law 'the takes of a recursive sub come in the order of the calls', (0 .. 7).list, -> $n {
    my sub down($i) { return if $i == 0; take $i; down($i - 1); take -$i }
    my @got = gather down($n);
    alike(@got, [|(reverse 1 .. $n), |(1 .. $n).map(-*)]) };
law 'take outside gather is an error', [1], -> $x {
    my $r = try { take $x; 'lived' };
    !$r.defined && $!.defined };

done-laws;
