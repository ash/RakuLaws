# Laws behind roast/S04-exceptions/control_across_runloop.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists;
my @nk    = pairs-of((0 .. 9).list, (0 .. 11).list, :n(150));

law 'last in the default of a parameter ends the loop the call stands in', @nk, -> $n, $k {
    my $at;
    my sub stop-at($x = last) { $x }
    my $runs = 0;
    for ^$n { $runs++; $_ == $k ?? stop-at() !! stop-at(0) }
    equal($runs, min($n, $k + 1)) };
law 'next and last in a sub act on the loop that called it', triples-of(@lists, (-5 .. 5).list, (-5 .. 5).list, :n(200)), -> @l, $skip, $stop {
    my sub skip { next }
    my sub stop { last }
    my @seen;
    for @l { stop() if $_ == $stop; skip() if $_ == $skip; @seen.push: $_ }
    my @model;
    my $i = 0;
    while $i < @l.elems && @l[$i] != $stop { @model.push: @l[$i] if @l[$i] != $skip; $i++ }
    alike(@seen, @model) };
law 'next from a sub two calls down still finds the loop', @lists, -> @l {
    my sub inner($v) { next if $v < 0 }
    my sub outer($v) { inner($v); $v }
    my @seen;
    for @l { @seen.push: outer($_) }
    alike(@seen, [@l.grep(* >= 0)]) };
law 'last from a block passed to a routine ends the loop around the call', @nk, -> $n, $k {
    my sub call(&b) { b() }
    my $runs = 0;
    for ^$n -> $i { call({ last if $i == $k }); $runs++ }
    equal($runs, min($n, $k)) };
law 'take from a sub reaches the gather that called it, through a loop of its own', @lists, -> @l {
    my sub emit(@items) { for @items { take $_ } }
    alike([gather emit(@l)], [@l]) };

done-laws;
