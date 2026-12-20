# Laws behind the two tests of roast/S09-multidim/indexing.t for :delete outside the shape: from language version 6.e on it gives the default of the array
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Every index of 0 .. 4 that is outside a shape of two dimensions; (2;2) is Roast's.
my @outside = ((2, 2), (1, 3), (3, 1), (3, 2)).map(-> ($a, $b) { |((0 .. 4) X (0 .. 4)).grep(-> ($i, $j) { $i >= $a || $j >= $b }).map(-> ($i, $j) { ($a, $b, $i, $j) }) }).eager.List;
sub filled($a, $b) { my @m[$a;$b]; @m[$_ div $b;$_ % $b] = $_ + 1 for ^($a * $b); @m }
sub cells($a, $b, \m) { (^($a * $b)).map({ m[$_ div $b;$_ % $b] }).List }
law 'deleting outside the shape gives the default and changes nothing', @outside, -> ($a, $b, $i, $j) { my @m := filled($a, $b); my $got = 'nothing'; my $x = exception-of({ $got = (@m[$i;$j]:delete) });
    ('lives' => !$x.defined, 'the default' => $got === @m.default, 'the elements' => alike(cells($a, $b, @m), (1 .. $a * $b).List), 'the shape' => alike(@m.shape.List, ($a, $b))) };
law 'inside the shape it gives the element and leaves the default', ((2, 2), (1, 3), (3, 2)).map(-> ($a, $b) { |((^$a) X (^$b)).map(-> ($i, $j) { ($a, $b, $i, $j) }) }).list, -> ($a, $b, $i, $j) { my @m := filled($a, $b);
    ('the element' => (@m[$i;$j]:delete) === $i * $b + $j + 1, 'gone' => !(@m[$i;$j]:exists), 'the default' => @m[$i;$j] === @m.default) };

done-laws;
