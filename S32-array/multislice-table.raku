# Laws behind roast/S32-array/multislice-6e.t
# (its cases as they are: single indices with every adverb, a * beside a list, and || with a list of levels; the general
# laws are in multislice.raku, and that the answers cannot be assigned to is in multislice-readonly.raku)
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;


# What single indices and lists give, with the values of the Roast file.
my @single = (('0', '0', '0'), 42), (('"0"', '0e0', '0/1'), 42), (('*-1', '0', '0'), 42), (('0', '*-1', '0'), 42), (('*-1', '*-1', '0'), 42), (('0', '0', '1'), 666), (('0', '0', '2'), [314]), (('*-1', '*-1', '*-1'), [314]), (('0', '0', '3'), Nil), (('0', '1', '0'), Nil), (('1', '0', '0'), Nil);
my @one-way = |(('', ':!delete', ':delete') X~ ('', ':exists', ':exists:kv', ':exists:p', ':k', ':kv', ':p', ':v')), ':!exists', ':!delete:!exists';
my %single = EVAL 'use v6.e.PREVIEW; Map.new(' ~ (@single X @one-way).map(-> ($s, $a) { "'$s[0].join(';')$a' => -> \\a \{ a[$s[0].join(';')]$a \}" }).join(",\n") ~ ')';
law 'single indices, however they are written, with every adverb', (@single X @one-way).map(-> ($s, $a) { ($s[0], $s[1], $a) }).List, -> $at, $v, $adverb { my @a = [[42, 666, [314]],],; my @m = [[42, 666, [314]],],; my $there = $v.defined; my $delete = $adverb.contains(':delete'); my $said = $adverb.subst(/ ':' '!'? 'delete' /, '');
    my ($i, $j, $k) = $at.map({ .contains('*') ?? 0 !! .EVAL.Int }); $k = 2 if $at[2].contains('*'); my $where = ($i, $j, $k).map(*.Int).List; my $plain = $v ~~ Array && ($said ne '' || $delete) ?? $v.List !! $v;
    my Mu $got := %single{$at.join(';') ~ $adverb}(@a); my $want = do given $said { when '' { $there ?? $plain !! Any }; when ':exists' { $there }; when ':!exists' { !$there }; when ':exists:kv' { $there ?? ($where, True) !! () }; when ':kv' { $there ?? ($where, $plain) !! () }; when !$there { Any }; when ':exists:p' { Pair.new($where, True) }; when ':k' { $where }; when ':p' { Pair.new($where, $plain) }; default { $plain } };
    @m[0][0][$where[2]]:delete if $delete && $there; ('answer' => $want =:= Any || !$want.defined ?? !$got.defined !! alike($got<>, $want<>), 'array' => alike(@a, @m)) };
law 'a * beside a list or a block that gives one, in an array of arrays', (<0,1 1,2 0,2 2,1> X ('', ':exists', ':k', ':kv', ':p', ':exists:p', ':delete', ':delete:k', ':delete:kv', ':delete:p') X ('list', 'block')).List, -> $cols, $adverb, $as { my @a = [1, 2, 3], [4, 5, 6], [7, 8, 9]; my @m = [1, 2, 3], [4, 5, 6], [7, 8, 9]; my @c = $cols.split(',').map(*.Int);
    my &cut = EVAL 'use v6.e.PREVIEW; -> \a { a[*;' ~ ($as eq 'list' ?? $cols !! '{' ~ $cols ~ '}') ~ ']' ~ $adverb ~ ' }'; my $got = cut(@a).List; my $said = $adverb.subst(':delete'); my @p = (^3 X @c).map({ (.[0].Int, .[1].Int) }); my &v = { $_[0] * 3 + $_[1] + 1 };
    my $want = do given $said { when '' { @p.map(&v) }; when ':exists' { @p.map({ True }) }; when ':k' { @p }; when ':kv' { @p.map({ |($_, v($_)) }) }; when ':p' { @p.map({ Pair.new($_, v($_)) }) }; default { @p.map({ Pair.new($_, True) }) } };
    if $adverb.contains('delete') { for @p -> ($r, $c) { @m[$r][$c]:delete } }; ('answer' => alike($got, $want.List), 'array' => alike(@a, @m)) };
law '|| takes a list of levels, also a list with one index, and makes what is not there', ((0, 1), (1, 0), (2, 5)), -> $x, $y { my @a; my @levels := ($x, $y), 0; my $first = (@a[|| @levels] = 42, 666); my $made = @a[$x][0] === 42 && @a[$y][0] === 666; my $gone = (@a[|| @levels]:delete); my $second = (@a[|| ($x, $y), 1] = 333, 444);
    ('assigned' => alike($first.List, (42, 666)), 'made' => $made, 'deleted' => alike($gone.List, (42, 666)), 'made again' => alike($second.List, (333, 444)) && alike(@a[$x], [Any, 333]), 'one index' => alike(@a[|| $y]<>, [Any, 444])) };

done-laws;
