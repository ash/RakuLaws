# Laws behind roast/S09-subscript/slice.t
# Not covered: [* .. *] and `.= [1, 2]` (skipped for Rakudo in Roast); a lazy Slip in the middle of an index list (todo, "questionable")
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Arrays of distinct letters, and index lists that may reach past the end and may be nested.
my @sizes = (0 .. 7).list;
sub letters($n) { ('a' .. 'z').head($n).List }
sub nested($depth) { (^(1 + rnd(3))).map({ $depth && rnd(3) == 0 ?? nested($depth - 1) !! rnd(9) }).eager.List }
my @flat = (^200).map({ (one-of(@sizes), (^rnd(6)).map({ rnd(9) }).eager.List) }).eager.List;
my @deep = (^200).map({ (one-of(@sizes), (|nested(2), nested(1)).List) }).eager.List;

# The model: each index is looked up by itself, and a list of indices gives a list.
# &one gives a list of what one index adds to the answer: nothing, one value, or a key and a value.
sub model($idx, &one) { $idx.map({ $_ ~~ List ?? (model($_, &one),).Slip !! one($_).Slip }).List }
# As plain lists. An inner list with nothing to show is left out: whether it leaves an empty list behind is not specified.
sub plain($x) { $x ~~ Positional ?? $x.map({ $_ ~~ Positional ?? do { my $in = plain($_); $in.elems ?? ($in,).Slip !! Empty } !! $_ }).List !! $x }

law 'a slice is the list of its elements', @flat, -> $n, $i { my @a = letters($n); alike(@a[$i.list].List, $i.map({ @a[$_] }).List) };
law 'the index list may be an array, a Seq or written with commas', @flat.grep({ $_[1].elems == 2 }).List, -> $n, $i { my @a = letters($n); my @i = $i.list; my ($x, $y) = $i.list; my $want = @a[$i.list].List;
    ('Array' => alike(@a[@i].List, $want), 'Seq' => alike(@a[$i.map(* + 0)].List, $want), 'commas' => alike(@a[$x, $y].List, $want), 'slipped' => alike(@a[|$i].List, $want)) };
law 'an index list in an index list gives a list in the slice', @deep, -> $n, $i { my @a = letters($n); alike(plain(@a[$i.list]), plain(model($i, { (@a[$_],) }))) };

# Every adverb, and every pair of adverbs Roast tries, on nested index lists.
my %adverb =
    ':exists'  => (-> @a, $i { @a[$i.list]:exists },  -> @a { -> $k { ($k < @a,) } }),
    ':!exists' => (-> @a, $i { @a[$i.list]:!exists }, -> @a { -> $k { ($k >= @a,) } }),
    ':k'       => (-> @a, $i { @a[$i.list]:k },       -> @a { -> $k { $k < @a ?? ($k,) !! () } }),
    ':!k'      => (-> @a, $i { @a[$i.list]:!k },      -> @a { -> $k { ($k,) } }),
    ':v'       => (-> @a, $i { @a[$i.list]:v },       -> @a { -> $k { $k < @a ?? (@a[$k],) !! () } }),
    ':kv'      => (-> @a, $i { @a[$i.list]:kv },      -> @a { -> $k { $k < @a ?? ($k, @a[$k]) !! () } }),
    ':!kv'     => (-> @a, $i { @a[$i.list]:!kv },     -> @a { -> $k { ($k, @a[$k]) } }),
    ':p'       => (-> @a, $i { @a[$i.list]:p },       -> @a { -> $k { $k < @a ?? ($k => @a[$k],) !! () } }),
    ':!p'      => (-> @a, $i { @a[$i.list]:!p },      -> @a { -> $k { ($k => @a[$k],) } }),
    ':exists:kv'   => (-> @a, $i { @a[$i.list]:exists:kv },   -> @a { -> $k { $k < @a ?? ($k, True) !! () } }),
    ':exists:!kv'  => (-> @a, $i { @a[$i.list]:exists:!kv },  -> @a { -> $k { ($k, $k < @a) } }),
    ':!exists:kv'  => (-> @a, $i { @a[$i.list]:!exists:kv },  -> @a { -> $k { $k < @a ?? ($k, False) !! () } }),
    ':!exists:!kv' => (-> @a, $i { @a[$i.list]:!exists:!kv }, -> @a { -> $k { ($k, $k >= @a) } }),
    ':exists:p'    => (-> @a, $i { @a[$i.list]:exists:p },    -> @a { -> $k { $k < @a ?? ($k => True,) !! () } }),
    ':exists:!p'   => (-> @a, $i { @a[$i.list]:exists:!p },   -> @a { -> $k { ($k => $k < @a,) } }),
    ':!exists:p'   => (-> @a, $i { @a[$i.list]:!exists:p },   -> @a { -> $k { $k < @a ?? ($k => False,) !! () } }),
    ':!exists:!p'  => (-> @a, $i { @a[$i.list]:!exists:!p },  -> @a { -> $k { ($k => $k >= @a,) } });
law 'every adverb on a slice is that adverb on each index', @flat, -> $n, $i { my @a = letters($n); %adverb.keys.sort.map({ my (&slice, &one) = %adverb{$_}.list; $_ => alike(plain(slice(@a, $i)), plain(model($i, one(@a)))) }).List };
law 'on a nested slice as well, each answer where its index stands', @deep.head(120).List, -> $n, $i { my @a = letters($n); %adverb.keys.sort.map({ my (&slice, &one) = %adverb{$_}.list; $_ => alike(plain(slice(@a, $i)), plain(model($i, one(@a)))) }).List };

# With :delete, each index is asked for once, so that the order of deleting does not matter.
sub once($i) { my %seen; my sub walk($l) { $l.map({ $_ ~~ List ?? (walk($_),).Slip !! (%seen{$_}++ ?? Empty !! $_) }).List }; walk($i) }
my @unique = @deep.head(120).map({ ($_[0], once($_[1])) }).List;
my %deleting =
    ':delete'            => (-> @a, $i { @a[$i.list]:delete },            -> @b { -> $k { (@b[$k],) } }),
    ':delete:exists'     => (-> @a, $i { @a[$i.list]:delete:exists },     -> @b { -> $k { ($k < @b,) } }),
    ':delete:!exists'    => (-> @a, $i { @a[$i.list]:delete:!exists },    -> @b { -> $k { ($k >= @b,) } }),
    ':delete:k'          => (-> @a, $i { @a[$i.list]:delete:k },          -> @b { -> $k { $k < @b ?? ($k,) !! () } }),
    ':delete:!k'         => (-> @a, $i { @a[$i.list]:delete:!k },         -> @b { -> $k { ($k,) } }),
    ':delete:v'          => (-> @a, $i { @a[$i.list]:delete:v },          -> @b { -> $k { $k < @b ?? (@b[$k],) !! () } }),
    ':delete:kv'         => (-> @a, $i { @a[$i.list]:delete:kv },         -> @b { -> $k { $k < @b ?? ($k, @b[$k]) !! () } }),
    ':delete:!kv'        => (-> @a, $i { @a[$i.list]:delete:!kv },        -> @b { -> $k { ($k, @b[$k]) } }),
    ':delete:p'          => (-> @a, $i { @a[$i.list]:delete:p },          -> @b { -> $k { $k < @b ?? ($k => @b[$k],) !! () } }),
    ':delete:!p'         => (-> @a, $i { @a[$i.list]:delete:!p },         -> @b { -> $k { ($k => @b[$k],) } }),
    ':delete:exists:kv'  => (-> @a, $i { @a[$i.list]:delete:exists:kv },  -> @b { -> $k { $k < @b ?? ($k, True) !! () } }),
    ':delete:exists:!p'  => (-> @a, $i { @a[$i.list]:delete:exists:!p },  -> @b { -> $k { ($k => $k < @b,) } });
sub all-of($i) { $i.map({ $_ ~~ List ?? |all-of($_) !! $_ }).List }
# What is left: the elements not named, and no holes at the end.
sub deletes($name, $n, $i) { my (&slice, &one) = %deleting{$name}.list; my @a = letters($n); my @b = letters($n); my $got = plain(slice(@a, $i)); my %gone = all-of($i).map({ $_ => 1 });
    my @left = (^$n).grep({ !%gone{$_} }); my $size = @left ?? @left.tail + 1 !! 0;
    ("$name answers" => alike($got, plain(model($i, one(@b)))), "$name leaves" => alike((^@a.elems).grep({ @a[$_]:exists }).List, @left.List), "$name size" => equal(@a.elems, $size)).Slip }
law ':delete with every other adverb answers for each index, and deletes it', @unique.map({ ($_[0], all-of($_[1])) }).List, -> $n, $i { %deleting.keys.sort.map({ deletes($_, $n, $i) }).List };
law 'on a nested slice as well', @unique, -> $n, $i { %deleting.keys.sort.map({ deletes($_, $n, $i) }).List };

# Ranges, sequences and stars.
law 'an endless index list stops at the end of the array', @sizes, -> $n { my @a = letters($n); my $l = letters($n);
    ('0 .. *' => alike(@a[0 .. *].List, $l), '0 ..^ *' => alike(@a[0 ..^ *].List, $l), '0 .. Inf' => alike(@a[0 .. Inf].List, $l), '0 ...^ *' => alike(@a[0 ... *].List, $l), '*' => alike(@a[*].List, $l), 'zen' => alike(@a[].List, $l),
     'lazy' => alike(@a[lazy 0 .. 100].List, $l), 'a List' => alike($l[0 .. *].List, $l)) };
law 'an endless sequence picks its elements', triples-of(@sizes, (0 .. 3).list, (1 .. 3).list, :n(60)), -> $n, $from, $by { my @a = letters($n); alike(@a[$from, $from + $by ... *].List, (^$n).grep({ $_ >= $from && ($_ - $from) %% $by }).map({ @a[$_] }).List) };
law 'a cached endless index list can be used again', @sizes, -> $n { my @i := (0 ... *).cache; my @a = letters($n); @a[@i].List eqv @a.List && @a[@i].List eqv @a.List && @a[@i].List eqv @a.List };
law 'a finite range inside the array is the part of it', triples-of(@sizes, @sizes, @sizes, :n(150)), -> $n, $i, $j { my @a = letters($n); my $hi = $j min $n - 1; my @want = (^$n).grep({ $i <= $_ <= $hi }).map({ @a[$_] });
    $i <= $n && $j < $n ?? alike(@a[$i .. $j].List, @want.List) && alike(@a[$i ..^ ($j + 1)].List, @want.List) !! True };
law 'a range that runs backwards gives nothing', pairs-of(@sizes, @sizes), -> $n, $i { my @a = letters($n); @a[$i + 1 .. $i].elems == 0 };
law 'a range of one index still gives a list', (1 .. 7).list, -> $n { my @a = letters($n); my $i = $n - 1; @a[$i .. $i] ~~ Positional && @a[$i .. $i].elems == 1 && @a[$i .. $i][0] === @a[$i] };
law 'i ..^ @a is the rest of the array', pairs-of(@sizes, @sizes).grep({ $_[1] <= $_[0] }).List, -> $n, $i { my @a = letters($n); alike(@a[$i ..^ @a].List, @a.skip($i).List) && alike(@a[$i .. *].List, @a.skip($i).List) && alike(@a[$i .. * - 1].List, @a.skip($i).List) };
law 'a range in a list of indices is a list in the slice', triples-of((4 .. 7).list, (0 .. 1).list, (2 .. 3).list, :n(40)), -> $n, $i, $j { my @a = letters($n); alike(plain(@a[0, $i .. $j]), (@a[0], ($i .. $j).map({ @a[$_] }).List)) };
law 'a block index is given the number of elements', (1 .. 7).list, -> $n { my @a = letters($n); @a[{ $^n - 1 }] === @a[*-1] && @a[* - 1] === @a[$n - 1] && @a[{ $_ - $_ }] === @a[0] && alike(@a[(* - 1, 0)].List, (@a[$n - 1], @a[0])) };
law '[**] gives the leaves', (0 .. 6).list, -> $n { my $x = [9]; for ^$n { $x = [$_, $x] }; my @a = $x.list; alike(@a[**].List, (|(^$n).reverse, 9)) };

# Slices as places.
law 'assigning to a slice assigns to each index, nested or not', @unique, -> $n, $i { my @a = letters($n); my @b = letters($n); my @flat = all-of($i); my @v = 1 .. @flat.elems;
    @a[$i.list] = @v; @b[@flat[$_]] = @v[$_] for ^@flat; alike(@a, @b) };
law 'binding to a slice does the same, and binds', @unique.grep({ $_[1].elems }).List, -> $n, $i { my @a = letters($n); my @b = letters($n); my @flat = all-of($i); my @v := (1 .. @flat.elems).List;
    @a[$i.list] := @v; @b[@flat[$_]] = @v[$_] for ^@flat; ('values' => alike(@a, @b), 'bound' => @flat.elems == 0 || throws-a({ @a[@flat[0]] = 5 })) };
law 'a slice assignment returns the slice; surplus values are dropped', pairs-of((2 .. 7).list, (0 .. 5).list, :n(40)), -> $n, $i { my @a = letters($n); my $j = $i + 1; my $r = (@a[$i, $j] = <A B C D>); alike($r.List, ('A', 'B')) && @a[$i] eq 'A' && @a[$j] eq 'B' };
law 'a lazy index list assigns too', (5 .. 8).list, -> $n { my @a = letters($n); @a[lazy 1, 2, 4] = 'x' ... *; my @b = letters($n); @b[1, 2, 4] = 'x', 'y', 'z'; alike(@a, @b) };
law 'a slice of a Buf can be read and assigned', int-lists(:n(40), :max(6)).grep(*.elems > 1).List, -> $l { my $v = $l.map(* + 5).List; my $b = Buf.new(0 xx $v.elems); $b[^$v.elems] = $v.list; alike($b, Buf.new($v)) && alike($b[0, 1].List, $v.head(2).List) };
law 'a slice of a hash value that is a list', int-lists(:n(40)), -> $l { my %h; %h<a> = $l.List; alike(%h<a>[*].List, $l.List) && alike(%h<a>[0, 1].List, ($l.List)[0, 1].List) };

# The rest of the adverbs, alone and with :delete.
law ':!v answers for each index, with nothing where there is nothing, for an array and for a list', @deep.head(120).List, -> $n, $i { my @a = letters($n); my $l = letters($n); my sub known($x) { $x.map({ $_ ~~ List ?? known($_).item !! $_ // '-' }).List }
    ('array' => alike(known(plain(@a[$i.list]:!v)), known(plain(model($i, { (@a[$_],) })))), 'list' => alike(known(plain($l[$i.list]:!v)), known(plain(model($i, { ($l[$_],) }))))) };
law ':!delete answers as the plain slice and deletes nothing', @deep.head(120).List, -> $n, $i { my @a = letters($n); my $plain = plain(@a[$i.list]); ('answers' => alike(plain(@a[$i.list]:!delete), $plain), 'deletes nothing' => alike(@a.List, letters($n).List)) };
my %also =
    ':delete:!v'          => (-> @a, $i { @a[$i.list]:delete:!v },          -> @b { -> $k { (@b[$k],) } }),
    ':delete:!exists:kv'  => (-> @a, $i { @a[$i.list]:delete:!exists:kv },  -> @b { -> $k { $k < @b ?? ($k, False) !! () } }),
    ':delete:exists:!kv'  => (-> @a, $i { @a[$i.list]:delete:exists:!kv },  -> @b { -> $k { ($k, $k < @b) } }),
    ':delete:!exists:!kv' => (-> @a, $i { @a[$i.list]:delete:!exists:!kv }, -> @b { -> $k { ($k, $k >= @b) } }),
    ':delete:exists:p'    => (-> @a, $i { @a[$i.list]:delete:exists:p },    -> @b { -> $k { $k < @b ?? ($k => True,) !! () } }),
    ':delete:!exists:p'   => (-> @a, $i { @a[$i.list]:delete:!exists:p },   -> @b { -> $k { $k < @b ?? ($k => False,) !! () } }),
    ':delete:!exists:!p'  => (-> @a, $i { @a[$i.list]:delete:!exists:!p },  -> @b { -> $k { ($k => $k >= @b,) } });
%deleting{.key} = .value for %also;
law ':delete with the negated adverbs answers for each index, nested or not, and deletes it', (|@unique, |@unique.map({ ($_[0], all-of($_[1])) })).List, -> $n, $i { %also.keys.sort.map({ deletes($_, $n, $i) }).List };

# Other things to take a slice of, and other index lists.
law 'a slice of a literal is the elements it names', lists-of((0 .. 3).list, :n(60)), -> $i { my @want = $i.map({ 'abcd'.substr($_, 1) }); ('< >' => alike(<a b c d>[$i.list].List, @want.List), '[< >]' => alike([<a b c d>][$i.list].List, @want.List), '( )' => alike(('a', 'b', 'c', 'd')[$i.list].List, @want.List)) };
law 'a finite sequence as the index list names its elements', triples-of(@sizes.grep(* > 1).List, (0 .. 6).list, (0 .. 6).list, :n(294)).grep({ $_[1] < $_[0] && $_[2] < $_[0] }).List, -> $n, $i, $j { my @a = letters($n); my @k = $i <= $j ?? $i .. $j !! ($j .. $i).reverse; ('i ... j' => alike(@a[$i ... $j].List, @k.map({ @a[$_] }).List), 'written out' => alike(@a[0 ... $n - 1].List, @a.List)) };
law 'a slice bound to a variable takes what fits, in the places it names', pairs-of((3 .. 7).list, (0 .. 5).list, :n(40)).grep({ $_[1] + 1 < $_[0] }).List, -> $n, $i { my @a = letters($n); my @s := @a[$i, $i + 1]; my $r = (@s = <A B C D>); my @want = letters($n); @want[$i] = 'A'; @want[$i + 1] = 'B'; ('given back' => same-str(~$r, 'A B'), 'array' => alike(@a.List, @want.List)) };
law 'an array variable holds an Array, whatever was assigned', (<1 2 3>, (), (1 .. 4), 'x', (1, (2, 3))), -> $v { my @a = $v; my @b = $v.list; @a.WHAT === Array && @b.WHAT === Array && @b ~~ Positional };
law 'a cached lazy index list can be used again, shorter than the array or longer', pairs-of(@sizes, (1 .. 4).list), -> $n, $k { my @a = letters($n); my @i := (lazy (0 .. $k).map(*.self)).cache; my @times = (^3).map({ @a[@i].List }); so(@times.map({ $_ eqv @a[0 .. ($k min $n - 1)].List }).all) };
# A lazy list of indices stops before the first that is not there; a list in it that is not lazy does not.
my @past = pairs-of((4 .. 7).list, (1 .. 4).list, :n(16));
sub there($n, @i) { @i.grep(* < $n).List }
law 'a lazy list inside an index list gives a list, up to the end of the array', @past, -> $n, $k { my @a = letters($n); my @in = $n - 2 .. $n - 3 + $k; my $sub = @a[there($n, @in)].List;
    ('last' => alike(@a[1, (lazy @in)].map(*.List).List, (@a[1].List, $sub)), 'in the middle' => alike(@a[1, (lazy @in), 2].map(*.List).List, (@a[1].List, $sub, @a[2].List)), 'in a lazy list' => alike(@a[lazy 1, 0, ($n - 1, $n)].map(*.List).List, (@a[1].List, @a[0].List, (@a[$n - 1], Any))), 'four of them' => alike(@a[lazy 1, 2, ($n - 1, $n), 0].map(*.List).List, (@a[1].List, @a[2].List, (@a[$n - 1], Any), @a[0].List)), 'and then past the end' => alike(@a[lazy 1, ($n - 1, $n), 2, $n].map(*.List).List, (@a[1].List, (@a[$n - 1], Any), @a[2].List))) };
law 'assigning or binding to such a slice gives a value to each place in turn', @past, -> $n, $k { my @in = $n - 2 .. $n - 3 + $k; my @there = there($n, @in); my $m = @there.elems; my @v = 'p' .. 'z';
    my sub after(@at) { my @w = letters($n); @w[@at[$_]] = @v[$_] for ^@at; @w.List }; my sub lists($l) { $l.map(*.List).List }
    my @a = letters($n); my @b = @a; my @c = @a; my @d = @a; my @e = @a; my @f = @a; my $inner = @v[1 .. $m].List; my $next = @v[$m + 1];
    my $ra = lists(@a[0, (lazy @in)] = 'p' ... *); my $rb = lists(@b[0, (lazy @in)] := 'p' ... *); my $rc = lists(@c[0, (lazy @in), 1] = 'p' ... *); my $rd = lists(@d[0, (lazy @in), 1] := 'p' ... *); my $re = lists(@e[lazy 0, 1, ($n - 1, $n)] = 'p' ... *); my $rf = lists(@f[lazy 0, 1, ($n - 1, $n)] := 'p' ... *);
    my $three = (('p',), $inner, ($next,)); my $lazy = (('p',), ('q',), ('r', 's'));
    ('=, last' => alike($ra, (('p',), $inner)) && alike(@a.List, after((0, |@there))), ':=, last' => alike($rb, (('p',), $inner)) && alike(@b.List, after((0, |@there))), '=, in the middle' => alike($rc, $three) && alike(@c.List, after((0, |@there, 1))), ':=, in the middle' => alike($rd, $three) && alike(@d.List, after((0, |@there, 1))),
     '=, lazy outside' => alike($re, $lazy) && alike(@e.List, after((0, 1, $n - 1, $n))), ':=, lazy outside' => alike($rf, $lazy) && alike(@f.List, after((0, 1, $n - 1, $n)))) };

done-laws;
