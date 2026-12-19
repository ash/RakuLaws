# Laws behind roast/S16-filehandles/argfiles.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-argfiles-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }

# Several files read as if they were one
my @lines = words-domain(:n(40)), 'two words', '', '  x';
@lines = @lines.map({ |$_ }).list;
my @sets = (^80).map({ [ (^(1 + rnd(4))).map({ [ (^rnd(5)).map({ one-of(@lines) }) ].item }) ].item }).list;
sub made(@set) { (^@set).map(-> $i { my $f = $dir.add("f$i"); $f.spurt(@set[$i].map({ "$_\n" }).join); $f }).eager }
sub arg(@set) { IO::ArgFiles.new(|made(@set)) }
sub all-lines(@set) { @set.map({ |$_ }).List }

law 'lines of several files are the lines of each in turn', @sets, -> @set { my $want = all-lines(@set);
    ('method' => alike(arg(@set).lines.List, $want), 'words' => alike(arg(@set).words.List, $want.join("\n").words.List), 'slurp' => same-str(arg(@set).slurp, $want.map({ "$_\n" }).join)) };
law 'get goes on from one file to the next, and ends with Nil', @sets, -> @set { my $h = arg(@set); my @got; while (my $l = $h.get).defined { @got.push: $l }; alike(@got.List, all-lines(@set)) && $h.get === Nil };
law 'lines(n) counts across the files, and stops where they end', pairs-of(@sets, (0, 1, 2, 3, 5, 8, 100)), -> @set, $n { alike(arg(@set).lines($n).List, all-lines(@set).head($n).List) };
law 'the limit may be any number',           (5, 5/1, 5e0, 5+0i, <5>, <5e0>).list, -> $n { my @set = ([<a b c>], [<d e f>]); alike(arg(@set).lines($n).List, <a b c d e>».Str.List) };
law 'lines() and words() read $*ARGFILES',   @sets.head(40), -> @set { my $want = all-lines(@set);
    ('lines' => do { my $*ARGFILES = arg(@set); alike(lines().List, $want) }, 'words' => do { my $*ARGFILES = arg(@set); alike(words().List, $want.join("\n").words.List) },
     'get' => do { my $*ARGFILES = arg(@set); my $g = get(); $want ?? same-str($g, $want[0]) !! !$g.defined }) };

# The same in a program of its own: $*ARGFILES is the files of @*ARGS, or else $*IN
sub outcome(@args, $code, $in) { my $p = run($*EXECUTABLE, '-e', $code, |@args, :in, :out, :err); $p.in.print($in); $p.in.close; my $o = $p.out.slurp(:close); $p.err.slurp(:close); $o }
law 'a program reads the files it is given, or its input when there are none', (0 .. 2).list, -> $n { my @set = (^$n).map({ ["{$_}-one", "{$_}-two"].item });
    same-str(outcome(made(@set), '.say for lines()', "foo\nbar\n"), ($n ?? all-lines(@set) !! <foo bar>).map({ "$_\n" }).join) };
law 'once the files are read, the input is not turned to', (1,), -> $ { same-str(outcome(made([['a', 'b'],]), '.say for lines(); .say for lines()', "foo\n"), "a\nb\n") };
law 'get takes one line of the input, up to the separator set on it', ('+', ';', "\n").list, -> $sep { same-str(outcome([], '$*IN.nl-in = "' ~ $sep.subst("\n", '\n') ~ '"; print get()', "A{$sep}B{$sep}"), 'A') };

done-laws;
