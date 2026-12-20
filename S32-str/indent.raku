# Laws behind roast/S32-str/indent.t: indentation put in and taken out, with tabs, other white space, blank lines, a * and counts of every kind.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The white space a line starts with, and where each of its characters begins and ends when a tab goes to the next column of eight.
sub lead($line) { my @c = $line.comb; my $n = (0 .. @c).first({ $_ == @c || @c[$_] !~~ /^ \h $/ }); ($line.substr(0, $n), $line.substr($n)) }
sub columns($white) { my $at = 0; $white.comb.map({ my $from = $at; $at = $_ eq "\t" ?? ($from div 8 + 1) * 8 !! $from + 1; ($_, $from, +$at) }).List }
sub width($white) { my @c = columns($white); @c ?? @c[*-1][2] !! 0 }

# More: a line whose white space is all one character gets more of it (tabs for each full eight columns); any other gets spaces after what it has. A line without text stays empty.
sub more($line, $n) { return $line if $line eq ''; my ($white, $rest) = lead($line); my @kinds = $white.comb.unique;
    @kinds == 1 && @kinds[0] eq "\t" ?? $white ~ "\t" x ($n div 8) ~ ' ' x ($n % 8) ~ $rest !! $white ~ (@kinds == 1 ?? @kinds[0] !! ' ') x $n ~ $rest }
# Less: so many columns go from the left; a tab that is cut through leaves spaces, which go to the right of what is kept.
sub less($line, $n) { my ($white, $rest) = lead($line); my @c = columns($white); return $rest if $n >= width($white);
    my $edge = (@c.first({ $_[0] eq "\t" && $_[2] - 8 < $n < $_[2] }) // (Nil, Nil, $n))[2]; my @kept = @c.grep({ .[1] >= $edge }); @kept.map(*[0]).join ~ ' ' x ($edge - $n) ~ $rest }

# White space of every make: cells of some spaces closed by a tab, then spaces; or one other kind of space.
my @whites = ('', ' ', '  ', '   ', "\t", "\t\t", "\t ", "  \t", "  \t\t", " \t \t ", "\x[2001] ", "\x[2000]", "\x[2000]\x[2000]", "\x[2000] ", (' ' x $_ ~ "\t" for ^8).Slip, |(^40).map({ (^rnd(3)).map({ ' ' x rnd(8) ~ "\t" }).join ~ ' ' x rnd(6) })).List;
my @texts = ('quack', '!', 'two words', "a\tb", 'é');
my @lines = (^150).map({ one-of(@whites) ~ one-of(@texts) }).List;

law 'indent by n puts more of the same white space, or n spaces after what is there', pairs-of((|@whites.map(* ~ 'quack'), |@lines), (1 .. 17)), -> $x, $n { same-str($x.indent($n), more($x, $n)) };
law 'indent by -n takes n columns from the left, and a tab that is cut gives spaces', pairs-of((|@whites.map(* ~ 'quack'), |@lines), (1 .. 17)), -> $x, $n { same-str((quietly $x.indent(-$n)), less($x, $n)) };
law 'what is left is n columns narrower, and the text is the same', pairs-of(@lines, (1 .. 17)), -> $x, $n { my ($white, $rest) = lead($x); my ($w, $r) = lead(quietly $x.indent(-$n)); same-str($r, $rest) && equal(width($w), (width($white) - $n) max 0) };
law 'any number of spaces before a tab stop is taken out alike', pairs-of((1 .. 8), (^8)), -> $n, $k { same-str((' ' x $k ~ "\tx").indent(-$n), ' ' x (8 - $n) ~ 'x') };
# Several lines, with any line end, an empty line among them, and a last end or none
my @many = (|(^120).map({ my @l = (^(1 + rnd(4))).map({ rnd(5) ?? one-of(@lines) !! '' }); (@l.item, rnd(2)) }), (["\tquack", "\t meow"], 0), (["\tquack", 'meow'], 0), (["\ta", ' b'], 0), ([" \t a", " \t b"], 1), (['    quack', '', '  meow'], 1), (['', ''], 1)).List;
law 'each line is indented on its own, and the line ends stay', pairs-of(@many, (-17 .. 17)), -> $m, $n { my ($l, $end) = $m.list; my $x = $l.join("\n") ~ ($end ?? "\n" !! ''); my &one = { $n > 0 ?? more($_, $n) !! $n < 0 ?? less($_, -$n) !! $_ };
    same-str((quietly $x.indent($n)), $l.map(&one).join("\n") ~ ($end ?? "\n" !! '')) };
law 'indent(*) takes out what all the lines have, and an empty line does not count', @many, -> $l, $end { my $x = $l.join("\n") ~ ($end ?? "\n" !! ''); my @w = $l.grep(* ne '').map({ width(lead($_)[0]) }); my $n = @w ?? @w.min !! 0;
    same-str($x.indent(*), $n ?? $l.map({ less($_, $n) }).join("\n") ~ ($end ?? "\n" !! '') !! $x) };
law 'indent(0) and the empty string change nothing', (|@lines, '', "\n", "\ta\n b", "a\n\n"), -> $x { same-str($x.indent(0), $x) && same-str(''.indent(*), '') && same-str(''.indent($x.chars), '') };
law 'to take out more than there is leaves the text, and warns once', pairs-of(('quack', '   quack', "\tquack", ' a' ~ "\n" ~ '  b'), (9, 20)), -> $x, $n { my $warned = 0; my $got; { $got = $x.indent(-$n); CONTROL { when CX::Warn { $warned++; .resume } } }; same-str($got, $x.lines.map(*.trim-leading).join("\n")) && equal($warned, 1) };
law 'the count may be a number of any kind, or a string that is one', ((True, 1), ('0x10', 16), ('0e0', 0), ('3', 3), (2.7, 2), (2e0, 2), ('-2', -2), (-2.0, -2), (0.5, 0), (<4>, 4)), -> $n, $int { so(("\ta\n   b", '   quack', "\x[2000] x").map({ (quietly $_.indent($n)) eq (quietly $_.indent($int)) }).all) };
law 'in and out again', pairs-of(@texts.map({ $_ }).List, (^40)), -> $x, $n { same-str($x.indent($n).indent(-$n), $x) && same-str($x.indent($n).indent(*), $x) && ($n == 0 || same-str("a\n$x".indent($n).indent(*), "a\n$x")) };

done-laws;
