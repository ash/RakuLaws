# Laws behind roast/S02-literals/pod.t: the block =begin DATA, read as $=pod<DATA>, $=DATA and @=DATA.
# Each program is a text of its own, as the lines of the block are read once only.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @lines = ('hello, world!', 'a', 'two words', '42', 'x = y + 1;', 'Ж λ');
my sub with-data($ask, *@l) { EVAL "my \$answer = do \{ $ask \};\n\$answer;\n\n=begin DATA\n{ @l.map({ "$_\n" }).join }=end DATA\n" }
law '$=pod<DATA> is there, and gives its line', @lines, -> $l { ('there' => with-data('?$=pod{"DATA"}', $l), 'line' => same-str(with-data('my $line = get $=pod<DATA>; $line', $l), $l)) };
law '$=DATA is the same block, read line by line', (@lines X @lines).map(*.List).List, -> $l, $m { alike(with-data('my $one = get $=DATA; my $two = get $=DATA; ($one, $two)', $l, $m), ($l, $m)) };
law '@=DATA has one element for a block, its text with the newline', @lines, -> $l { alike(with-data('(@=DATA.elems, @=DATA[0])', $l), (1, "$l\n")) };

done-laws;
