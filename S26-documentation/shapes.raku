# Laws behind roast/S26-documentation/01-delimited.t, 02-paragraph.t, 03-abbreviated.t, 04-code.t, 07-tables.t, 07a-tables.t, 07c-tables.t,
# 08-formattingcodes.t and 12-non-breaking-space.t: pods of mixed parts, and the tables that tables.raku leaves out.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub pod-of(Str $text) { EVAL "\n$text\n\$=pod" }
sub tree($b) {
    given $b {
        when Str               { $_ }
        when Pod::Heading      { "head{.level}[{.contents.map(&tree).join('|')}]" }
        when Pod::Item         { "item{.level}[{.contents.map(&tree).join('|')}]" }
        when Pod::Block::Para  { "para({.contents.map(&tree).join})" }
        when Pod::Block::Code  { "code({.contents.join.chomp})" }
        when Pod::Block::Named { "{.name}[{.contents.map(&tree).join('|')}]" }
        default                { .^name }
    }
}
sub word { (^(2 + rnd(6))).map({ one-of(['a' .. 'z']) }).join }
sub text { (^(1 + rnd(5))).map({ word }).join(' ') }

# Parts of a pod: what each is written as, and what it should become. A directive and its text may be indented.
sub part($kind) {
    my $t = text; my $name = one-of(<Got Bidden Bar bold Podcast Itemization>); my $in = one-of(['', '    ']); my $more = one-of(['', '    ']);
    given $kind {
        when 'para'   { ($t, "para($t)") }
        when 'code'   { my $u = text; ("    $t;\n        $u;", "code($t;\n    $u;)") }
        when 'head'   { my $n = 1 + rnd(4); ("{$in}=head$n $t", "head{$n}[para($t)]") }
        when 'for'    { ("{$in}=for $name\n$in$more$t", "{$name}[para($t)]") }
        when 'begin'  { ("{$in}=begin $name\n$in$more$t\n{$in}=end $name", "{$name}[para($t)]") }
        when 'direct' { my $u = word; ("{$in}=$name $t\n$in$more$u", "{$name}[para($t $u)]") }
    }
}
sub parts($n) { my @k; while @k < $n { my $k = one-of(<para code head for begin direct>); @k.push($k) unless $k eq 'code' && @k && @k[*-1] ne 'para' }; @k.map({ part($_).List.item }).List }
my @pods = (|(<for begin direct>.map({ (part('para').List.item, part($_).List.item, part('para').List.item).List.item })), |(^60).map({ parts(1 + rnd(6)).item })).List;
law 'a pod holds exactly the parts that were written, in their order', @pods, -> $p { my $b = pod-of("=begin pod\n{$p.map(*[0]).join("\n\n")}\n\n=end pod\n"); my @want = $p.map(*[1]);
    ('one block' => equal($b.elems, 1), 'elems' => equal($b[0].contents.elems, @want.elems), 'each' => same-str(tree($b[0]), "pod[{@want.join('|')}]")) };
law 'a code line indented less than the one before starts a new code block', (^40).map({ my $n = 2 + rnd(4); (^$n).map({ (one-of([text() ~ ';', text() ~ "\n  " ~ text()]), rnd(2) ?? "\n\n" !! "\n").List.item }).eager.List.item }).List, -> $l { my $in = 2 * $l.elems + 1; my $source = ''; my @want;
    for $l.list -> $p { $source ~= $p[0].lines.map({ ' ' x $in ~ $_ }).join("\n") ~ $p[1]; @want.push("code({$p[0]})"); $in -= 2 }; same-str(tree(pod-of("=begin pod\nFun comes\n\n$source\n=end pod\n")[0]), "pod[para(Fun comes)|{@want.join('|')}]") };
law 'in a code block an indented =begin or =end is text', <code pod table comment Foo>, -> $n { my $inner = "    foo foo\n    =begin $n\n    =end $n\n    =for $n"; my $b = pod-of("=begin code\n$inner\n=end code\n"); ('Code' => $b.elems == 1 && $b[0] ~~ Pod::Block::Code, 'text' => same-str($b[0].contents.join.chomp, $inner)) };
law 'a line that starts with = and a space is text', (^12).map({ (text(), text(), text()).List }).List, -> $a, $b, $c { my $p = pod-of("=begin kwid\n\n= $a\n$b\n\n$c\n=end kwid\n")[0]; ('tree' => same-str(tree($p), "kwid[para(= $a $b)|para($c)]"), 'Para' => $p.contents[0] ~~ Pod::Block::Para && $p.contents[1] ~~ Pod::Block::Para) };
my @nbsp = 0x00A0, 0x202F, 0x2060, 0xFEFF;
law 'a non-breaking space stays what it is in a heading', (@nbsp X (1 .. 4)).List, -> ($c, $n) { my $a = "Raku{$c.chr}Language"; my $s = pod-of("=head$n $a two  words\n")[0].contents[0].contents[0]; same-str($s, "$a two words") && alike($s.comb.map(*.ord).List, "$a two words".comb.map(*.ord).List) };

# Tables.
sub table-of(Str $lines) { pod-of("=begin table\n$lines\n=end table\n")[0] }
sub rows($t) { $t.contents.map(*.map(*.Str).List).List }
sub heads($t) { $t.headers.map(*.Str).List }
sub cells($r, $c) { (^$r).map({ (^$c).map({ (^(1 + rnd(2))).map({ word }).join(' ') }).eager.List }).eager.List }
sub widths(@r) { (^@r[0].elems).map(-> $i { @r.map({ $_[$i].chars }).max }).List }
sub padded($r, @w) { (^@w).map(-> $i { $r[$i] ~ ' ' x (@w[$i] - $r[$i].chars) }).List }
my @tables = (^30).map({ cells(2 + rnd(4), 2 + rnd(3)).item }).List;
law 'each row may divide its columns by | or by +', @tables, -> $t { my @w = widths(@$t); my @l = $t.map({ padded($_, @w).join(one-sep()) }); my $p = table-of("{@l[0]}\n{'=' x @l[0].chars}\n{@l.skip.join("\n")}"); my $q = table-of(@l.join("\n"));
    ('headers' => alike(heads($p), $t[0].List), 'rows' => alike(rows($p), $t.skip.List), 'without a rule' => alike(rows($q), $t.List)) };
my $turn = 0; sub one-sep { $turn++ %% 2 ?? ' | ' !! ' + ' }
law 'a separator at the end of a row makes an empty last cell', pairs-of(@tables.grep(*.elems > 2).List, ('|', '+'), :n(60)), -> $t, $s { my @holes = $t.map(*.Array); @holes[$_][*-1] = '' for (^@holes).grep({ $_ %% 2 }); my @w = widths(@holes); my @l = @holes.map({ padded($_, @w).join(" $s ").trim-trailing }); my $rule = @w.map({ '-' x $_ }).join('-+-'); my $want = @holes.map(*.List).List;
    ('rows' => alike(rows(table-of(@l.join("\n"))), $want), 'rules between' => alike(rows(table-of(@l.join("\n$rule\n"))), $want), 'under headers' => alike(rows(table-of("{@w.map({ 'H' ~ 'h' x $_ - 1 }).join(" $s ")}\n{$rule.trans('-' => '=')}\n{@l.join("\n")}")), $want)) };
law 'tic-tac-toe: where the columns are divided by spaces, an empty cell is a blank in its column', (|(^25).map({ my @b = (^3).map({ [(^3).map({ one-of(['X', 'O', '']) })] }); @b[rnd(3)] = [<X O X>]; $_ eq ['', '', ''] and $_[0] = 'O' for @b; @b.map(*.List).List.item }).grep({ .[0][0] || .[0][1] }), (('X', 'O', ''), ('', 'X', 'O'), ('', '', 'X'))).List, -> $b { my @l = $b.map({ '    ' ~ .map({ $_ || ' ' }).join('   ') }); my $visible = $b.map({ '    ' ~ .map({ $_ || ' ' }).join(' | ') });
    ('spaces' => alike(rows(table-of(@l.join("\n   ===========\n"))), $b.map(*.List).List), '|' => alike(rows(table-of($visible.join("\n   ---+---+---\n"))), $b.map(*.List).List)) };
my @tall = (^25).map({ my $c = 2 + rnd(2); (^(2 + rnd(3))).map({ cells(1 + rnd(3), $c) }).eager.List.item }).List;
sub merged($row) { (^$row[0].elems).map(-> $i { $row.map(*[$i]).join(' ') }).List }
law 'blank lines divide rows of several lines, under headers', pairs-of(@tall, ('    ', ' | '), :n(50)), -> $t, $s { my @w = widths($t.map(*.Slip).List).map({ $_ max 3 }); my $p = table-of("\n{@w.map({ 'H' ~ 'h' x $_ - 1 }).join($s)}\n{@w.map({ '=' x $_ }).join($s eq ' | ' ?? '=+=' !! $s)}\n{$t.map({ .map({ padded($_, @w).join($s) }).join("\n") }).join("\n\n")}\n");
    ('headers' => alike(heads($p), @w.map({ 'H' ~ 'h' x $_ - 1 }).List), 'rows' => alike(rows($p), $t.map(&merged).List)) };
law 'blank lines at the start and at the end of a table divide nothing', (1 .. 6).list, -> $n { my @w = (^$n).map({ word }); my $blank = "\n" x ($n % 3 + 1); my $p = table-of($blank ~ @w.join("\n") ~ $blank); alike(rows($p), @w.map({ ($_,) }).List) && equal($p.headers.elems, 0) };
law 'a table of one column can have headers',       pairs-of((1 .. 6).list, ('-', '=')), -> $n, $c { my @w = (^$n).map({ word }); my $p = table-of("head\n{$c x 4}\n{@w.join("\n")}"); alike(heads($p), ('head',)) && alike(rows($p), @w.map({ ($_,) }).List) };

# The whole way to text.
my $dir = $*TMPDIR.add("laws-shapes-$*PID"); $dir.mkdir;
law '--doc=Text writes nested blocks with their formatting codes read, and warns about nothing', (('E<alpha;beta>E<alpha;beta;gamma>', 'αβαβγ'), ('E<65;66> B<plain>', 'AB plain')), -> $code, $want { my $f = $dir.add('nested.raku'); $f.spurt("=for pod\n=for nested\n=for para :nested(1)\n$code\n");
    my $p = run $*EXECUTABLE, '--doc=Text', $f.Str, :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); my $code-is = $p.exitcode; $f.unlink; ('out' => same-str($out, "$want\n"), 'err' => same-str($err, ''), 'exit' => equal($code-is, 0)) };
$dir.rmdir;

done-laws;
