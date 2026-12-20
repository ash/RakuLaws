# Laws behind roast/S02-literals/heredocs.t and quoting.t: what indentation is when there are tabs in it, adverbs and
# spaces in the opener, interpolation at the edges of a line, and a heredoc inside a block.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }
my @line-words = flat words-domain(:n(30)).grep({ $_ ne 'END' }), 'two words', 'a  b', 'x', 'foo: bar';
my @bodies = (^30).map({ [ (^(1 + rnd(5))).map({ one-of(@line-words) }) ].item }).List;
# The lines of a heredoc, and then what comes after it. $indent gives the white space before line $i, and before END for Nil.
sub heredoc($opener, @lines, &indent, $after = '') { $opener ~ ";\n" ~ @lines.kv.map(-> $i, $l { indent($i) ~ $l ~ "\n" }).join ~ indent(Nil) ~ "END\n" ~ $after }
sub text(@lines) { @lines.map({ "$_\n" }).join }

# ---- tabs ----
# Different ways to write white space $w columns wide, a tab reaching to the next multiple of eight.
sub spellings(Int $w) { my $t = $w div 8; my $s = $w % 8; (' ' x $w, "\t" x $t ~ ' ' x $s, |(($t ?? (' ' x 8 ~ "\t" x ($t - 1) ~ ' ' x $s, "\t" x ($t - 1) ~ ' ' x 8 ~ ' ' x $s) !! ()))).unique.List }
my @mixed = (^60).map({ my $body = one-of(@bodies); my @s = spellings(one-of((4, 8, 12, 16, 20, 24))); ($body, [ (^($body.elems + 1)).map({ one-of(@s) }) ].item) }).List;
law 'spaces or tabs or both, the width of the terminator\'s indentation is taken from every line', @mixed, -> $b, $in { my @l = $b.list; str-is(EVAL(heredoc('qq:to/END/', @l, -> $i { $in[$i // * - 1] })), text(@l)) };
law 'what a line has beyond the terminator\'s indentation stays, a tab as a tab', (|(|(4 .. 9).map({ (['line one', 'line two'], ($_, "\t")) })), |pairs-of(@bodies, (((4 .. 9) X ("\t", ' ', "\t\t", "\t  ", '   ')).map(*.List).List), :n(60))).List, -> $b, $how { my ($w, $extra) = $how.list; my @l = $b.list;
    my $in = ' ' x $w; my @want = @l.kv.map(-> $i, $x { $i % 2 ?? $extra ~ $x !! $x }); str-is(EVAL(heredoc('q:to/END/', @l, -> $i { $i.defined && $i % 2 ?? $in ~ $extra !! $in })), text(@want)) };
law 'the same Makefile four ways', (("\t", "\t", "\t"), (' ' x 8, ' ' x 8, ' ' x 8), ("\t", "\t", ' ' x 8), (' ' x 8, "\t", "\t"), ("\t", ' ' x 8, ' ' x 8)).List, -> $head, $recipe, $end {
    str-is(EVAL("Q:to<MAKE>;\n{$head}foo: bar\n{$recipe}\techo 'AGAIN';\n{$end}MAKE\n"), "foo: bar\n\techo 'AGAIN';\n") };

# ---- interpolation and escapes ----
law 'a line may be made of interpolations only, at the start, in the middle or at the end', (|((['stuff'], 'foo'),), |pairs-of(@bodies, words-domain(:n(30)), :n(30))).List, -> $b, $w { our ($one, $two) = $w, 'bar'; my @l = $b.list;
    my $decl = "my \$one = '$w'; my \$two = 'bar'; "; my sub run(@lines) { EVAL($decl ~ heredoc('qq:to/END/', @lines, { '    ' })) }
    ('start' => str-is(run(('{$one}{$two}', |@l)), text(($w ~ 'bar', |@l))), 'end' => str-is(run((|@l, '{$one}{$two}')), text((|@l, $w ~ 'bar'))), 'middle' => str-is(run((|@l, '$one', |@l)), text((|@l, $w, |@l))), 'alone' => str-is(run(('$one$two',)), $w ~ "bar\n")) };
law 'line ends and tabs written as escapes take no part in the indentation, and there is no warning', (|(|(('\n', "\n"), ('\r\n', "\r\n"), ('\t', "\t")).map({ (['foo', 'bar'], $_) })), |pairs-of(@bodies, (('\n', "\n"), ('\r\n', "\r\n"), ('\t', "\t"), ('\n\t', "\n\t")).List, :n(40))).List, -> $b, $e { my ($esc, $is) = $e.list; my $said = 0; my $got;
    { $got = EVAL(heredoc('qq:to/END/', (|$b, "foo{$esc}bar", "{$esc}last"), { '        ' })); CONTROL { when CX::Warn { $said++; .resume } } }
    ('text' => str-is($got, text((|$b, "foo{$is}bar", "{$is}last"))), 'quiet' => $said == 0) };

# ---- the opener ----
law 'spaces before the adverbs and the terminator, quoted in any way', pairs-of(@bodies, ("q :to 'END'", 'q:to "END"', 'q :to<END>', 'q  :to  /END/', 'q :heredoc "END"', 'Q :to [END]', 'qq :to「END」').List, :n(40)), -> $b, $open { my @l = $b.list; str-is(EVAL(heredoc($open, @l, { '    ' })), text(@l)) };
law 'an adverb after :heredoc or :to applies to the heredoc, with spaces or without', (|((['omg wtf bbq', 'amazing cat'], 3),), |pairs-of(@bodies, (0 .. 30).list, :n(30))).List, -> $b, $n { my @l = |$b, "2+$n=\{2+$n\}"; my @c = |$b, "2+$n={ 2 + $n }";
    ('closure' => str-is(EVAL(heredoc('q :heredoc :c "END"', @l, { '    ' })), text(@c)), 'glued' => str-is(EVAL(heredoc('q:to:c/END/', @l, { '    ' })), text(@c)), 'words' => alike(EVAL(heredoc('q :heredoc :w "END"', $b, { '    ' })).List, text($b).words.List), 'before' => str-is(EVAL(heredoc('q :c :to "END"', @l, { '    ' })), text(@c))) };
law 'a constant may be a heredoc', @bodies, -> $b { my @l = $b.list; str-is(EVAL("constant TEXT = " ~ heredoc("q :to 'END'", @l, { '    ' }, 'TEXT')), text(@l)) };

# ---- inside a block ----
# The body starts after the line of the opener, so after the block, and that is the scope it sees.
law 'a heredoc opened in a one-line block has its text after the block', pairs-of(@bodies, ('sub f() { HERE }', 'my &f = { HERE }', 'my &f = -> { HERE }', 'my $x = 1; sub f() { if $x { return HERE } }', 'sub f() { my $t = HERE; $t }').List, :n(40)), -> $b, $block { my @l = $b.list;
    str-is(EVAL($block.subst('HERE', 'q:to/END/') ~ "\n" ~ text(@l.map({ "   $_" })) ~ "   END\nf"), text(@l)) };
law 'that text sees the variables declared outside the block and not those inside', words-domain(:n(20)), -> $w {
    ('outside' => str-is(EVAL("my \$a; sub f() \{ \$a = '$w'; qq:to/END/ \}\n   <\$a>\n   END\nf"), "<$w>\n"),
     'inside a sub' => throws-a({ EVAL("sub f() \{ my \$a = '$w'; qq:to/END/ \}\n   \$a\n   END\nf") }),
     'inside an if' => throws-a({ EVAL("my \$x = 1; if \$x \{ my \$var = '$w'; my \$s = qq:to/END/ \}\n   not \$var\n   END\n1") })) };
law 'a heredoc in a BEGIN block', @bodies, -> $b { my @l = $b.list; str-is(EVAL("my \$s; BEGIN \{ \$s = q:to/END/ \}\n" ~ text(@l.map({ "    $_" })) ~ "    END\n\$s"), text(@l)) };

done-laws;
