# Laws behind roast/S04-blocks-and-statements/temp.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @counts = (0 .. 8).list;
my @ints   = flat small-ints(:max(9)), ints(:n(30));
my @two    = pairs-of(@ints, @ints, :n(150));
my @lists  = int-lists;
my @exits  = <end return die next last fail>;

our $law-temp-package;

law 'temp gives a variable a value for the block, and the old value is back afterwards', @two, -> $a, $b {
    my $v = $a;
    my $inside;
    { temp $v = $b; $inside = $v }
    ('inside' => $inside === $b, 'after' => $v === $a) };
law 'the old value comes back however the block is left', (@exits X @ints.head(12)).map(*.List.item).list, -> $t {
    my ($kind, $x) = $t.list;
    my $v = $x;
    my $inside;
    my sub run {
        for 1 {
            temp $v = $x + 1;
            $inside = $v;
            return 1    if $kind eq 'return';
            die 'out'   if $kind eq 'die';
            fail 'soft' if $kind eq 'fail';
            next        if $kind eq 'next';
            last        if $kind eq 'last';
        }
        1
    }
    { my $r = run(); $r.defined; CATCH { default { } } }
    ('inside' => equal($inside, $x + 1), 'after' => $v === $x) };
law 'temp changes the variable itself: closures and callers see the temporary value', @two, -> $a, $b {
    my $v = $a;
    my &get = { $v };
    my ($seen, $same);
    { temp $v = $b; $seen = get(); $same = $v =:= get() }
    ('seen' => $seen === $b, 'after' => get() === $a) };
law 'temp without a value keeps the value, and undoes what the block does to it', @two, -> $a, $b {
    my $v = $a;
    my $start;
    { temp $v; $start = $v; $v = $b }
    ('start' => $start === $a, 'after' => $v === $a) };
law 'nested temps of one variable unwind one by one', @counts, -> $depth {
    my $v = -1;
    my @in;
    my @out;
    my sub nest($d) {
        temp $v = $d;
        @in.push: $v;
        nest($d + 1) if $d < $depth;
        @out.push: $v;
    }
    nest(0);
    ('in' => alike(@in, [0 .. $depth]), 'out' => alike(@out, [reverse 0 .. $depth]), 'after' => equal($v, -1)) };
law 'a temp in a loop body is undone after each iteration', @lists, -> @l {
    my $v = 'outer';
    my @inside;
    my @between;
    for @l { @between.push: $v; temp $v = $_; @inside.push: $v }
    ('inside' => alike(@inside, [@l]), 'between' => alike(@between, ['outer' xx @l.elems]), 'after' => $v eq 'outer') };
law 'temp on an element of an array or a hash restores that element', pairs-of(@lists.grep(*.elems).list, @ints, :n(120)), -> @l, $x {
    my @a = @l;
    my %h = @l.kv.map(-> $i, $v { "k$i" => $v });
    my $i = @l.elems div 2;
    my ($in-a, $in-h);
    { temp @a[$i] = $x; temp %h{"k$i"} = $x; $in-a = @a[$i]; $in-h = %h{"k$i"} }
    ('inside' => $in-a === $x && $in-h === $x, 'array' => alike(@a, [@l]), 'hash' => equal(%h{"k$i"}, @l[$i]) && equal(%h.elems, @l.elems)) };
law 'temp on a key that was not there removes it again', @ints, -> $x {
    my %h = a => 1;
    my $inside;
    { temp %h<new> = $x; $inside = %h<new>:exists }
    ('inside' => ?$inside, 'gone' => !(%h<new>:exists), 'elems' => equal(%h.elems, 1)) };
law 'temp on a whole array or hash restores all of it', @lists, -> @l {
    my @a = @l;
    my %h = @l.map({ "k$_" => $_ });
    my %before = %h;
    my ($size-a, $size-h);
    { (temp @a).push: 99; (temp %h)<extra> = 1; $size-a = @a.elems; $size-h = %h.elems }
    ('inside' => equal($size-a, @l.elems + 1) && equal($size-h, %before.elems + 1), 'array' => alike(@a, [@l]), 'hash' => alike(%h, %before)) };
law 'temp works on a package variable, and a sub called from the block sees it', @two, -> $a, $b {
    $law-temp-package = $a;
    my sub peek { $law-temp-package }
    my $seen;
    { temp $law-temp-package = $b; $seen = peek() }
    ('seen' => $seen === $b, 'after' => $law-temp-package === $a) };
law 'temp on an attribute through its accessor restores it', @two, -> $a, $b {
    my class Box { has $.v is rw }
    my $box = Box.new(v => $a);
    my $inside;
    { temp $box.v = $b; $inside = $box.v }
    ('inside' => $inside === $b, 'after' => $box.v === $a) };

law 'temp on a hash with object keys restores it', @lists, -> @l { my %h{Pair}; %h{(a => +$_)} = 2 for @l; my %was{Pair}; %was{(a => +$_)} = 2 for @l; my $inside; { temp %h; %h{(a => 1)} = 42; %h{(b => 7)} = 1; $inside = %h{(a => 1)} }
    equal($inside, 42) && alike(%h, %was) };
law 'temp on an element deep in a structure restores it, and leaves the rest alone', @two, -> $a, $b { my $s = ['x', { key => ['y', $a], other => 1 }]; my $inside; { temp $s[1]<key>[1] = $b; $inside = $s[1]<key>[1]; $s[1]<other>++ }
    ('inside' => $inside === $b, 'after' => $s[1]<key>[1] === $a, 'the rest' => alike($s, ['x', { key => ['y', $a], other => 2 }])) };
law 'several temps of one variable in one block go back to what it was before them all', pairs-of(@ints, @counts), -> $x, $n { my $v = $x; { temp $v = $x + 1; temp $v = $x + 2; temp $v = $x + $n }; $v === $x };

# The forms of the Roast file, with its values.
law 'temp inside $( ) belongs to the block around it: variables, arrays, hashes, package variables', ((42, 23), (42, 'not 42'), (0, 1), (-1, Any)), -> $x, $y { my $v = $x; my &get = { $v }; our $pkgvar = $x; my @a = ($x); my %h = k1 => $x; my (@in, $pushed, %in, $out, $same);
    { @in.push($(temp $v = $y; $v)); @in.push(get()); $same = $(temp $v = $y; $v =:= get()); @in.push($(temp $pkgvar = $y; $pkgvar)) }
    { $pushed = (temp @a).push(64).clone } ; { (temp %h)<k2> = 5; %in = %h }
    my $w = $x; try { $out = $(temp $w = $y; $w); die 57 };
    ('inside' => alike(@in, [$y, $y, $y]), 'the same container' => same($same, True), 'after' => alike($v, $x) && alike(get(), $x) && alike($pkgvar, $x), 'array' => alike($pushed, [$x, 64]) && alike(@a, [$x,]), 'hash' => alike(%in, %(k1 => $x, k2 => 5)) && alike(%h, %(k1 => $x)), 'die' => alike($out, $y) && alike($w, $x)) };
law 'temp as the last statement of a sub, or under ++, and in subs that call themselves', (0 .. 10).list, -> $limit { my $value = 0; my @seen; my sub once { temp $value = $value + 1 }; my sub again(Int $n) { temp $value = $value + 1; @seen.push: $value; if $n > 0 { again($n - 1) } }; once(); my $first = $value; again($limit);
    my $c = 1; my $depth = 0; my @up; my sub a { ++temp $c; @up.push: $c; a() if ++$depth <= $limit }; a(); ('once' => same($first, 0), 'again' => same($value, 0) && alike(@seen, [1 .. $limit + 1]), '++temp' => same($c, 1) && alike(@up, [2 .. $limit + 2])) };
law 'temp on a dynamic variable that is not there: X::Dynamic::NotFound, which names it', [1], -> $ { throws-a({ temp $*foo = 42 }, X::Dynamic::NotFound) && same-str(exception-of({ temp $*foo = 42 }).name, '$*foo') };
law 'temp leaves a Nil that an array or a hash holds', [1], -> $ { my @a is default(Nil) = Nil; my @c is default(Nil) = Nil; { temp @a }; (my %h is default(Nil))<a> = Nil; (my %d is default(Nil))<a> = Nil; { temp %h };
    ('array' => alike(@a, @c) && same(@a.elems, 1) && same(@a[0], Nil), 'hash' => alike(%h, %d) && same(%h.elems, 1) && same(%h<a>, Nil)) };
law 'a method named TEMP is not called by making, copying or reading an object', [1], -> $ { my $ran = 0; my class Weird is Int { method TEMP { $ran++; return { $ran++ } } }; my $a = Weird.new; my $b = $a; my $c = $b + 1; defined($a) && same($c, 1) && same($ran, 0) };

done-laws;
