# Laws behind roast/S02-literals/heredocs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

# Bodies: lines of plain words, some empty, some indented further than the rest.
my @line-words = flat words-domain(:n(40)).grep({ $_ ne 'END' }), 'two words', 'a  b', 'x', '';
my @bodies = (^120).map({ [ (^(rnd(6))).map({ my $l = one-of(@line-words); $l eq '' ?? '' !! ' ' x (rnd(3) ?? 0 !! 1 + rnd(4)) ~ $l }) ].item }).list;
my @body-indent = pairs-of(@bodies, (0, 0, 1, 2, 4, 8), :n(200));

sub text($body) { $body.map({ "$_\n" }).join }
# The heredoc source: every line, and the terminator, indented by $k. Empty lines stay empty.
sub heredoc($intro, $body, $k = 0, :$end = 'END', :$tail = ';') {
    $intro ~ $tail ~ "\n" ~ $body.map({ ($_ eq '' ?? '' !! ' ' x $k ~ $_) ~ "\n" }).join ~ ' ' x $k ~ $end ~ "\n"
}

law 'q:to is the lines, each with its line end',          @bodies, -> $b { str-is(EVAL(heredoc 'q:to/END/', $b), text($b)) };
law 'the indentation of the terminator is removed from every line', @body-indent, -> $b, $k { str-is(EVAL(heredoc 'q:to/END/', $b, $k), text($b)) };
law 'q:to, qq:to and Q:to agree on plain text',           @body-indent, -> $b, $k {
    ('qq' => str-is(EVAL(heredoc 'qq:to/END/', $b, $k), text($b)), 'Q' => str-is(EVAL(heredoc 'Q:to/END/', $b, $k), text($b))) };
law ':heredoc is the long name of :to',                   @body-indent, -> $b, $k {
    ('q' => str-is(EVAL(heredoc 'q:heredoc/END/', $b, $k), text($b)), 'qq' => str-is(EVAL(heredoc 'qq:heredoc/END/', $b, $k), text($b))) };
law 'the terminator may be quoted in any way',            @body-indent, -> $b, $k {
    ('<>' => str-is(EVAL(heredoc 'q:to<END>', $b, $k), text($b)), '[]' => str-is(EVAL(heredoc 'q:to[END]', $b, $k), text($b)),
     '""' => str-is(EVAL(heredoc 'q:to"END"', $b, $k), text($b)), '「」' => str-is(EVAL(heredoc 'q:to「END」', $b, $k), text($b))) };
law 'the terminator may be any text, also with spaces',   pairs-of(@bodies, ('EOF', 'E', 'The End', 'end-of-text', '---', 'END.', '}', 'Ж', ';'), :n(150)), -> $b, $e {
    $b.grep({ .trim eq $e }) || str-is(EVAL(heredoc "q:to/$e/", $b, 2, :end($e)), text($b)) };
law 'a heredoc is one Str',                               @bodies, -> $b { my $h = EVAL(heredoc 'q:to/END/', $b, 4);
    ('Str' => $h.WHAT === Str, 'lines' => alike($h.lines.List, $b.List), 'chars' => equal($h.chars, text($b).chars)) };
law 'an empty heredoc is the empty string',               (0, 1, 4), -> $k { str-is(EVAL(heredoc 'q:to/END/', [], $k), '') };
law 'the rest of the line after the opener still belongs to the statement', @body-indent, -> $b, $k {
    ('method' => str-is(EVAL(heredoc 'q:to/END/', $b, $k, :tail('.uc;')), text($b).uc), 'concat' => str-is(EVAL(heredoc 'q:to/END/', $b, $k, :tail(' ~ "x";')), text($b) ~ 'x'),
     'call' => equal(EVAL(heredoc 'chars(q:to/END/', $b, $k, :tail(');')), text($b).chars), 'comment' => str-is(EVAL(heredoc 'q:to/END/', $b, $k, :tail('; # note')), text($b))) };
law 'statements after the heredoc go on as usual',        @body-indent, -> $b, $k {
    str-is(EVAL(heredoc('my $h = q:to/END/', $b, $k) ~ "\$h ~ 'after'\n"), text($b) ~ 'after') };
law 'two heredocs on one line take their bodies in order', pairs-of(@bodies, @bodies, :n(100)), -> $a, $b {
    my $src = "(q:to/END/, q:to/STOP/);\n" ~ $a.map({ "$_\n" }).join ~ "END\n" ~ $b.map({ "$_\n" }).join ~ "STOP\n";
    $b.grep({ .trim eq 'STOP' }) || alike(EVAL($src), (text($a), text($b))) };

# ---- interpolation ----
my $x = 'XX'; my @a = 1, 2, 3; my $two = "one\n  two";
law 'qq:to interpolates and q:to does not',               @body-indent, -> $b, $k { my @with = flat $b.list, '$x and @a[] and {1 + 1}';
    ('qq' => str-is(EVAL(heredoc 'qq:to/END/', @with, $k), text($b) ~ "XX and 1 2 3 and 2\n"),
     'q'  => str-is(EVAL(heredoc 'q:to/END/', @with, $k), text($b) ~ "\$x and \@a[] and \{1 + 1\}\n"),
     'Q'  => str-is(EVAL(heredoc 'Q:to/END/', @with, $k), text($b) ~ "\$x and \@a[] and \{1 + 1\}\n")) };
law 'qq:to has the backslash escapes; q:to only halves \\\\',    @body-indent, -> $b, $k { my @with = flat $b.list, 'a\tb\\\\c';
    ('qq' => str-is(EVAL(heredoc 'qq:to/END/', @with, $k), text($b) ~ "a\tb\\c\n"), 'q' => str-is(EVAL(heredoc 'q:to/END/', @with, $k), text($b) ~ "a\\tb\\c\n")) };
law 'an interpolated value keeps its own line ends and spaces', @body-indent, -> $b, $k { my @with = flat $b.list, '$two', 'end';
    str-is(EVAL(heredoc 'qq:to/END/', @with, $k), text($b) ~ "one\n  two\nend\n") };
law 'adverbs combine with :to as with any quote',         @body-indent, -> $b, $k { my @with = flat $b.list, '$x {1}';
    ('q:s' => str-is(EVAL(heredoc 'q:s:to/END/', @with, $k), text($b) ~ "XX \{1\}\n"), 'qq:!s' => str-is(EVAL(heredoc 'qq:!s:to/END/', @with, $k), text($b) ~ "\$x 1\n"),
     'q:c' => str-is(EVAL(heredoc 'q:c:to/END/', @with, $k), text($b) ~ "\$x 1\n")) };
law 'q:to:w gives the words of the body',                 @bodies, -> $b { alike(EVAL(heredoc 'q:w:to/END/', $b, 2).List, text($b).words.List) };

done-laws;
