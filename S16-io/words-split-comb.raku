# Laws behind roast/S16-io/words.t, split.t and comb.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Reading a file in parts is the same as taking the parts of its text.
my $dir = $*TMPDIR.add("rakulaws-s16-words-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $file = $dir.add('file');

my @space = ' ', '  ', "\t", "\n", " \n\t\n ", "\x[A0]", "\x[1680]", "\x[2003]", "\x[202F]", "\x[205F]", "\x[3000]";
my @words = words-domain(:n(60));
my @lists = (^150).map({ [ (^rnd(9)).map({ one-of(@words) }) ].item }).list;
my @spaced = @lists.map(-> @l { (@l, (rnd(2) ?? one-of(@space) !! '') ~ @l.map({ $_ ~ one-of(@space) }).join) }).list;

law 'words of a file are what stands between white space', @spaced, -> @l, $t { $file.spurt($t);
    ('path' => alike($file.words.List, @l.List), 'handle' => alike($file.open.words(:close).List, @l.List), 'sub' => alike(words($file.open, :close).List, @l.List),
     'text' => alike($t.words.List, @l.List), 'elems' => equal($file.words.elems, +@l)) };
law 'a limit on words takes that many, or all there are', pairs-of(@spaced.map(*.item).list, (0, 1, 2, 5, 100)), -> $case, $n { my (@l, $t) := $case; $file.spurt($t); my $want = @l.head($n).List;
    ('path' => alike($file.words($n).List, $want), 'handle' => alike($file.open.words($n, :close).List, $want), 'sub' => alike(words($file.open, $n, :close).List, $want)) };
law 'words leaves the handle open, and with :close shuts it once they are read', @spaced.head(60), -> @l, $t { $file.spurt($t); my ($a, $b) = $file.open, $file.open; my @a = $a.words; my $open = $a.opened; $a.close; my @b = $b.words(:close); my $shut = !$b.opened; $b.close;
    ('open' => $open, 'closed' => $shut, 'same' => alike(@a.List, @b.List)) };

# split and comb
my @texts = (|strings(:n(80)), |(^80).map({ (^rnd(14)).map({ one-of(<a a b x x : :>) }).join }).eager);
my @seps = 'a', 'x', 'aa', '::', ':', 'ab', 'zz', 'é';
sub every-way($method, $want, |c) { my $fh = $file.open; my @for; @for.push($_) for $fh."$method"(|c, :close);
    ('handle' => alike($file.open."$method"(|c, :close).List, $want.List), 'for' => alike(@for.List, $want.List), 'closed' => !$fh.opened, 'elems' => equal($file.open."$method"(|c, :close).elems, +$want), 'path' => alike($file."$method"(|c).List, $want.List)) }
law 'split of a file by a string is split of its text', pairs-of(@texts, @seps), -> $t, $sep { $file.spurt($t); every-way('split', $t.split($sep).List, $sep) };
law 'split of a file by a regex is split of its text', pairs-of(@texts, (/a/, /x+/, /\:\:/, /<[ab]>/, /\s/)), -> $t, $rx { $file.spurt($t); every-way('split', $t.split($rx).map(*.Str).List, $rx) };
law 'split by the empty string is every character, with an empty one at each end', @texts, -> $t { $file.spurt($t); every-way('split', $t.split('').List, '') };
law 'what split by a string gives, joined by it, is the file', pairs-of(@texts, @seps), -> $t, $sep { $file.spurt($t); same-str($file.split($sep).join($sep), $t) };
law 'comb of a file by a string is comb of its text', pairs-of(@texts, @seps), -> $t, $s { $file.spurt($t); every-way('comb', $t.comb($s).List, $s) };
law 'comb of a file by a regex is comb of its text', pairs-of(@texts, (/a/, /x+/, /\:\:/, /\w/, /./, /.x./)), -> $t, $rx { $file.spurt($t); every-way('comb', $t.comb($rx).List, $rx) };
law 'comb by a number is pieces of that many characters', pairs-of(@texts, (1, 2, 3, 5, 100000)), -> $t, $n { $file.spurt($t); every-way('comb', $t.comb($n).List, $n) && same-str($file.comb($n).join, $t) };
law 'comb with no matcher is the characters', @texts, -> $t { $file.spurt($t); alike($file.comb.List, $t.comb.List) };
law 'a limit on comb takes that many matches', pairs-of(@texts, (0, 1, 2, 5)), -> $t, $n { $file.spurt($t);
    ('path' => alike($file.comb(/\w/, $n).List, $t.comb(/\w/, $n).List), 'handle' => alike($file.open.comb(/\w/, $n, :close).List, $t.comb(/\w/, $n).List), 'string' => alike($file.comb('a', $n).List, $t.comb('a', $n).List)) };

# Files longer than what is read at a time
law 'a match is found wherever in a long file it lies, and only once', pairs-of((1000, 4096, 65534, 65535, 65536, 100000), ('x', '::', 'éé'), :n(24)), -> $n, $s { my $t = 'Z' x $n ~ $s ~ 'a' x 10; $file.spurt($t);
    ('split' => alike($file.split($s).map(*.chars).List, ($n, 10)), 'handle split' => alike($file.open.split($s, :close).map(*.chars).List, ($n, 10)), 'comb' => alike($file.comb($s).List, ($s,)), 'handle comb' => alike($file.open.comb($s, :close).List, ($s,)),
     'number' => alike($file.open.comb($n, :close).map(*.chars).List, ($n, $s.chars + 10))) };

done-laws;
