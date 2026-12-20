# Laws behind roast/S04-blocks-and-statements/let.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints   = flat small-ints(:max(9)), ints(:n(30));
my @two    = pairs-of(@ints, @ints, :n(150));
my @lists  = int-lists;
my @values = 0, 1, -1, '', 'x', False, True, 0.0, [], (), Int, Str, Any, Num;   # what the block gives
my @vx     = pairs-of(@values, @ints, :n(150));

law 'let keeps the new value when the block gives a defined value, and restores the old one when it does not', @vx, -> $result, $x {
    my $v = $x;
    my $inside;
    { let $v = $x + 1; $inside = $v; $result }
    ('inside' => equal($inside, $x + 1), 'after' => equal($v, $result.defined ?? $x + 1 !! $x)) };
law 'the same holds for the value a sub returns', @vx, -> $result, $x {
    my $v = $x;
    my sub f { let $v = $x + 1; return $result }
    f();
    equal($v, $result.defined ?? $x + 1 !! $x) };
law 'an exception restores the old value', @two, -> $a, $b {
    my $v = $a;
    my $inside;
    try { let $v = $b; $inside = $v; die 'out' }
    ('inside' => $inside === $b, 'after' => $v === $a) };
law 'fail restores the old value', @two, -> $a, $b {
    my $v = $a;
    my sub f { let $v = $b; fail 'soft' }
    my $r = f();
    $r.so;
    $v === $a };
law 'let and temp differ only when the block succeeds', @vx, -> $result, $x {
    my ($l, $t) = $x, $x;
    { let  $l = $x + 1; $result }
    { temp $t = $x + 1; $result }
    ('temp' => equal($t, $x), 'let' => equal($l, $result.defined ?? $x + 1 !! $x)) };
law 'let changes the variable itself: a closure sees the new value inside the block', @two, -> $a, $b {
    my $v = $a;
    my &get = { $v };
    my $seen;
    { let $v = $b; $seen = get(); Nil }
    ('seen' => $seen === $b, 'after' => get() === $a) };
law 'let on an element of an array restores that element when the block fails', pairs-of(@lists.grep(*.elems).list, @values, :n(120)), -> @l, $result {
    my @a = @l;
    my $i = @l.elems div 2;
    { let @a[$i] = 99; $result }
    my @want = @l;
    @want[$i] = 99 if $result.defined;
    alike(@a, @want) };
law 'let on a whole array or hash restores all of it when the block fails', pairs-of(@lists, @values, :n(120)), -> @l, $result {
    my @a = @l;
    my %h = @l.map({ "k$_" => $_ });
    my %before = %h;
    { let @a; let %h; @a.push: 99; %h<extra> = 1; $result }
    ('array' => equal(@a.elems, @l.elems + ($result.defined ?? 1 !! 0)), 'hash' => equal(%h.elems, %before.elems + ($result.defined ?? 1 !! 0))) };
law 'in a loop, each iteration keeps or restores by its own value', lists-of(@values, :n(80)), -> @l {
    my $v = 0;
    for @l -> $result { let $v = $v + 1; $result }
    equal($v, @l.grep(*.defined).elems) };

law 'let on a hash with object keys restores it when the block fails, whatever was done to it', pairs-of(@lists, @values, :n(100)), -> $l, $result { my %h{Pair}; %h{(a => +$_)} = 2 for $l.list; my %was{Pair}; %was{(a => +$_)} = 2 for $l.list; my %new{Pair};
    sub change { let %h; %h{(a => 1)} = 42; %h{(b => 7)} = 1; %new{.key} = .value for %h.pairs; $result }; change();
    $result.defined ?? alike(%h, %new) !! alike(%h, %was) };

# The forms of the Roast file, with its values and Mu as what the block gives.
my @ends = 1, Mu, Nil, 0, 'x', Any;
law 'let inside $( ) belongs to the block around it, for a variable and for an element', (@ends.keys X ((42, 23), (0, -1), ('a', Any))).map(-> ($k, $p) { ($k, |$p).item }).List, -> $k, $x, $y { my Mu $last := @ends[$k]; my $kept = $last.defined; my $v = $x; my &get = { $v }; my @l = 0, $x, 2; my (@in, $out);
    { @in.push($(let $v = $y; $v)); @in.push(get()); $last }
    { @in.push($(let @l[1] = $y; @l[1])); $last }
    my $w = $x; try { $out = $(let $w = $y; $w); die 57 };
    ('inside' => alike(@in, [$y, $y, $y]), 'after' => alike($v, $kept ?? $y !! $x), 'through the closure' => alike(get(), $kept ?? $y !! $x), 'the array' => alike(@l, [0, ($kept ?? $y !! $x), 2]), 'die' => alike($out, $y) && alike($w, $x)) };
law 'let leaves a Nil that an array or a hash holds', [1], -> $ { my @a is default(Nil) = Nil; my @c is default(Nil) = Nil; { let @a; Nil }; (my %h is default(Nil))<a> = Nil; (my %d is default(Nil))<a> = Nil; { let %h; Nil };
    ('array' => alike(@a, @c) && same(@a.elems, 1) && same(@a[0], Nil), 'hash' => alike(%h, %d) && same(%h.elems, 1) && same(%h<a>, Nil)) };

done-laws;
