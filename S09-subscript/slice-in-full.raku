# Laws behind roast/S09-subscript/: the slices of those files, with the exact lists they give and the array they leave
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub got($program) { my Mu $r; my $e = exception-of({ $r = EVAL $program }); $e.defined ?? "died: $e.^name()" !! $r }
sub by-example($name, @programs) { law $name, @programs, -> $program, $want { alike(got($program), $want) } }

by-example 'a slice of an array of four, by lists, arrays, ranges and sequences', (
    |(('[0,1,2]', (3, 7, 9)), ('[(0,1,2)]', (3, 7, 9)), ('[0,0,2,1,1,2]', (3, 3, 9, 7, 7, 9)), ('[@slice]', (7, 9)), ('[@slice[1]]', 9), ('[@slice[0,1]]', (7, 9)), ('[0..1]', (3, 7)), ('[0,(1,2)]', (3, (7, 9))), ('[0,1..2]', (3, (7, 9))), ('[0..1,2,3]', ((3, 7), 9, 11)), ('[0...3]', (3, 7, 9, 11)), ('[0...*]', (3, 7, 9, 11)),
       ('[0,2...*]', (3, 9)), ('[1,3...*]', (7, 11)), ('[2..1]', ()), ('[0..0]', (3,)), ('[(0,1,1) >>+<< (0,0,1)]', (3, 7, 9))).map(-> ($index, $want) { ('my @array = (3,7,9,11); my @slice = (1,2); @array' ~ $index, $want).item }),
    ('my @array = 3, 7, 9; my %slice = (0=>3, 1=>7, 2=>9); (@array[%slice.keys].sort.List, @array[%slice.keys.sort].List)', ((3, 7, 9), (3, 7, 9))), ('my @array = 1, 2, 3; my @other = @array[2..1]; +@other', 0),
    ('my @array = <a b c d>; my @slice := @array[1,2]; my $r = ~(@slice = <A B C D>); ($r, @array.join)', ('A B', 'aABd')), ('~(<a b c d>[1,2])', 'b c'), ('~([<a b c d>][1,2])', 'b c'), ('my @a1 = 1,2,3,4, 5; my @a2 = @a1[2 ..^ @a1]; my @a3 = @a2[1..^ @a2]; @a3.join("|")', '4|5'),
    ('my $b = Buf.new(0, 0); $b[0, 1] = 2, 3; $b', Buf.new(2, 3)), ('my %h; %h<a> = ("1","3","4"); %h<a>[*]', ('1', '3', '4')), ('my @a = 0,[1,[2,[3,[4,[5,[6,7,8,9]]]]]]; @a[**].List', (0, 1, 2, 3, 4, 5, 6, 7, 8, 9)), ('my @array = <1 2 3>; my $zero = 0; (@array.WHAT === Array, @array[0..1] ~~ Positional, @array[0..0] ~~ Positional, @array[$zero..$zero] ~~ Positional)', (True, True, True, True)));
by-example 'a range indexed by a range without an end, a star and a block', (('(^3)[0 ..  Inf]', (0, 1, 2)), ('(^3)[0 ..^ Inf]', (0, 1, 2)), ('(^3)[0 ..  *]', (0, 1, 2)), ('(^3)[0 ..^ *]', (0, 1, 2)), ('(^3)[*-1]', 2), ('(^3)[{ $^elems - 1 }]', 2));
by-example 'a lazy list of indices kept in a variable', (('my @a = <a b>; my @idx := (0...*).cache; (gather { @a[@idx].take xx 10 }).map(*.List).List', (<a b> xx 10).map(*.List).List), ('my @a = <a b>; my @idx := (lazy 1,).cache; (gather { @a[@idx].take xx 10 }).map(*.List).List', (('b',) xx 10).map(*.List).List));
# Roast asks for these three, and skips or todoes them for Rakudo.
by-example 'a slice by * .. *, an assignment by .= to a slice, and a list that turns lazy in the middle', (('(0,1)[* .. *]', (0, 1)), ('my @a = 42..50; my $r = (@a .= [1,2]); ($r.List, @a.List)', ((43, 44), (43, 44))), ('my @idx := 0, 1, 2, |(lazy 3, 4), 5, 6; <a b>[@idx]', <a b>));

# ---- the nested index list (3, (30, (5,))) with every adverb: the elements 3 and 5 are there, 30 is not ----

my @adverbs = (':p', (3 => 'd', ((5 => 'f',),))), (':!p', (3 => 'd', (30 => Nil, (5 => 'f',)))), (':k', (3, ((5,),))), (':!k', (3, (30, (5,)))), (':v', ('d', (('f',),))), (':!v', ('d', (Nil, ('f',)))), (':kv', (3, 'd', ((5, 'f'),))), (':!kv', (3, 'd', (30, Nil, (5, 'f')))),
    (':exists', (True, (False, (True,)))), (':!exists', (False, (True, (False,)))), (':exists:kv', (3, True, ((5, True),))), (':!exists:kv', (3, False, ((5, False),))), (':exists:!kv', (3, True, (30, False, (5, True)))), (':!exists:!kv', (3, False, (30, True, (5, False)))),
    (':exists:p', (3 => True, ((5 => True,),))), (':!exists:p', (3 => False, ((5 => False,),))), (':exists:!p', (3 => True, (30 => False, (5 => True,)))), (':!exists:!p', (3 => False, (30 => True, (5 => False,))));
# In an array, what is not there is Any and not Nil.
sub with-any($x) { $x ~~ List ?? $x.map({ with-any($_).item }).List !! $x ~~ Pair ?? ($x.value === Nil ?? ($x.key => Any) !! $x) !! $x === Nil ?? Any !! $x }
sub same-lists($a, $b) { alike(with-any($a), with-any($b)) && same-str($a.raku.subst('$', :g), $b.raku.subst('$', :g)) }
law 'a nested slice of a range, for each adverb: the exact nesting, with an empty place where nothing is left', (('', '(3, (4, (5,)))', ('d', ('e', ('f',)))), (':exists', '(3, (4, (5,)))', (True, (True, (True,)))), |@adverbs.map({ (.[0], '(3, (30, (5,)))', .[1]).item })).List, -> $adverb, $index, $want {
    same-lists(got("('a' .. 'z')[$index]$adverb"), $want) };
law 'the same of an array, with and without :delete, and the array afterwards', (('', ('d', (Any, ('f',)))), |@adverbs).List, -> $adverb, $want { my @all = 'a' .. 'f';
    my sub asked($adverbs) { got("my \@a = 'a' .. 'f'; my \$r = \@a[(3, (30, (5,)))]$adverbs; (\$r, \@a, (^\@a).map(\{ \@a[\$_]:exists }).List)") }
    my ($kept, $a) = |asked($adverb || ':!delete'); my ($deleted, $b, $there) = |asked(':delete' ~ $adverb);
    ('answer' => alike(with-any($kept), with-any($want)), 'array' => alike($a, @all), 'answer of :delete' => alike(with-any($deleted), with-any($want)), 'array after :delete' => alike($b.map(*.self).List, ('a', 'b', 'c', Any, 'e')), 'holes' => alike($there, (True, True, True, False, True))) };
law ':delete of three that are there leaves the first three', [1], -> $ { my @a = 'a' .. 'f'; my $r = @a[(3, (4, (5,)))]:delete; ('answer' => alike($r, ('d', ('e', ('f',)))), 'array' => alike(@a, ['a', 'b', 'c'])) };

# ---- lazy lists of indices, with lists in them ----

by-example 'a lazy list in a list of indices, and a list in a lazy one', (('my @a = 1..5; @a[1,(lazy 3,4,5)]', (2, (4, 5))), ('my @a = 1..5; @a[1,(lazy 3,4,5),2]', (2, (4, 5), 3)), ('my @a = 1..5; @a[lazy 1,2,(4,5)]', (2, 3, (5, Any))), ('my @a = 1..5; @a[lazy 1,2,(4,5),4,5]', (2, 3, (5, Any), 5)));
law 'assigning and binding to them: what is given back, and the array', (('1,(lazy 3,4,5)', ('a', ('b', 'c')), [11, 'a', 13, 'b', 'c']), ('1,(lazy 3,4,5),2', ('a', ('b', 'c'), 'd'), [11, 'a', 'd', 'b', 'c']), ('lazy 1,2,(4,5)', ('a', 'b', ('c', 'd')), [11, 'a', 'b', 14, 'c', 'd'])), -> $index, $answer, $array {
    <= :=>.map(-> $op { my ($r, $a) = |got("my \@a = 11..15; my \$r = (\@a[$index] $op 'a'...*); (\$r.map(*.self).List, \@a)"); ("answer of $op" => alike($r, $answer), "array after $op" => alike($a.map(*.self).List, $array.List)).Slip }).List };
law 'the same place twice: an assignment gives the value that stays, a binding the value it was given', [1], -> $ { my @a = 11 .. 15; my @b = 11 .. 15; my $r = (@a[lazy 1,2,(4,5),4,5] = 'a' ... *); my $s = (@b[lazy 1,2,(4,5),4,5] := 'a' ... *);
    ('answer of =' => alike($r, ('a', 'b', ('e', 'd'), 'e')), 'array after =' => alike(@a, [11, 'a', 'b', 14, 'e', 'd']), 'answer of :=' => alike($s, ('a', 'b', ('c', 'd'), 'e', 'f')), 'array after :=' => alike(@b.map(*.self).List, (11, 'a', 'b', 14, 'e', 'f'))) };

# ---- assignments with a semicolon ----

by-example 'an assignment with several indices at one or both levels, to nothing and to rows that are there', (
    ('my @n; @n[2 ; 2,3] = "Web", "Voyage"; @n.raku; @n', Array.new(Any, Any, [Any, Any, 'Web', 'Voyage'])), ('my @n; @n[2, 4; 1] = "Web", "Rings"; @n', Array.new(Any, Any, [Any, 'Web'], Any, [Any, 'Rings'])), ('my @n; @n[2, 4; 2,3] = "Web", "Voyage", "Rings", "Legend"; @n', Array.new(Any, Any, [Any, Any, 'Web', 'Voyage'], Any, [Any, Any, 'Rings', 'Legend'])),
    ('my @m; @m[*; 2] = "whatever"; @m', []), ('my @m = [<lists don\'t>], [<end here>]; @m[*-1, *-2; 1] = <of are>; @m', Array.new(['lists', 'are'], ['end', 'of'])), ('my @m = [<lists are>], [<end of>]; @m[*; {$_}; 0, 1] = <appended to each list>; @m', Array.new(['lists', 'are', ['appended', 'to']], ['end', 'of', ['each', 'list']])),
    ('my %w; %w{<P Q>;<d>} = "Mostly cloudy", "Clear"; %w', { P => { d => 'Mostly cloudy' }, Q => { d => 'Clear' } }), ('my %w; %w{<P>;<t h d>} = 7, .54, "Mostly cloudy"; %w', { P => { t => 7, h => .54, d => 'Mostly cloudy' } }),
    ('my %w; %w{<P Q>;<t h d>} = 7, .54, "Mostly cloudy", 2, .67, "Clear"; %w', { P => { t => 7, h => .54, d => 'Mostly cloudy' }, Q => { t => 2, h => .67, d => 'Clear' } }), ('my %r; %r{*; <unreachable>} = "whatever"; %r', {}));

done-laws;
