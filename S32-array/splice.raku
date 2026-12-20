# Laws behind roast/S32-array/splice.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Whether the code throws, or returns a Failure of, the given exception type.
sub dies-with($type, &code) {
    my $ok = False;
    { my $r = code(); if $r ~~ Failure { $ok = $r.exception ~~ $type; $r.defined } ; CATCH { default { $ok = $_ ~~ $type } } }
    $ok
}

my @lists = int-lists;

# An array, an offset inside it (or at its end), a size that fits, and a replacement.
my @cases = |(([1 .. 10], 5, 3, []), ([], 0, 0, [42]), ([], 0, 0, [])), |(^300).map({ my $l = one-of(@lists); my $off = rnd($l.elems + 1); my $size = rnd($l.elems - $off + 1); ($l, $off, $size, one-of(@lists)) });

# What splice should leave and return, built from slices of the original.
sub left(@l, $off, $size, @r)  { [flat @l[^$off], @r, @l[$off + $size .. *]] }
sub taken(@l, $off, $size)     { [@l[$off ..^ $off + $size]] }

law 'splice(offset, size, replacement) against slices', @cases, -> $l, $off, $size, $r { my @a = @$l; my @got = @a.splice($off, $size, @$r);
    ('returned' => alike(@got, taken($l, $off, $size)), 'left' => alike(@a, left($l, $off, $size, $r))) };
law 'splice(offset, size) removes a slice',             @cases, -> $l, $off, $size, $r { my @a = @$l; my @got = @a.splice($off, $size);
    ('returned' => alike(@got, taken($l, $off, $size)), 'left' => alike(@a, left($l, $off, $size, []))) };
law 'splice(offset) removes everything from the offset', @cases, -> $l, $off, $size, $r { my @a = @$l; my @got = @a.splice($off);
    ('returned' => alike(@got, [$l[$off .. *]]), 'left' => alike(@a, [$l[^$off]])) };
law 'splice() empties the array and returns what was in it', @lists, -> $l { my @a = @$l; my @got = @a.splice;
    ('returned' => alike(@got, [@$l]), 'left' => alike(@a, [])) };
law 'a size past the end takes what there is',          @cases, -> $l, $off, $size, $r { my @a = @$l; my @got = @a.splice($off, $l.elems + $size + 1, @$r);
    ('returned' => alike(@got, [$l[$off .. *]]), 'left' => alike(@a, [flat $l[^$off], @$r])) };
law 'the replacement may be a list of arguments',       @cases, -> $l, $off, $size, $r { my @a = @$l; my @b = @$l;
    my @x = @a.splice($off, $size, |@$r); my @y = @b.splice($off, $size, @$r); alike(@a, @b) && alike(@x, @y) };

# Counting.
law 'splice changes the length by replacement minus removed', @cases, -> $l, $off, $size, $r { my @a = @$l; my @got = @a.splice($off, $size, @$r);
    ('elems' => equal(+@a, $l.elems - $size + $r.elems), 'returned' => equal(+@got, $size)) };
law 'what is returned and what is left make up the original', @cases, -> $l, $off, $size, $r { my @a = @$l; my @got = @a.splice($off, $size);
    alike([flat @a[^$off], @got, @a[$off .. *]], [@$l]) };

# Undoing.
law 'splicing the returned elements back restores the array', @cases, -> $l, $off, $size, $r { my @a = @$l; my @got = @a.splice($off, $size, @$r);
    @a.splice($off, $r.elems, @got); alike(@a, [@$l]) };
law 'an insertion is undone by removing as many',       @cases, -> $l, $off, $size, $r { my @a = @$l; @a.splice($off, 0, @$r); my @got = @a.splice($off, $r.elems);
    ('array' => alike(@a, [@$l]), 'returned' => alike(@got, [@$r])) };
law 'splice of size 0 with nothing changes nothing',    @cases, -> $l, $off, $size, $r { my @a = @$l; my @got = @a.splice($off, 0);
    alike(@a, [@$l]) && alike(@got, []) };

# Offsets and sizes counted from the end.
law 'an offset *-k is elems - k',                        @cases, -> $l, $off, $size, $r { my @a = @$l; my @b = @$l; my $k = $l.elems - $off;
    my @x = @a.splice(*-$k, $size, @$r); my @y = @b.splice($off, $size, @$r); ('left' => alike(@a, @b), 'returned' => alike(@x, @y)) };
law 'a size *-k leaves k elements after the hole',       @cases, -> $l, $off, $size, $r { my @a = @$l; my @b = @$l; my $k = $l.elems - $off - $size;
    my @x = @a.splice($off, *-$k, @$r); my @y = @b.splice($off, $size, @$r); ('left' => alike(@a, @b), 'returned' => alike(@x, @y)) };
law 'a Whatever size is everything to the end',          @cases, -> $l, $off, $size, $r { my @a = @$l; my @b = @$l;
    my @x = @a.splice($off, *, @$r); my @y = @b.splice($off, $l.elems - $off, @$r); ('left' => alike(@a, @b), 'returned' => alike(@x, @y)) };
law 'a Whatever offset is the end',                      @cases, -> $l, $off, $size, $r { my @a = @$l; my @b = @$l;
    my @x = @a.splice(*, 0, @$r); @b.push(|@$r); ('left' => alike(@a, @b), 'returned' => alike(@x, [])) };

# The other mutators are splices.
law 'push, pop, shift and unshift as splices',           @cases, -> $l, $off, $size, $r { my @a = @$l; my @b = @$l;
    @a.splice(+@a, 0, @$r); @b.push(|@$r); my $push = alike(@a, @b);
    @a.splice(0, 0, @$r); @b.unshift(|@$r); my $unshift = alike(@a, @b);
    my $pop = !@b || alike(@a.splice(*-1), [@b.pop]); my $shift = !@b || alike(@a.splice(0, 1), [@b.shift]);
    ('push' => $push, 'unshift' => $unshift, 'pop' => $pop, 'shift' => $shift, 'after' => alike(@a, @b)) };

# The forms and the types.
law 'the sub does what the method does',                 @cases, -> $l, $off, $size, $r { my @a = @$l; my @b = @$l;
    my @x = splice(@a, $off, $size, @$r); my @y = @b.splice($off, $size, @$r);
    my @p = splice(@a, $off); my @q = @b.splice($off); my @s = splice(@a); my @t = @b.splice;
    ('four' => alike(@x, @y), 'two' => alike(@p, @q), 'one' => alike(@s, @t), 'after' => alike(@a, @b)) };
law 'splice returns an Array',                           @cases, -> $l, $off, $size, $r { my @a = @$l;
    ('four' => @a.splice($off, $size, @$r) ~~ Array, 'two' => @a.splice(0, 1) ~~ Array, 'one' => @a.splice ~~ Array) };
law 'the replacement is not changed',                    @cases, -> $l, $off, $size, $r { my @a = @$l; my @r = @$r; @a.splice($off, $size, @r); alike(@r, [@$r]) };

# Out of range.
law 'an offset past the end throws X::OutOfRange and changes nothing', pairs-of(@lists, (1 .. 5)), -> $l, $k { my @a = @$l;
    ('threw' => dies-with(X::OutOfRange, { @a.splice($l.elems + $k, 0, 1) }), 'unchanged' => alike(@a, [@$l])) };
law 'a negative offset throws X::OutOfRange and changes nothing', pairs-of(@lists, (1 .. 5)), -> $l, $k { my @a = @$l;
    ('threw' => dies-with(X::OutOfRange, { @a.splice(-$k, 0, 1) }), 'unchanged' => alike(@a, [@$l])) };
law 'a negative size throws X::OutOfRange and changes nothing', pairs-of(@lists, (1 .. 5)), -> $l, $k { my @a = @$l;
    ('threw' => dies-with(X::OutOfRange, { @a.splice(0, -$k) }), 'unchanged' => alike(@a, [@$l])) };

# Typed and native arrays.
law 'a typed array splices as an untyped one',           @cases, -> $l, $off, $size, $r { my Int @a = @$l; my @b = @$l;
    my @x = @a.splice($off, $size, @$r); my @y = @b.splice($off, $size, @$r);
    ('left' => alike(@a.List, @b.List), 'returned' => alike(@x.List, @y.List), 'of' => @a.of === Int) };
law 'a typed array refuses a replacement of another type', @cases, -> $l, $off, $size, $r { my Int @a = @$l;
    ('threw' => dies-with(X::TypeCheck, { @a.splice($off, $size, 'x') }), 'unchanged' => alike(@a.List, $l.List)) };
law 'a native int array splices as an untyped one',      @cases, -> $l, $off, $size, $r { my int @a = @$l; my @b = @$l;
    my @x = @a.splice($off, $size, @$r); my @y = @b.splice($off, $size, @$r);
    ('left' => alike(@a.List, @b.List), 'returned' => alike(@x.List, @y.List)) };

# Roast's own arrays: words, numbers, and a word put among numbers.
law 'splice of words and of words among numbers: method and sub, with a size, with * and with more than there is', (([<a b c d>], 1, 3, []), ([<a b c d>], 0, 2, ['x']), ([], 0, 0, [42]), ([42], 1, 0, ['y']), ([1 .. 100], 5, 95, ['borrowed', 'blue']), ([1 .. 10], 5, 3, []), ([<a b>], 2, 0, [1, 2])), -> $l, $off, $size, $r {
    my $left = left($l, $off, $size, $r); my $taken = taken($l, $off, $size); my $all = [|$l.head($off), |$r]; my $rest = [$l[$off .. *]]; my @wrong;
    for 'method' => ({ $^a.splice($off, $size, |$r) }, $taken, $left), 'sub' => ({ splice $^a, $off, $size, |$r }, $taken, $left), '*' => ({ $^a.splice($off, *, |$r) }, $rest, $all), 'past the end' => ({ $^a.splice($off, $l + 10, |$r) }, $rest, $all), 'sub, past the end' => ({ splice $^a, $off, $l + 10, |$r }, $rest, $all)
        -> $p { my @a = @$l; my $got = $p.value[0](@a); @wrong.push($p.key) unless alike([|$got], $p.value[1]) && alike(@a, $p.value[2]) && $got ~~ Array }
    alike(@wrong.List, ()) };

done-laws;
