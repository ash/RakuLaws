# Laws behind roast/S03-operators/buf.t: allocate, reallocate and the ways to name a part, for a Blob and a Buf.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'allocate fills a buffer, and reallocate keeps what fits', (Blob, Buf), -> $T { my $a = $T.allocate(10); my $b = $T.allocate(10, 42); my $c = $T.allocate(10, (1, 2, 3)); my $first = ($a.elems, $a.list.List, $b.elems, $b.list.List, $c.elems, $c.list.List);
    my $was = alike($first, (10, (0, 0, 0, 0, 0, 0, 0, 0, 0, 0), 10, (42, 42, 42, 42, 42, 42, 42, 42, 42, 42), 10, (1, 2, 3, 1, 2, 3, 1, 2, 3, 1)));
    my $then = do if $T === Buf { $a.reallocate(12); $b.reallocate(13); $c.reallocate(4); alike(($a.elems, $a.list.List, $b.elems, $b.list.List, $c.elems, $c.list.List), (12, (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0), 13, (42, 42, 42, 42, 42, 42, 42, 42, 42, 42, 0, 0, 0), 4, (1, 2, 3, 1))) }
        else { throws-a({ $a.reallocate(12) }, Exception) };
    ('type' => so($a & $b & $c ~~ $T) && same-str(($a, $b, $c).map(*.^name).unique.join(' '), $T.^name), 'allocated' => $was, 'reallocated' => $then) };

law 'the ways to name a part of a buffer', (Blob, Buf), -> $T { my $d = $T.new(^10); my &is = -> $got, *@want { $got ~~ $T && same-str($got.^name, $T.^name) && alike($got.list.List, @want.List) };
    ('3..7' => is($d.subbuf(3..7), 3, 4, 5, 6, 7), '5' => is($d.subbuf(5), 5, 6, 7, 8, 9), '*-5' => is($d.subbuf(*-5), 5, 6, 7, 8, 9), '5,3' => is($d.subbuf(5,3), 5, 6, 7), '*-5,3' => is($d.subbuf(*-5,3), 5, 6, 7)) };

done-laws;
