# Laws behind roast/S02-lists/indexing.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @lists = int-lists(:n(120)).grep(*.elems).map({ .List.item }).list;
my @with-k = (^250).map({ my $l = one-of(@lists); ($l, 1 + rnd($l.elems)) }).list;

law 'l[i] for every index in range is the i-th element', @lists, -> $l { [&&] $l.kv.map(-> $i, $v { $l[$i] === $v }) };
law 'l[*-k] counts from the end',                     @with-k, -> $l, $k { $l[*-$k] === $l[$l.elems - $k] };
law 'l[*/2] is the middle element',                   @lists, -> $l { $l[*/2] === $l[$l.elems div 2] && $l[* div 2] === $l[$l.elems div 2] };
law 'l[*-1] is the last and l[0] the first',          @lists, -> $l { $l[*-1] === $l.tail && $l[0] === $l.head && $l[$l.end] === $l[*-1] };
law 'a WhateverCode index gets the number of elements', @lists, -> $l { $l[{ $_ - 1 }] === $l[*-1] && $l[* - $l.elems] === $l[0] };
law 'an index before the start is an X::OutOfRange Failure', @with-k, -> $l, $k {
    my $r = $l[* - $l.elems - $k]; my $is = $r ~~ Failure && $r.exception ~~ X::OutOfRange; $r.so; $is };
law 'the same for an Array',                          @with-k, -> $l, $k { my @a = $l.list;
    my $r = @a[* - @a.elems - $k]; my $is = $r ~~ Failure && $r.exception ~~ X::OutOfRange; $r.so; $is };
law 'an index past the end of a List is Nil',         @with-k, -> $l, $k { $l[$l.elems + $k - 1] === Nil };
law 'the empty list: ()[0] is Nil and ()[*-1] fails', (0 .. 5).list, -> $i { ()[$i] === Nil && ((my $r = ()[*-1 - $i]) ~~ Failure, $r.so)[0] };
law 'a one-element list indexes as any other',        ints(:n(40)), -> $x { ($x,)[*/2] === $x && ($x)[*/2] === $x && ($x,)[*-1] === $x && ($x,)[0] === $x };
law 'a literal negative index is an error',           @with-k, -> $l, $k { !(try EVAL("\$l[-$k]")).defined };
law 'a slice by a list of indices is the elements in that order', @lists, -> $l {
    my @i = (^(1 + rnd(4))).map({ rnd($l.elems) }); alike($l[@i], @i.map({ $l[$_] }).List) };

done-laws;
