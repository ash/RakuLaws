# Laws behind roast/S17-supply/map.t, grep.t, do.t, flat.t, first.t and elems.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;

law 'map is the list map',                     @lists, -> @a { gives @a, *.map(* * 5), @a.map(* * 5) };
law 'map does not flatten the lists it makes', @lists, -> @a { gives @a, *.map({ [$_, $_ + 1] }), @a.map({ [$_, $_ + 1] }) };
law 'map(f).map(g) is map(f then g)',          @lists, -> @a { gives @a, *.map(* + 3).map(* * 2), @a.map((* + 3) * 2) };
law 'grep with code is the list grep',         @lists, -> @a { gives @a, *.grep(* > 0), @a.grep(* > 0) };
law 'grep with a regex is the list grep',      lists-of(words-domain), -> @a { gives @a, *.grep(/<[a..m]>/), @a.grep(/<[a..m]>/) };
law 'grep with a type is the list grep',       lists-of((1, 2, 'a', 'b', 1.5, 2e0)), -> @a {
    |gives(@a, *.grep(Int), @a.grep(Int)), |gives(@a, *.grep(Str), @a.grep(Str)) };
law 'grep with a value is the list grep',      @lists, -> @a { gives @a, *.grep(2), @a.grep(2) };
law 'grep(f).grep(g) is grep(f and g)',        @lists, -> @a { gives @a, *.grep(* > -3).grep(* %% 2), @a.grep({ $_ > -3 && $_ %% 2 }) };
law 'grep and its complement share out the values', @lists, -> @a {
    my $s = Supply.from-list(@a);
    alike (|emitted($s.grep(* > 0)), |emitted($s.grep(* <= 0))).Bag, @a.Bag };

law 'do passes every value on, in order',      @lists, -> @a { gives @a, *.do({ $_ * 100 }), @a };
law 'do runs its code once for each value, in order', @lists, -> @a {
    my @seen; my @got = emitted(Supply.from-list(@a).do({ @seen.push: $_ }));
    ('seen' => alike(@seen, [|@a]), 'emitted' => alike(@got, [|@a])) };

law 'flat emits the parts of each list',       lists-of(int-lists, :n(40)), -> @a { gives @a, *.flat, @a.map(*.Slip) };
law 'flat undoes batch',                       pairs-of(@lists, 1 .. 4, :n(100)), -> @a, $n { gives @a, *.batch(:elems($n)).flat, @a };
law 'flat leaves a supply of plain values alone', @lists, -> @a { gives @a, *.flat, @a };
law 'flat takes away one level',               lists-of(([1, [2, 3]], [4], [[5, 6], [7]], []), :n(60)), -> @a { gives @a, *.flat, @a.map(*.Slip) };

law 'first without a test is the first value', @lists, -> @a { gives @a, *.first, @a.head(1) };
law 'first(test) is the first that passes',    @lists, -> @a { gives @a, *.first(* > 0), @a.grep(* > 0).head(1) };
law 'first(test, :end) is the last that passes', @lists, -> @a { gives @a, *.first(* > 0, :end), @a.grep(* > 0).tail(1) };
law 'first(:end) is the last value',           @lists, -> @a { gives @a, *.first(:end), @a.tail(1) };

law 'elems counts the values as they come',    @lists, -> @a { gives @a, *.elems, 1 .. @a.elems };

done-laws;
