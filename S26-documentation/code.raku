# Laws behind roast/S26-documentation/04-code.t, 04a-input-output.t and 05-comment.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub pod-of(Str $text) { EVAL "\n$text\n\$=pod" }
sub text($b) { $b.contents.join.chomp }

# Verbatim text: lines with their own indentation and spacing, blank lines inside, never at either end.
my @bits = 'foo', 'bar(1)', '$x', '+', '  ', ' ', ' ', '{', '}', '[2]', ';', '"s"', '<==', '*', 'say', '0', 'é', '日本', ',', '%h', '@a', '#', 'B<x>', 'C<y z>';
sub line { my $t = (^(1 + rnd(6))).map({ one-of(@bits) }).join.trim; $t eq '' ?? 'x' !! $t }
sub lines-of($n, :$blank = True) {
    my @l = 'x' ~ line;
    @l.push: $blank && rnd(5) == 0 ?? '' !! (' ' x (rnd(3) ?? 0 !! rnd(5))) ~ line for ^rnd($n);
    @l.pop while @l[*-1] eq '';
    @l.List
}
my @code = (^100).map({ lines-of(5).item }).List;
my @word = (^40).map({ (^(1 + rnd(4))).map({ one-of(<some words of an ordinary paragraph>) }).join(' ') }).List;
sub indented($l, $n) { $l.map({ $_ eq '' ?? '' !! ' ' x $n ~ $_ }).join("\n") }

law 'an indented paragraph is a code block, its least indentation removed', pairs-of(@code, (1 .. 8), :n(100)), -> $l, $n {
    my $b = pod-of("=begin pod\n\n{indented($l, $n)}\n\n=end pod\n")[0].contents;
    ('one block' => equal($b.elems, 1), 'Code' => $b[0] ~~ Pod::Block::Code, 'text' => same-str(text($b[0]), $l.join("\n"))) };
law 'it stands between the paragraphs around it',   triples-of(@word, @code, @word, :n(80)), -> $p, $l, $q {
    my $b = pod-of("=begin pod\n$p\n\n{indented($l, 4)}\n\n$q\n=end pod\n")[0].contents;
    ('three blocks' => equal($b.elems, 3), 'before' => same-str(text($b[0]), $p), 'Code' => $b[1] ~~ Pod::Block::Code, 'text' => same-str(text($b[1]), $l.join("\n")),
     'after' => $b[2] ~~ Pod::Block::Para && same-str(text($b[2]), $q)) };
law 'an indented line right under a line of text is more text, not code', pairs-of(@word, @word, :n(40)), -> $p, $q {
    my $b = pod-of("=begin pod\n$p\n    $q\n=end pod\n")[0].contents; equal($b.elems, 1) && $b[0] ~~ Pod::Block::Para && same-str(text($b[0]), "$p $q") };
law 'indentation counts from the block, so an indented block with its text in line has no code', pairs-of(@word, (1 .. 6), :n(40)), -> $p, $n {
    my $in = ' ' x $n; my $b = pod-of("=begin pod\n{$in}=begin inner\n{$in}$p\n{$in}=end inner\n=end pod\n")[0].contents[0].contents[0];
    $b ~~ Pod::Block::Para && same-str(text($b), $p) };
law 'an indented paragraph in an item or a nested pod is code', pairs-of(('item', 'item2', 'pod', 'nested'), @code, :n(50)), -> $k, $l {
    my $b = pod-of("=begin $k\n\n{indented($l, 4)}\n\n=end $k\n")[0].contents[0];
    $k eq 'nested' ?? $b.defined !! ('Code' => $b ~~ Pod::Block::Code, 'text' => same-str(text($b), $l.join("\n"))) };

# =code, =input, =output
# In a code block a formatting code is text; in input and output it is read, so their text here has none.
my @both = (|@code.map({ ('code', $_).List }), |@code.map({ (one-of(<input output>), .map(*.subst(/ <[BC]> '<' (<-[>]>*) '>' /, { ~$0 }, :g)).List.item).List })).List;
my @solid = @both.map({ (.[0], .[1].grep(* ne '').List.item).List }).List;
my %class = code => Pod::Block::Code, input => Pod::Block::Input, output => Pod::Block::Output;
law 'a =begin code, input or output block keeps its text as written', @both, -> $k, $l {
    my $b = pod-of("=begin $k\n{$l.join("\n")}\n=end $k\n")[0];
    ('class' => $b.WHAT === %class{$k}, 'text' => same-str(text($b), $l.join("\n"))) };
law 'its text ends with the end of its last line',  @both.skip(70).head(60).List, -> $k, $l {
    same-str(pod-of("=begin $k\n{$l.join("\n")}\n=end $k\n")[0].contents.join, $l.join("\n") ~ "\n") };
law 'so does the paragraph form',                   @solid.skip(50).List, -> $k, $l {
    my $b = pod-of("=for $k\n{$l.join("\n")}\n")[0];
    ('class' => $b.WHAT === %class{$k}, 'text' => same-str(text($b), $l.join("\n"))) };
law 'and the abbreviated form',                     @solid.skip(50).List, -> $k, $l {
    my $b = pod-of("=$k {$l.join("\n")}\n")[0];
    ('class' => $b.WHAT === %class{$k}, 'text' => same-str(text($b), $l.join("\n"))) };
law 'a formatting code in a code block is text, unless :allow names it', pairs-of(('B', 'I', 'U', 'C', 'R'), @word, :n(40)), -> $c, $w {
    my $plain = pod-of("=begin code\nab $c\<$w> cd\n=end code\n")[0];
    my $formatted = pod-of("=begin code :allow<$c>\nab $c\<$w> cd\n=end code\n")[0].contents.grep(Pod::FormattingCode);
    ('text' => same-str(text($plain), "ab $c\<$w> cd"), 'one code' => equal($formatted.elems, 1), 'type' => $formatted.elems && same-str($formatted[0].type, $c),
     'contents' => $formatted.elems && same-str($formatted[0].contents.join, $w)) };
law 'a formatting code in input and output is read', pairs-of(('input', 'output'), @word, :n(30)), -> $k, $w { my @f = pod-of("=begin $k\nab B\<$w> cd\n=end $k\n")[0].contents.grep(Pod::FormattingCode);
    equal(+@f, 1) && same-str(@f[0].type, 'B') && same-str(@f[0].contents.join, $w) };
law 'of two formatting codes only the allowed one is read', pairs-of(('B', 'I', 'U'), ('C', 'K', 'T'), :n(9)), -> $a, $b {
    my @f = pod-of("=begin code :allow<$a>\nx $a\<y> $b\<z>\n=end code\n")[0].contents.grep(Pod::FormattingCode); equal(+@f, 1) && same-str(@f[0].type, $a) };
law 'a block opened with one name cannot be closed with another', pairs-of(('code', 'input', 'output'), ('code', 'input', 'output', ''), :n(40)), -> $a, $b {
    my &f = { EVAL "\n=begin $a\nsay 1;\nsay 2;\n=end $b\n" }; $a eq $b ?? exception-of(&f) === Nil !! throws-a(&f) };

# =comment
my @invalid = '=begin invalid pod', '=as many invalid pod as we want', '===yay!', '=end other', '=for', '=begin pod';
my @remark = (^80).map({ (lines-of(4).Slip, (rnd(2) ?? one-of(@invalid) !! Empty), 'last').List.item }).List;
law 'a delimited comment keeps its text exactly, also text that is not valid Pod', @remark, -> $l {
    my $b = pod-of("=begin comment\n{$l.join("\n")}\n=end comment\n")[0];
    ('class' => $b ~~ Pod::Block::Comment, 'one string' => equal($b.contents.elems, 1), 'text' => same-str($b.contents[0], $l.join("\n") ~ "\n")) };
law 'so do the paragraph and the abbreviated comment', @code.map({ .grep(* ne '').List.item }).List, -> $l { my $want = $l.join("\n") ~ "\n";
    my $for = pod-of("=for comment\n{$l.join("\n")}\n")[0]; my $abbr = pod-of("=comment\n{$l.join("\n")}\n")[0];
    ('=for' => $for ~~ Pod::Block::Comment && same-str($for.contents.join, $want), '=comment' => $abbr ~~ Pod::Block::Comment && same-str($abbr.contents.join, $want)) };
law 'a comment in a block takes nothing but its own paragraph', pairs-of(@word, @word, :n(40)), -> $p, $q {
    my $b = pod-of("=begin pod\n=for comment\n$p\n\n$q\n=end pod\n")[0].contents;
    equal($b.elems, 2) && $b[0] ~~ Pod::Block::Comment && $b[1] ~~ Pod::Block::Para && same-str(text($b[1]), $q) };

table 'code-parts', ("=begin code\n=end code\n", "=begin code\n\n=end code\n", "=begin code\n    a\n  b\n=end code\n", "=for code\n    a\n", "=code a\n", "=code\n  a\n b\n", "=begin pod\n\n  a\n b\n\n   c\n\n=end pod\n",
    "=begin pod\n\ta\n\t\tb\n=end pod\n", "=begin pod\n\n a\n\n b\n\n=end pod\n", "=begin pod\n=head1 H\n\n  a\n=end pod\n", "=begin code\na \n b  \n=end code\n"),
    -> $t { pod-of($t)[0].contents.map({ $_ ~~ Str ?? .raku !! .^name ~ .contents.raku }).join(' ') };

done-laws;
