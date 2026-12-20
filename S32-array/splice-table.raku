# Laws behind roast/S32-array/splice.t
# (its table as it is: every way to call splice, on arrays of every native integer type too; the general laws are in
# splice.raku and edges.raku)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# What is in the array, the arguments, what comes back and what is left. SELF stands for the array itself.
my class Self { }; my &half = { ($^n / 2).Int }; my &less = { $^n - 1 };
my @rows = (1 .. 10, (), 1 .. 10, ()), (1 .. 12, (0, 1), (1,), 2 .. 12), (1 .. 10, (8, 2), (9, 10), 1 .. 8), (1 .. 10, (<8>, <2>), (9, 10), 1 .. 8), (1 .. 10, (7,), (8, 9, 10), 1 .. 7), (1 .. 10, (7, *), (8, 9, 10), 1 .. 7),
    (1 .. 10, (10,), (), 1 .. 10), (1 .. 10, (*,), (), 1 .. 10), (1 .. 10, (*-3,), (8, 9, 10), 1 .. 7), (1 .. 10, (*-3, 2), (8, 9), (|(1 .. 7), 10)), (1 .. 10, (*-3, *-1), (8, 9), (|(1 .. 7), 10)),
    (^10, (10, 0), (), ^10), (^10, (*, 0), (), ^10), (^10, (*-10, 0), (), ^10), (^10, (10, 0, 10, 11), (), ^12), (^10, (*, 0, 10, 11), (), ^12), (^10, (10, 0, Self), (), (|^10, |^10)), (^10, (*, 0, Self), (), (|^10, |^10)),
    (2 .. 9, (0, 0, 0, 1), (), ^10), (^10, (0, 0), (), ^10), (^10, (0, 0, Self), (), (|^10, |^10)), (^10, (0, 10, Self), ^10, ^10),
    (^10, (5, 1, 42), (5,), (|^5, 42, |(6 .. 9))), (^10, (5, 1, ^3), (5,), (|^5, |^3, |(6 .. 9))), (^10, (5, 1), (5,), (|^5, |(6 .. 9))), (^9, (5, 1, Self), (5,), (|^5, |^9, |(6 .. 8))),
    (^10, (5, 0, 42), (), (|^5, 42, |(5 .. 9))), (^10, (5, 0, ^3), (), (|^5, |^3, |(5 .. 9))), (^10, (5, 0), (), ^10), (^9, (5, 0, Self), (), (|^5, |^9, |(5 .. 8))),
    ((), (0, 1), (), ()), ((), (0, 1, 1, 2), (), (1, 2)), ((), (0, *, 1, 2), (), (1, 2)), (1 .. 3, (*, *), (), 1 .. 3), (1 .. 3, (*, *, 4, 5, 6), (), 1 .. 6),
    (1 .. 4, (&half, *), (3, 4), (1, 2)), (1 .. 4, (&half, *, 42), (3, 4), (1, 2, 42)), (1 .. 4, (2, &less, 42), (3,), (1, 2, 42, 4)), (1 .. 4, (&half, 1, 42), (3,), (1, 2, 42, 4)), (1 .. 4, (&half, &less, 42), (3,), (1, 2, 42, 4)),
    |((*,), (*, *), (*, 2), (*, { 2 })).map({ (1 .. 3, $_, (), 1 .. 3) }), |((*, *), (*, 2), (*, { 2 })).map({ |((1 .. 3, (|$_, [4, 5, 6]), (), 1 .. 6), (1 .. 3, (|$_, 4, 5, 6), (), 1 .. 6)) }),
    |(({ 2 },), ({ 2 }, *), ({ 2 }, 1), ({ 2 }, { 1 }), (2,), (2, *), (2, 1), (2, { 1 })).map({ (1 .. 3, $_, (3,), (1, 2)) }), |(({ 2 }, *), ({ 2 }, 1), ({ 2 }, { 1 }), (2, *), (2, 1), (2, { 1 })).map({ |((1 .. 3, (|$_, [4, 5, 6]), (3,), (1, 2, 4, 5, 6)), (1 .. 3, (|$_, 4, 5, 6), (3,), (1, 2, 4, 5, 6))) });
my %new = 'Array' => { my @ = @$_ }, 'Array[Int]' => { my Int @ = @$_ }, 'array[int]' => { my int @ = @$_ }, 'array[int8]' => { my int8 @ = @$_ }, 'array[int16]' => { my int16 @ = @$_ }, 'array[int32]' => { my int32 @ = @$_ }, 'array[int64]' => { my int64 @ = @$_ }, 'array[uint8]' => { my uint8 @ = @$_ };
law 'splice, called in every way, gives and leaves arrays of the same type, also of any native integer', (%new.keys.sort X (^@rows)).List, -> $type, $row { my ($in, $with, $out, $left) = @rows[$row].list; my @parts;
    for <sub method> -> $how { my @a := %new{$type}($in); my $of = @a.WHAT; my \with = $with.map({ $_ === Self ?? slip(@a,) !! $_ }).List; my \got = $how eq 'sub' ?? splice(@a, |with) !! @a.splice(|with);
        @parts.push("$how: given back" => alike(got.List.map(+*).List, $out.List), "$how: left" => alike(@a.List.map(+*).List, $left.List), "$how: types" => got.WHAT === $of && @a.WHAT === $of) }; @parts.List };
law 'what is past the ends is refused for arrays of every type, with what it is, what was given and the range', (%new.keys.sort X ((11, 1, 'Offset', 11, '0..10'), (-1, 1, 'Offset', -1, '0..10'), (*-11, 1, 'Offset', -1, '0..10'), (3, -1, 'Size', -1, '0..^7'), (3, *-8, 'Size', -1, '0..^7')) X <sub method>).map({ (.[0], |.[1], .[2]) }).List, -> $type, $off, $size, $what, $got, $range, $how { my @a := %new{$type}(^10);
    my $e = exception-of({ $how eq 'sub' ?? splice(@a, $off, $size) !! @a.splice($off, $size) }); ('type' => $e ~~ X::OutOfRange, 'what' => same-str($e.?what // '', "$what argument to splice"), 'got' => same-str(~($e.?got // ''), ~$got), 'range' => same-str(($e.?range // '').gist.subst(/ ^ '0..^11' $ /, '0..10'), $range), 'unchanged' => alike(@a.List.map(+*).List, (^10).List)) };
law 'an endless list is not spliced into an array of any type', (%new.keys.sort X <sub method>).List, -> $type, $how { my @a := %new{$type}(^10); my $e = exception-of({ $how eq 'sub' ?? splice(@a, 0, 0, 1 .. Inf) !! @a.splice(0, 0, 1 .. Inf) }); ('type' => $e ~~ X::Cannot::Lazy, 'action' => same-str($e.?action // '', 'splice in'), 'unchanged' => alike(@a.List.map(+*).List, (^10).List)) };
law 'a condition that splices an empty array is false', (1, 3, 10).list, -> $n { my @e = (); my $i = 0; while splice(@e, 0, $n) { last if ++$i > 5 }; my $j = 0; while @e.splice(0, $n) { last if ++$j > 5 }; my @f = 1 .. 10; my $k = 0; while splice(@f, 0, $n) { last if ++$k > 20 }; ('sub' => $i == 0, 'method' => $j == 0, 'runs out' => equal($k, (10 / $n).ceiling)) };

done-laws;
