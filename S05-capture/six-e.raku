# Laws behind the three tests of roast/S05-capture/match-object.t that ask for 6.e: the parse methods of a grammar do not touch $/
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

grammar One   { token TOP { . } }
grammar Word  { token TOP { <letter>+ }; token letter { <[a..z]> } }
grammar Rule  { rule TOP { <word>+ }; token word { \w+ } }
my @grammar = One, Word, Rule;
my $dir = $*TMPDIR.add("laws-six-e-capture-$*PID"); $dir.mkdir; END { if $dir.e { .unlink for $dir.dir; $dir.rmdir } }

# What was in $/ before: Roast's numbers, a string, a list, a hash, and the Match of an earlier match.
my @before = 42, 666, 137, 'a string', (1, 2), { a => 1 }, 'a Match', 0;
my @text   = 'a', 'b', 'c', 'abc', 'two words', '', '!!';
sub before($b) { $b eqv 'a Match' ?? 'xyz'.match(/y/) !! $b }
law '.parse leaves $/ as it was, whether it matches or not',     (^@grammar X @before X @text).list, -> ($g, $b, $s) { my $was = before($b); $/ = $was; my $m = @grammar[$g].parse($s); $m.so; alike($/, $was) };
law '.subparse leaves $/ as it was, whether it matches or not',  (^@grammar X @before X @text).list, -> ($g, $b, $s) { my $was = before($b); $/ = $was; my $m = @grammar[$g].subparse($s); $m.so; alike($/, $was) };
law '.parsefile leaves $/ as it was, whether it matches or not', (^@grammar X @before X ('c', 'abc', '!!')).list, -> ($g, $b, $s) { my $f = $dir.add('text'); $f.spurt($s);
    my $was = before($b); $/ = $was; my $m = @grammar[$g].parsefile($f.Str); $m.so; alike($/, $was) };
law 'what they give is the Match all the same', (^@grammar X ('a', 'b', 'c')).list, -> ($g, $s) { my $f = $dir.add('text'); $f.spurt($s); $/ = 42;
    ('parse' => same-str(~@grammar[$g].parse($s), $s), 'subparse' => same-str(~@grammar[$g].subparse($s), $s), 'parsefile' => same-str(~@grammar[$g].parsefile($f.Str), $s)) };

done-laws;
