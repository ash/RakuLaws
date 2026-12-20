# Laws behind roast/S26-documentation/06-lists.t, 14-defn.t and 15-numbered-alias.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub pod-of(Str $text) { EVAL "\n$text\n\$=pod" }
sub paras($b) { $b.contents.map(*.contents.join).List }

sub words($n) { (^(1 + rnd($n))).map({ (^(1 + rnd(6))).map({ one-of(['a' .. 'z']) }).join }).join(' ') }
my @texts = (^80).map({ words(5) }).List;
my @items = (^100).map({ (^(1 + rnd(7))).map({ (1 + rnd(5), one-of(@texts)) }).eager.List.item }).List;

law '=itemN lines are Items with their level and text, in order', @items, -> $l {
    my $c = pod-of("=begin pod\n{$l.map({ "=item{.[0]} {.[1]}\n" }).join}=end pod\n")[0].contents;
    ('elems' => equal($c.elems, $l.elems), 'Item' => so($c.all ~~ Pod::Item), 'levels' => alike($c.map(*.level.Int).List, $l.map(*[0]).List),
     'texts' => alike($c.map({ paras($_)[0] }).List, $l.map(*[1]).List)) };
law 'spaces after =item and blank lines between items change nothing', pairs-of(@items, (1 .. 5), :n(60)), -> $l, $n {
    my $c = pod-of("=begin pod\n{$l.map({ "=item{.[0]}{' ' x $n}{.[1]}\n" ~ "\n" x ($n mod 3) }).join}=end pod\n")[0].contents;
    alike($c.map({ (.level.Int, paras($_)[0]) }).List, $l.map({ (.[0], .[1]) }).List) };
law '=item is =item1',                              @texts, -> $t { my $b = pod-of("=item $t\n")[0]; $b ~~ Pod::Item && equal($b.level, 1) && alike(paras($b), ($t,)) };
law 'a delimited item holds several paragraphs',    pairs-of(lists-of(@texts, :n(40), :max(4)).grep(*.elems), (1 .. 4), :n(60)), -> $l, $n {
    my $b = pod-of("=begin item$n\n{$l.join("\n\n")}\n=end item$n\n")[0]; $b ~~ Pod::Item && equal($b.level, $n) && alike(paras($b), $l.List) };
law 'the three forms of an item are the same',      pairs-of((1 .. 6), @texts, :n(50)), -> $n, $t {
    my @b = ("=begin item$n\n$t\n=end item$n\n", "=for item$n\n$t\n", "=item$n $t\n").map({ pod-of($_)[0] });
    so @b.map({ $_ ~~ Pod::Item && .level == $n && paras($_) eqv ($t,) }).all };
law 'a paragraph after the items is not part of the last one', pairs-of(@items, @texts, :n(50)), -> $l, $t {
    my $c = pod-of("=begin pod\n{$l.map({ "=item{.[0]} {.[1]}\n" }).join}\n$t\n=end pod\n")[0].contents; equal($c.elems, $l.elems + 1) && $c[*-1] ~~ Pod::Block::Para && same-str($c[*-1].contents.join, $t) };

# =defn: the first line is the term, the rest the definition.
law 'a =defn has its first line as term and the rest as its paragraph', pairs-of(@texts, @texts, :n(80)), -> $term, $text {
    my @b = ("=defn $term\n$text\n", "=for defn\n$term\n$text\n", "=begin defn\n$term\n$text\n=end defn\n").map({ pod-of($_)[0] });
    ('class' => so(@b.all ~~ Pod::Defn), 'abbreviated term' => same-str(@b[0].term, $term), '=for term' => same-str(@b[1].term, $term), '=begin term' => same-str(@b[2].term, $term),
     'texts' => alike(@b.map({ paras($_) }).List, (($text,) xx 3).List)) };
law 'the lines of a definition run together into one paragraph', pairs-of(@texts, lists-of(@texts, :n(40), :max(4)).grep(*.elems), :n(50)), -> $term, $l {
    my $b = pod-of("=defn $term\n{$l.join("\n")}\n")[0]; same-str($b.term, $term) && alike(paras($b), ($l.join(' '),)) };
law 'a delimited definition can have several paragraphs', pairs-of(@texts, lists-of(@texts, :n(40), :max(4)).grep(*.elems), :n(50)), -> $term, $l {
    my $b = pod-of("=begin defn\n$term\n{$l.join("\n\n")}\n=end defn\n")[0]; same-str($b.term, $term) && alike(paras($b), $l.List) };

# '#' as the first word of an abbreviated block stands for :numbered.
my @kinds = <para item item2 head head1 head3 defn Foo line>;
law '# first in an abbreviated block means :numbered and is not text', pairs-of(@kinds, @texts, :n(60)), -> $k, $t {
    my $b = pod-of("=$k # $t\nmore\n")[0]; my $plain = pod-of("=$k $t\nmore\n")[0];
    ('numbered' => ?$b.config<numbered>, 'plain is not' => !($plain.config<numbered>:exists), 'same text' => alike(paras($b), paras($plain)),
     'same term' => $k ne 'defn' || same-str($b.term, $plain.term)) };
law 'so it does for code, input, output and table', <code input output table>, -> $k { my $b = pod-of("=$k # foo\ninfo\n")[0]; ?$b.config<numbered> && ($b.config<numbered>:exists) };
law ':numbered says the same in the other two forms', pairs-of(<para item item2 head1 Foo>, @texts, :n(40)), -> $k, $t {
    my $for = pod-of("=for $k :numbered\n$t\n")[0]; my $begin = pod-of("=begin $k :numbered\n$t\n=end $k\n")[0];
    ('=for' => same($for.config<numbered>, True), '=begin' => same($begin.config<numbered>, True), 'text' => alike(paras($for), ($t,)) && alike(paras($begin), ($t,))) };
law 'a # later in the text is text',                pairs-of(<para item head1>, @texts, :n(30)), -> $k, $t {
    my $b = pod-of("=$k $t # x\n")[0]; !($b.config<numbered>:exists) && alike(paras($b), ("$t # x",)) };

table 'item-level', <item item0 item1 item10 item01 items itemx>, -> $k { my $b = pod-of("=$k x\n")[0]; $b.^name ~ ' ' ~ ($b.?level // '').raku ~ ' ' ~ ($b.?name // '') };
table 'numbered', ("=item # x\n", "=item #x\n", "=item  #  x\n", "=item #\n", "=for item\n# x\n", "=begin item\n# x\n=end item\n", "=item\n# x\n"),
    -> $t { my $b = pod-of($t)[0]; ($b.config<numbered> // 'no').raku ~ ' ' ~ paras($b).raku };
table 'defn', ("=defn\n", "=defn x\n", "=defn\nx\ny\n", "=defn x\n\ny\n", "=defn B<x>\ny\n", "=defn x\n  y\n"), -> $t { my $p = pod-of($t)[0]; $p.term.raku ~ ' ' ~ $p.contents.map(*.contents).raku };

done-laws;
