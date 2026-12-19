# Laws behind roast/S32-array/elems.t, end.t, bool.t and create.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = flat int-lists, lists-of(<a b c d>, :n(60));
my @scalars = flat (-3 .. 3), 'a', '', 1.5, 2e0, True, Any, Int;

# Whether the code throws, or returns a Failure of, the given exception type.
sub dies-with($type, &code) {
    my $ok = False;
    { my $r = code(); if $r ~~ Failure { $ok = $r.exception ~~ $type; $r.defined } ; CATCH { default { $ok = $_ ~~ $type } } }
    $ok
}

# ---- elems, end, Bool ----

law 'elems is the number of elements',            (0 .. 40).list, -> $n { my @a = ^$n; equal(@a.elems, $n) };
law 'end is elems - 1',                           @lists, -> $l { my @a = @$l; equal(@a.end, @a.elems - 1) };
law 'an array is true when it has elements',      @lists, -> $l { my @a = @$l;
    ('Bool' => @a.Bool === (@a.elems > 0), '?' => ?@a === (@a.elems > 0), 'so' => so(@a) === (@a.elems > 0), 'if' => (@a ?? True !! False) === (@a.elems > 0),
     'not' => !@a === (@a.elems == 0)) };
law 'an array as a number is its elems',          @lists, -> $l { my @a = @$l;
    ('+' => +@a === @a.elems, 'Int' => @a.Int === @a.elems, 'Numeric' => @a.Numeric === @a.elems) };
law 'the last element is at end',                 @lists.grep(*.elems).list, -> $l { my @a = @$l; @a[@a.end] === @a[*-1] && @a[@a.end] === @a.tail };
law 'the subs do what the methods do',            @lists, -> $l { my @a = @$l; elems(@a) === @a.elems && end(@a) === @a.end };
law 'an array in a scalar, a List and an Array agree', @lists, -> $l { my @a = @$l; my $item = [@a]; my $list = @a.List;
    ('item elems' => equal($item.elems, +@a), 'item end' => equal($item.end, @a.end), 'list elems' => equal($list.elems, +@a),
     'list end' => equal($list.end, @a.end), 'list Bool' => $list.Bool === @a.Bool) };
law 'an array inside a list counts as one',       @lists, -> $l { my @a = @$l; elems((@a,)) === 1 && end((@a,)) === 0 && ?(@a,) === True };
law 'a scalar has one element',                   @scalars, -> $x { $x.elems === 1 && $x.end === 0 };
law 'elems and end take one argument',            <elems end>, -> $name { use MONKEY-SEE-NO-EVAL;
    dies-with(X::TypeCheck::Argument, { EVAL "$name\(1, 2, 3, 4)" }) };
law 'assigning a range gives its elems',          pairs-of((0 .. 9), (0 .. 9)), -> $from, $to { my @a = $from .. $to;
    equal(@a.elems, ($to - $from + 1) max 0) && @a.Bool === ($from <= $to) };
law 'elems follows the mutators',                 @lists, -> $l { my @a = @$l; my $n = @a.elems;
    @a.push(1); my $p = @a.elems == $n + 1; @a.unshift(1, 2); my $u = @a.elems == $n + 3; @a.pop; @a.shift; my $s = @a.elems == $n + 1;
    @a[@a.elems + 4] = 0; my $g = @a.elems == $n + 6; @a = (); ('push' => $p, 'unshift' => $u, 'pop and shift' => $s, 'gap' => $g, 'emptied' => @a.elems == 0 && @a.end == -1) };

# ---- making arrays ----

law 'Array.new, [ ] and assignment make the same array', @lists, -> $l { my @a = @$l;
    ('new' => alike(Array.new(|@a), @a), 'brackets' => alike([|@a], @a), 'circumfix' => alike(circumfix:<[ ]>(@a), @a),
     'type' => Array.new(|@a).WHAT === Array, 'List.Array' => alike(@a.List.Array, @a)) };
law 'a typed array takes values of its type and no others', int-lists, -> $l { my @a = @$l;
    ('Int' => alike(Array[Int].new(|@a).List, @a.List), 'of' => Array[Int].new(|@a).of === Int,
     'refuses' => dies-with(X::TypeCheck, { Array[Int].new(|@a, 'Foo') }), 'Str refuses' => dies-with(X::TypeCheck, { Array[Str].new(1, 'Foo') })) };
law 'the elements of an Array made from a List can be assigned to', int-lists, -> $l { my $a = $l.List.Array;
    $_++ for @$a; alike($a, [$l.map(* + 1)]) };
law 'a clone has the same elements and a life of its own', @lists, -> $l { my @a = @$l; my @b = @a.clone; my $same = alike(@b, @a);
    @b.push(42); @b.unshift(41); @b[1] = 40 if @b > 1; my $kept = alike(@a, [@$l]);
    my @c = @a.clone; @a.push(1); @a.shift; ('same' => $same, 'original kept' => $kept, 'clone kept' => alike(@c, [@$l])) };
law 'the type object clones to itself',           [Array, List], -> $t { $t.clone === $t };

done-laws;
