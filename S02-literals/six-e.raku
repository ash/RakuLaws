# Laws behind roast/S02-literals/format.t: the quotes q:o, q:format, qq:o and qq:format make a Format from language version 6.e on
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The quotes are written out; the directives %5s and %5s:%5s are Roast's.
my $s = 's'; my $five = '5s'; my $n = 7;
my @text   = '%5s', '%5s', '%5s', '%5s', '%5s', '%5s:%5s', '%5s:%5s', '%5s:%5s', '%5s:%5s', '%5s:%5s', '%s', '%s', '%-7s|', '%-7s|', 'no directive', '%x and %d';
my @quoted = q:o/%5s/, q:format/%5s/, qq:o/%5s/, qq:o/%$five/, qq:format/%$five/, q:o/%5s:%5s/, q:format/%5s:%5s/, qq:o/%5s:%5s/, qq:o/%$five:%$five/, qq:format/%$five:%$five/,
             q:o/%s/, qq:o/%$s/, q:o/%-7s|/, qq:o/%-{$n}s|/, q:o/no directive/, q:format/%x and %d/;
my @takes  = 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 1, 1, 1, 1, 0, 2;
my @values = ('foo', 'bar'), (42, 666), (0, 1), (-5, 255);
law 'a quote with :o or :format gives a Format', (^@quoted).list, -> $i { @quoted[$i] ~~ Format };
law 'as a string it is the text in the quote, with variables put in by qq', (^@quoted).list, -> $i { same-str(~@quoted[$i], @text[$i]) };
law 'called with values it is sprintf', (@quoted.keys X @values).grep({ !(@text[.[0]].contains('%x') && .[1][0] ~~ Str) }).list, -> ($i, @v) { my $f = @quoted[$i]; my @a = @v.head(@takes[$i]);
    same-str($f(|@a), sprintf(@text[$i], |@a)) };
law 'it has the arity and count of Format.new', (^@quoted).list, -> $i { my $f = @quoted[$i]; my $g = Format.new(@text[$i]); ('arity' => $f.arity === $g.arity, 'count' => $f.count === $g.count) };
law 'it works in .fmt as Format.new does', (^@quoted).grep({ @takes[$_] }).list, -> $i { same-str((10, 11, 12, 13).fmt(@quoted[$i], ','), (10, 11, 12, 13).fmt(Format.new(@text[$i]), ',')) };
law 'q puts no variable in and qq does', [1], -> $ { same-str(~q:o/%s$five/, '%s$five') && same-str(~qq:o/%s$five/, '%s5s') };

# A quote without variables is a constant: it must be a Format wherever it stands.
my %in-a-hash = a => q:o/%5s/, b => q:format/%5s:%5s/; my @in-pairs = 'a' => q:o/%5s/, 'b' => q:format/%5s:%5s/; sub gives($x) { $x }
law 'a constant quote is a Format as the value of a pair, in a hash, in a list and as an argument', [1], -> $ {
    ('pairs' => so(@in-pairs.map({ .value ~~ Format }).all), 'hash' => so(%in-a-hash.values.map({ $_ ~~ Format }).all), 'list' => (q:o/%5s/, 1)[0] ~~ Format, 'argument' => gives(q:o/%5s/) ~~ Format) };

done-laws;
