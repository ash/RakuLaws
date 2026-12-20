# Laws behind roast/S32-container/{cat,zip}.t and S05-nonstrings/basic.t: cat, which puts lists one behind the other, also
# for a pattern to match on, and an assignment to a zip.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'cat of nothing is empty, cat of one value or list is its values', ((), (1,), (1, 2, 3), ('a',), (2.5, Int)), -> *@l { my @a = @l; (@l.elems == 1 ?? alike(EVAL('cat(@l[0])').List, @l.List) !! True) && alike(EVAL('cat(|())').List, ()) && alike(EVAL('cat(@a)').List, @l.List) };
law 'a Hash gives its pairs', (1, 2, 3), -> $n { my %h = (1 .. $n).map({ chr(96 + $_) => $_ }); alike(EVAL('cat(%h)').sort.List, %h.sort.List) };
law 'several lists, divided by commas or by ;, follow one another', (int-lists(:n(8)) X int-lists(:n(8))).map(*.List).List, -> $l, $m { my @a = $l.list; my @b = $m.list; my $want = (|@a, 7, |@b, 1, 2); alike((EVAL('cat(@a, 7, @b, 1..2)').List, EVAL('cat(@a; 7; @b; 1..2)').List), ($want<>, $want<>)) };
law 'a pattern matches on the lines that cat joins as on their text', (('brie', 'cheddar', 'gouda'), ('one', 'camembert'), ('one', 'two'), ()), -> *@l { my @lines = @l; my $hit = ?(@l.join ~~ /camembert | cheddar/); (EVAL('my $stream := cat @lines; ?($stream ~~ /camembert | cheddar/)')) === $hit };
law '(@a Z @b) = LIST gives the values to the two in turn', (1 .. 5).list, -> $n { alike(EVAL('my (@a, @b); (@a Z @b) = 1 .. 2 * $n; (@a.List, @b.List)'), ((1 .. 2 * $n).grep(* !%% 2).List, (1 .. 2 * $n).grep(* %% 2).List)) };

done-laws;
