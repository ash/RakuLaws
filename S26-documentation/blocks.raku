# Laws behind roast/S26-documentation/01-delimited.t, 02-paragraph.t, 03-abbreviated.t and 12-non-breaking-space.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Pod written from a small model and read back from $=pod.
sub pod-of(Str $text) { EVAL "\n$text\n\$=pod" }
# A block written as text: its kind, its name or level, and what it holds.
sub tree($b) {
    given $b {
        when Str                { $_ }
        when Pod::Heading       { "head{.level}[{.contents.map(&tree).join('|')}]" }
        when Pod::Item          { "item{.level}[{.contents.map(&tree).join('|')}]" }
        when Pod::Block::Para   { "para({.contents.map(&tree).join})" }
        when Pod::Block::Code   { "code({.contents.join.chomp})" }
        when Pod::Block::Named  { "{.name}[{.contents.map(&tree).join('|')}]" }
        default                 { .^name }
    }
}

my @letters = 'a' .. 'z';
sub word { (^(1 + rnd(7))).map({ one-of(@letters) }).join }
sub words($n) { (^(1 + rnd($n))).map({ word }).eager.List }
# A paragraph is its words; it can be laid out on lines in many ways.
sub laid-out(@w) { my $t = @w[0]; $t ~= one-of([' ', '  ', "\n", ' ', "\t"]) ~ $_ for @w.skip; $t }
my @names = <foo bar Foo something more-needed DESCRIPTION SYNOPSIS TITLE VERSION kwid>;
my @paras = (^80).map({ my @w = words(8); (@w.join(' '), laid-out(@w)) }).List;
my @docs  = (^60).map({ (one-of(@names), (^(1 + rnd(4))).map({ @paras[rnd(+@paras)] }).eager.List) }).List;

law 'a delimited block has its name and no contents when empty', @names, -> $n { my $b = pod-of("=begin $n\n=end $n\n")[0];
    ('named' => $b ~~ Pod::Block::Named, 'Pod::Block' => $b ~~ Pod::Block, 'name' => same-str($b.name, $n), 'contents' => equal($b.contents.elems, 0)) };
law 'so do the paragraph and the abbreviated block', @names, -> $n {
    same-str(pod-of("=for $n\n")[0].&tree, "{$n}[]") && same-str(pod-of("=$n\n")[0].&tree, "{$n}[]") };
law 'a delimited block holds one Para for each paragraph, its white space reduced to single spaces', @docs, -> $n, @ps {
    same-str(pod-of("=begin $n\n{@ps.map(*[1]).join("\n\n")}\n=end $n\n")[0].&tree, "{$n}[{@ps.map({ "para({.[0]})" }).join('|')}]") };
law 'any number of blank lines, also with spaces in them, divides two paragraphs', pairs-of(@docs, ("\n\n", "\n\n\n", "\n \n", "\n\t\n\n   \n"), :n(80)), -> $d, $gap { my ($n, @ps) := $d.list;
    same-str(pod-of("=begin $n\n{@ps.map(*[1]).join($gap)}\n=end $n\n")[0].&tree, "{$n}[{@ps.map({ "para({.[0]})" }).join('|')}]") };
law 'the delimited, the paragraph and the abbreviated form of a block are the same', pairs-of(@names, @paras, :n(40)), -> $n, $p {
    my $want = "{$n}[para({$p[0]})]";
    ('=begin' => same-str(pod-of("=begin $n\n{$p[1]}\n=end $n\n")[0].&tree, $want), '=for' => same-str(pod-of("=for $n\n{$p[1]}\n")[0].&tree, $want),
     '=name' => same-str(pod-of("=$n {$p[1]}\n")[0].&tree, $want), '=name, next line' => same-str(pod-of("=$n\n{$p[1]}\n")[0].&tree, $want)) };
law 'a paragraph block ends at the blank line; what follows belongs to the block around it', triples-of(@names, @paras, @paras, :n(40)), -> $n, $p, $q {
    ('=for' => same-str(pod-of("=begin pod\n=for $n\n{$p[1]}\n\n{$q[1]}\n=end pod\n")[0].&tree, "pod[{$n}[para({$p[0]})]|para({$q[0]})]"),
     '=name' => same-str(pod-of("=begin pod\n=$n {$p[1]}\n\n{$q[1]}\n=end pod\n")[0].&tree, "pod[{$n}[para({$p[0]})]|para({$q[0]})]")) };
law 'a directive ends a paragraph block without a blank line', triples-of(@names, @paras, @paras, :n(40)), -> $n, $p, $q {
    same-str(pod-of("=begin pod\n=for $n\n{$p[1]}\n=for other\n{$q[1]}\n=end pod\n")[0].&tree, "pod[{$n}[para({$p[0]})]|other[para({$q[0]})]]") };
law 'the text of a paragraph is a Str without line ends', @paras.head(60), -> $s, $t { my $c = pod-of("=pod $t\n")[0].contents[0].contents;
    ('one part' => equal($c.elems, 1), 'Str' => $c[0] ~~ Str, 'one line' => !$c[0].contains("\n"), 'words' => alike($c[0].words.List, $t.words.List)) };

# Headings.
law '=headN is a Heading of level N, =head one of level 1', pairs-of((1 .. 9), @paras, :n(30)), -> $n, $p {
    ('=headN' => same-str(pod-of("=head$n {$p[1]}\n")[0].&tree, "head{$n}[para({$p[0]})]"), '=head' => same-str(pod-of("=head {$p[1]}\n")[0].&tree, "head1[para({$p[0]})]"),
     '=for' => same-str(pod-of("=for head$n\n{$p[1]}\n")[0].&tree, "head{$n}[para({$p[0]})]"),
     '=begin' => same-str(pod-of("=begin head$n\n{$p[1]}\n=end head$n\n")[0].&tree, "head{$n}[para({$p[0]})]"), 'level' => equal(pod-of("=head$n x\n")[0].level, $n)) };

# Blocks in blocks: (name, (parts)) where a part is a paragraph or a block again.
sub block($depth) { (one-of(@names), (^(1 + rnd(3))).map({ $depth && rnd(2) ?? block($depth - 1).item !! words(5).join(' ') }).eager.List) }
sub model($b) { $b ~~ Str ?? "para($b)" !! "{$b[0]}[{$b[1].map(&model).join('|')}]" }
sub written($b, $in = '', :$step = '') {
    $b ~~ Str ?? "$in$b\n\n" !! "{$in}=begin {$b[0]}\n" ~ $b[1].map({ written($_, $in ~ $step, :$step) }).join ~ "{$in}=end {$b[0]}\n\n" }
my @blocks = (^70).map({ block(3).item }).List;
law 'blocks nest to any depth',                     @blocks, -> $b { same-str(pod-of(written($b))[0].&tree, model($b)) };
law 'a whole block can be indented',                @blocks, -> $b { same-str(pod-of(written($b, '    '))[0].&tree, model($b)) };
law '$=pod has the outer blocks in the order they were written', lists-of(@blocks, :n(50), :max(5)), -> $l { my $p = pod-of($l.map({ written($_) }).join);
    ('elems' => equal($p.elems, $l.elems), 'each' => same-str($p.map(&tree).join(' '), $l.map(&model).join(' '))) };
law 'code between two blocks does not change them',  pairs-of(@blocks, @blocks, :n(50)), -> $a, $b {
    same-str(EVAL("my \$x = 1;\n{written($a)}\n\$x++;\n{written($b)}\n\$=pod").map(&tree).join(' '), "{model($a)} {model($b)}") };
law 'the Pod of EVALed code is not in the $=pod of the code around it', @blocks.head(20), -> $b { pod-of(written($b)); equal($=pod.elems, 0) };
law 'a file of Pod need not end with a line end',    @blocks.head(40), -> $b { EVAL("\n" ~ written($b).trim); True };
law 'a block that is not closed, or closed by another name, is an error', pairs-of(@names, @paras, :n(30)), -> $n, $p {
    ('not closed' => throws-a({ EVAL "\n=begin $n\n{$p[1]}\n" }), 'another name' => throws-a({ EVAL "\n=begin $n\n{$p[1]}\n=end x$n\n" })) };

# White space that does not break: kept as written, in a paragraph and in a table cell.
my @nbsp = 0x00A0, 0x202F, 0x2060, 0xFEFF;
my @breaking = 0x0009, 0x0020, 0x1680, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2008, 0x2009, 0x200A, 0x205F, 0x3000;
law 'a non-breaking space stays what it is in a paragraph', pairs-of(@nbsp, (^40).map({ (word, word).List }), :n(60)), -> $c, $w {
    same-str(pod-of("=pod {$w[0]}{$c.chr}{$w[1]}\n")[0].&tree, "pod[para({$w[0]}{$c.chr}{$w[1]})]") };
law 'a run of breaking spaces is one space in a paragraph', pairs-of(lists-of(@breaking, :n(60)).grep(*.elems), (^40).map({ (word, word).List }), :n(60)), -> $l, $w {
    same-str(pod-of("=pod {$w[0]}{$l.chrs}{$w[1]}\n")[0].&tree, "pod[para({$w[0]} {$w[1]})]") };
law 'and in a table cell',                           pairs-of(@nbsp, @breaking), -> $c, $b {
    my $row = pod-of("=begin table\na{$c.chr}b{$b.chr}c | d {$c.chr} e{$b.chr}f\n=end table\n")[0].contents[0];
    same-str($row[0], "a{$c.chr}b c") && same-str($row[1], "d {$c.chr} e f") };

table 'block-shapes', ("=pod a \n", "=pod  a  b\t\n", "=begin pod\n\n\n=end pod\n", "=begin  pod  \nx\n=end  pod  \n", "=foo\n\nbar\n", "=begin foo\nx\n=end foo\n=begin foo\ny\n=end foo\n",
    "=begin pod\n= x\ny\n=end pod\n", "=begin pod\n== x\n=end pod\n", "=begin pod\n=3\n=end pod\n", "=head0 x\n", "=head10 x\n", "=head1\n\n", "=headx y\n", "=para x\n", "=begin para\nx\n\ny\n=end para\n", "=nested x\n"),
    -> $t { pod-of($t).map(&tree).join(' ') };

done-laws;
