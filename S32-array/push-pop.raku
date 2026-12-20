# Laws behind roast/S32-array/push.t, pop.t, shift.t and unshift.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Whether the code throws, or returns a Failure of, the given exception type.
sub dies-with($type, &code) {
    my $ok = False;
    { my $r = code(); if $r ~~ Failure { $ok = $r.exception ~~ $type; $r.defined } ; CATCH { default { $ok = $_ ~~ $type } } }
    $ok
}

my @own = [], [1], [1, 2], [1, 2, 3], [1, 2, 3, 4], [-1, 1, 2, 3, 4], [0, 1, 2, 3, 4, 5];   # Roast's own arrays
my @lists = flat int-lists, @own.map(*.item);
my @values = flat (-5 .. 5), 'a', 'bc', 1.5, 2e0, Any, Int, True;
my @two = |([], [1, 2, 3]), |([1, 2, 3], [4, 5]), |([1, 2, 3, 4, 5], [6, 7, 8]), |([4, 5, 1, 2, 3], [6, 7, 8]), |([], [21, 22, 23, 24, 25]);
@two = |@two.rotor(2).map(*.List), |pairs-of(@lists, @lists);
my @with-value = |(([], 1), ([1], 2), ([1, 2], 3), ([1, 2, 3], 4), ([2, 1], 3), ([3, 2, 1], 4), ([], 100), ([100], 200), ([100, 200], 400), ([], 42), ([42], 2000), (['bughunt'], 'yo, check it'), (['bughunt', 'yo, check it'], '!'), (<b c>.Array, 0)),
    |pairs-of(@lists, @values);   # the first are Roast's
my @full = @lists.grep(*.elems).list;

# The two ends undo each other.
law 'pop after push gives the value back and restores the array', @with-value, -> $l, $v { my @a = @$l; @a.push($v); my $got = @a.pop;
    ('value' => $got === $v, 'array' => alike(@a, [@$l])) };
law 'shift after unshift gives the value back and restores the array', @with-value, -> $l, $v { my @a = @$l; @a.unshift($v); my $got = @a.shift;
    ('value' => $got === $v, 'array' => alike(@a, [@$l])) };
law 'push after pop restores the array',       @full, -> $l { my @a = @$l; @a.push(@a.pop); alike(@a, [@$l]) };
law 'unshift after shift restores the array',  @full, -> $l { my @a = @$l; @a.unshift(@a.shift); alike(@a, [@$l]) };

# What each one does, against slices.
law 'push puts its values after the last element, in order',  @two, -> $l, $m { my @a = @$l; @a.push(|@$m);
    ('elems' => equal(+@a, $l.elems + $m.elems), 'head' => alike(@a[^$l.elems], $l[*]), 'tail' => alike(@a[$l.elems .. *], $m[*])) };
law 'unshift puts its values before the first element, in order', @two, -> $l, $m { my @a = @$l; @a.unshift(|@$m);
    ('elems' => equal(+@a, $l.elems + $m.elems), 'head' => alike(@a[^$m.elems], $m[*]), 'tail' => alike(@a[$m.elems .. *], $l[*])) };
law 'pop returns the last element and leaves the others',     @full, -> $l { my @a = @$l; my $got = @a.pop;
    ('value' => $got === $l[*-1], 'rest' => alike(@a, [$l[^($l.elems - 1)]])) };
law 'shift returns the first element and leaves the others',  @full, -> $l { my @a = @$l; my $got = @a.shift;
    ('value' => $got === $l[0], 'rest' => alike(@a, [$l[1 .. *]])) };
law 'push and unshift of one value add one element at that end', @with-value, -> $l, $v { my @a = @$l; my @b = @$l; @a.push($v); @b.unshift($v);
    ('push elems' => equal(+@a, $l.elems + 1), 'push last' => @a[*-1] === $v, 'unshift elems' => equal(+@b, $l.elems + 1), 'unshift first' => @b[0] === $v) };

# An array pushed is one element; append and prepend take it apart.
law 'push and unshift take an array as one element', @two, -> $l, $m { my @a = @$l; my @b = @$l; my @m = @$m; @a.push(@m); @b.unshift(@m);
    ('push elems' => equal(+@a, $l.elems + 1), 'push last' => @a[*-1] === @m, 'unshift elems' => equal(+@b, $l.elems + 1), 'unshift first' => @b[0] === @m) };
law 'append of an array is push of its elements',    @two, -> $l, $m { my @a = @$l; my @b = @$l; my @m = @$m; @a.append(@m); @b.push(|@m); alike(@a, @b) };
law 'prepend of an array is unshift of its elements', @two, -> $l, $m { my @a = @$l; my @b = @$l; my @m = @$m; @a.prepend(@m); @b.unshift(|@m); alike(@a, @b) };
law 'append of several arrays flattens none of them', @two, -> $l, $m { my @a; my @x = @$l; my @y = @$m; @a.append(@x, @y);
    +@a == 2 && @a[0] === @x && @a[1] === @y };

# Many at once is one at a time.
law 'push of a list is push of each value in turn', @two, -> $l, $m { my @a = @$l; my @b = @$l; @a.push(|@$m); @b.push($_) for @$m; alike(@a, @b) };
law 'unshift of a list is unshift of each value, last first', @two, -> $l, $m { my @a = @$l; my @b = @$l; @a.unshift(|@$m); @b.unshift($_) for $m.reverse; alike(@a, @b) };
law 'popping everything gives the array reversed',  @lists, -> $l { my @a = @$l; my @got; @got.push(@a.pop) while @a && @got < 1000; alike(@got, [$l.reverse]) && +@a == 0 };
law 'shifting everything gives the array in order', @lists, -> $l { my @a = @$l; my @got; @got.push(@a.shift) while @a && @got < 1000; alike(@got, [@$l]) && +@a == 0 };

# The forms.
law 'the subs do what the methods do', @with-value, -> $l, $v { my @a = @$l; my @b = @$l;
    push @a, $v; @b.push($v); my $pushed = alike(@a, @b);
    unshift @a, $v; @b.unshift($v); my $unshifted = alike(@a, @b);
    my $popped = (pop @a) === @b.pop; my $shifted = (shift @a) === @b.shift;
    ('push' => $pushed, 'unshift' => $unshifted, 'pop' => $popped, 'shift' => $shifted, 'after' => alike(@a, @b)) };
law 'append and prepend subs do what the methods do', @two, -> $l, $m { my @a = @$l; my @b = @$l; my @m = @$m;
    append @a, @m; @b.append(@m); prepend @a, @m; @b.prepend(@m); alike(@a, @b) };
law 'push, unshift, append and prepend return the array itself', @with-value, -> $l, $v { my @a = @$l;
    ('push' => @a.push($v) =:= @a, 'unshift' => @a.unshift($v) =:= @a, 'append' => @a.append($v) =:= @a, 'prepend' => @a.prepend($v) =:= @a,
     'sub push' => push(@a, $v) =:= @a, 'sub unshift' => unshift(@a, $v) =:= @a) };
law 'push with no values changes nothing', @lists, -> $l { my @a = @$l; @a.push(); @a.unshift(); @a.append(); @a.prepend(); alike(@a, [@$l]) };
law 'the source array is not changed by being pushed', @two, -> $l, $m { my @a = @$l; my @m = @$m; @a.push(|@m); @a.append(@m); @a.unshift(|@m); alike(@m, [@$m]) };

# The empty array.
law 'pop and shift of an empty array fail with X::Cannot::Empty', <pop shift>, -> $what { my @a;
    my $r = $what eq 'pop' ?? @a.pop !! @a.shift; my $failed = $r ~~ Failure; my $x = $failed ?? $r.exception !! Nil; $r.defined;
    ('Failure' => $failed, 'exception' => $x ~~ X::Cannot::Empty, 'still empty' => +@a == 0) };
law 'pop and shift subs of an empty array fail too', <pop shift>, -> $what { my @a;
    my $r = $what eq 'pop' ?? pop(@a) !! shift(@a); my $failed = $r ~~ Failure; $r.defined; $failed };

# Typed and native arrays.
law 'a typed array pushes and pops as an untyped one', @two, -> $l, $m { my Int @a = @$l; my @b = @$l;
    @a.push(|@$m); @b.push(|@$m); @a.unshift(|@$m); @b.unshift(|@$m); my $p = !@b || @a.pop === @b.pop; my $s = !@b || @a.shift === @b.shift;
    ('pop' => $p, 'shift' => $s, 'contents' => alike(@a.List, @b.List), 'of' => @a.of === Int) };
law 'a typed array refuses a value of another type', @lists, -> $l { my Int @a = @$l;
    ('push' => dies-with(X::TypeCheck, { @a.push('x') }), 'unshift' => dies-with(X::TypeCheck, { @a.unshift('x') }),
     'append' => dies-with(X::TypeCheck, { @a.append('x', 'y') }), 'unchanged' => alike(@a.List, $l.List)) };
law 'a native int array pushes and pops as an untyped one', @two, -> $l, $m { my int @a = @$l; my @b = @$l;
    @a.push(|@$m); @b.push(|@$m); @a.unshift(|@$m); @b.unshift(|@$m); @a.append(@$m); @b.append(@$m);
    my $p = @b ?? @a.pop == @b.pop !! True; my $s = @b ?? @a.shift == @b.shift !! True;
    ('pop' => $p, 'shift' => $s, 'contents' => alike(@a.List, @b.List)) };
law 'a native str array pushes and pops as an untyped one', lists-of(<a b cd ef>), -> $l { my str @a = @$l; my @b = @$l;
    @a.push('z'); @b.push('z'); @a.unshift('y'); @b.unshift('y');
    ('contents' => alike(@a.List, @b.List), 'pop' => @a.pop eq 'z', 'shift' => @a.shift eq 'y', 'after' => alike(@a.List, $l.List)) };

law 'append and prepend take a List, an Array, values with commas and a Seq alike; push and unshift take each of the first two as one', @two, -> $l, $m { my @m = @$m; my $after = [|$l, |$m]; my $before = [|$m, |$l]; my @wrong;
    for 'List' => { $m.List }, 'Array' => { @m }, 'Seq' => { $m.map({ $_ }) } -> $f { my (@a, @b, @c, @d); @a = @$l; @b = @$l; @c = @$l; @d = @$l; append @a, $f.value.(); @b.append($f.value.()); prepend @c, $f.value.(); @d.prepend($f.value.());
        @wrong.push($f.key) unless alike(@a, $after) && alike(@b, $after) && alike(@c, $before) && alike(@d, $before) }
    my @e = @$l; my @g = @$l; append @e, |$m; prepend @g, |$m; my @h = @$l; my @i = @$l; push @h, $m.List; unshift @i, $m.List;
    ('append and prepend' => alike(@wrong.List, ()), 'commas' => alike(@e, $after) && alike(@g, $before), 'push a List' => +@h == $l + 1 && alike(@h[*-1], $m.List), 'unshift a List' => +@i == $l + 1 && alike(@i[0], $m.List)) };

done-laws;
