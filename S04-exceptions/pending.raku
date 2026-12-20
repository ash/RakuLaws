# Laws behind roast/S04-exceptions/pending.t: $!.pending, the failures that nobody has handled, and .handled of any object.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my sub fail-it($x) { fail "no $x" }
law 'an exception that was caught has no others pending', (1, 2, 3), -> $n { try { die "OMG $n" }; ('a List' => $!.pending ~~ List, 'empty' => $!.pending.elems == 0) };
law 'the failures of a scope are pending until they are handled: looked at, or marked', ((1 .. 4) X (0 .. 4)).map(*.List).grep({ .[1] <= .[0] }).List, -> $n, $k { my @fails = (^$n).map({ fail-it($_) }); for ^$k { $_ %% 2 ?? @fails[$_].so !! (@fails[$_].handled = True) };
    my @open = ($! // Failure).pending.grep(!*.handled); my $count = @open.elems; .handled = True for @fails; alike($count, $n - $k) };
law 'at the end of a block those that are left are thrown together', ((1 .. 4) X (0 .. 3)).map(*.List).grep({ .[1] < .[0] }).List, -> $n, $k { my $thrown = 0; my @all; { CATCH { default { $thrown += $!.pending.elems } }; my @throwable = (^$n).map({ fail-it($_) }); @all = @throwable; @throwable[$_].handled = True for ^$k; Nil };
    .handled = True for @all; alike($thrown, $n - $k) };
law 'whatever is no failure is handled', (Mu.new, 42, 'a text', Int, (1, 2)), -> $x { $x.handled === True };

done-laws;
