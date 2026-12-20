# Laws behind roast/S26-documentation/07-tables.t, 07a-tables.t, 07b-tables.t and 07c-tables.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub pod-of(Str $text) { EVAL "\n$text\n\$=pod" }
sub table-of(Str $lines) { pod-of("=begin table\n$lines\n=end table\n")[0] }
sub rows($t) { $t.contents.map(*.map(*.Str).List).List }
sub heads($t) { $t.headers.map(*.Str).List }

# A table is a list of rows of cells, all rows of one length.
sub word { (^(1 + rnd(6))).map({ one-of([flat 'a' .. 'z', 'A' .. 'Z', '0' .. '9', 'é']) }).join }
sub cell { (^(1 + rnd(3))).map({ word }).join(' ') }
sub cells($rows, $cols) { (^$rows).map({ (^$cols).map({ cell }).eager.List }).eager.List }
my @tables = (^50).map({ cells(1 + rnd(5), 2 + rnd(3)).item }).List;

sub widths(@rows) { (^@rows[0].elems).map(-> $i { @rows.map({ ($_[$i] // '').chars }).max }).List }
sub padded($row, @w) { (^@w).map(-> $i { my $c = $row[$i] // ''; $c ~ ' ' x (@w[$i] - $c.chars) }).List }
sub drawn(@rows, $sep = ' | ') { my @w = widths(@rows); @rows.map({ padded($_, @w).join($sep) }).List }
sub rule(@rows, $mark, $cross) { widths(@rows).map({ $mark x $_ + 2 }).join($cross).substr(1) }

law 'columns divided by | give the cells, row by row', @tables, -> $t { my $p = table-of(drawn(@$t).join("\n"));
    ('class' => $p ~~ Pod::Block::Table, 'cells' => alike(rows($p), $t.List), 'no headers' => equal($p.headers.elems, 0)) };
law 'so do columns divided by +, or by two spaces and more', pairs-of(@tables, (' + ', '  ', '    '), :n(100)), -> $t, $sep { alike(rows(table-of(drawn(@$t, $sep).join("\n"))), $t.List) };
law 'the cells are trimmed and need not be aligned', @tables.head(50), -> $t { alike(rows(table-of($t.map({ .join('    |  ') }).join("\n"))), $t.List) };
law 'the whole table can be indented',              pairs-of(@tables, (1 .. 8), :n(50)), -> $t, $n { alike(rows(table-of(drawn(@$t).map({ ' ' x $n ~ $_ }).join("\n"))), $t.List) };
law 'the delimited, the paragraph and the abbreviated table are the same', @tables.head(50), -> $t { my $text = drawn(@$t).join("\n");
    ('=for' => alike(rows(pod-of("=for table\n$text\n")[0]), $t.List), '=table' => alike(rows(pod-of("=table\n$text\n")[0]), $t.List)) };

# Headers: a rule after the first row.
law 'a rule of = or - under the first row makes it the headers', pairs-of(@tables.grep(*.elems > 1), (('=', '|'), ('=', '+'), ('-', '+'), ('-', '|'), ('=', '=')), :n(100)), -> $t, $r {
    my @l = drawn(@$t); my $p = table-of((@l[0], rule(@$t, |$r), |@l.skip).join("\n"));
    ('headers' => alike(heads($p), $t[0].List), 'rows' => alike(rows($p), $t.skip.List)) };
law 'also where the columns are divided by spaces', @tables.grep(*.elems > 1).head(50).List, -> $t {
    my @l = drawn(@$t, '   '); my $p = table-of((@l[0], widths(@$t).map({ '=' x $_ }).join('   '), |@l.skip).join("\n"));
    ('headers' => alike(heads($p), $t[0].List), 'rows' => alike(rows($p), $t.skip.List)) };
law 'a border around the table is not part of it',  @tables.grep(*.elems > 1).head(50).List, -> $t {
    my @l = drawn(@$t).map({ "| $_ |" }); my $r = '+' ~ widths(@$t).map({ '-' x $_ + 2 }).join('+') ~ '+';
    my $p = table-of(($r, @l[0], $r, |@l.skip, $r).join("\n")); ('headers' => alike(heads($p), $t[0].List), 'rows' => alike(rows($p), $t.skip.List)) };

# Rows of several lines.
my @tall = (^60).map({ my $cols = 2 + rnd(2); (^(3 + rnd(3))).map({ cells(1 + rnd(3), $cols) }).eager.List.item }).List;
sub merged($row) { (^$row[0].elems).map(-> $i { $row.map(*[$i]).join(' ') }).List }
law 'with a rule between all rows, the lines between two rules are one row', @tall, -> $t { my @all = $t.map(*.Slip); my @w = widths(@all);
    my $p = table-of($t.map({ .map({ padded($_, @w).join(' | ') }).join("\n") }).join("\n{rule(@all, '-', '+')}\n"));
    alike(rows($p), $t.map(&merged).List) };
law 'also under headers',                           @tall, -> $t { my @all = $t.map(*.Slip); my @w = widths(@all); my @p = $t.map({ .map({ padded($_, @w).join(' | ') }).join("\n") });
    my $p = table-of(@p[0] ~ "\n{rule(@all, '=', '+')}\n" ~ @p.skip.join("\n{rule(@all, '-', '+')}\n"));
    ('headers' => alike(heads($p), merged($t[0])), 'rows' => alike(rows($p), $t.skip.map(&merged).List)) };

# Uneven rows and empty cells.
law 'a row with too few cells is filled up with empty ones', pairs-of(@tables.grep(*.elems > 1), (1 .. 3), :n(60)), -> $t, $n {
    my $keep = max 2, $t[0].elems - $n; my @short = $t.map(*.List); @short[*-1] = @short[*-1].head($keep).List;
    my $p = table-of(@short.map(*.join(' | ')).join("\n")); alike(rows($p), @short.map({ (|$_, |('' xx $t[0].elems - .elems)).List }).List) };
law 'an empty cell between visible separators is an empty string', pairs-of(@tables.grep(*.elems > 1), (1 .. 9), :n(60)).grep(-> ($t, $k) { $k mod $t.elems || $k mod $t[0].elems }).List, -> $t, $k {
    my @holes = $t.map(*.Array); @holes[$k mod @holes][$k mod @holes[0]] = ''; alike(rows(table-of(drawn(@holes).join("\n"))), @holes.map(*.List).List) };
law 'also when it is the very first cell',            @tables.grep(*.elems > 1).head(20).List, -> $t { my @holes = $t.map(*.Array); @holes[0][0] = ''; alike(rows(table-of(drawn(@holes).join("\n"))), @holes.map(*.List).List) };
law 'every row has as many cells as every other',   @tables, -> $t { my @cut = $t.map({ .head(2 + rnd(3)).List }); my $p = table-of(@cut.map(*.join(' | ')).join("\n"));
    equal($p.contents.map(*.elems).unique.elems, 1) && equal($p.contents[0].elems, @cut.map(*.elems).max) };

# What is data and what is not.
law 'an escaped separator is part of the cell',     pairs-of(@tables, ('|', '+'), :n(60)), -> $t, $c { my @with = $t.map(*.Array); @with[0][0] = $c; my @source = @with.map(*.Array); @source[0][0] = "\\$c";
    alike(rows(table-of(drawn(@source).join("\n"))), @with.map(*.List).List) };
law 'a Z<> comment on a row is dropped',            @tables.head(40), -> $t { alike(rows(table-of(drawn(@$t).map({ "$_   Z<a comment>" }).join("\n"))), $t.List) };
law 'a cell may start with -, _ or = (but = at the start of a line is a directive)', pairs-of(@tables, ('-', '_', '='), :n(40)), -> $t, $c { my @with = $t.map(*.Array); my $i = $c eq '=' ?? 1 !! 0; @with[0][$i] = $c ~ @with[0][$i]; alike(rows(table-of(drawn(@with).join("\n"))), @with.map(*.List).List) };
law 'the caption and the other options are in the config', pairs-of(@tables, (1 .. 40), :n(40)), -> $t, $n { my $c = cell-text($n);
    my $p = pod-of("=begin table :caption<$c> :bar($n)\n=            :baz(2.5)\n{drawn(@$t).join("\n")}\n=end table\n")[0];
    ('caption' => same-str($p.caption, $c), 'config' => same-str($p.config<caption>, $c), 'bar' => equal($p.config<bar>, $n), 'baz' => equal($p.config<baz>, 2.5), 'rows' => alike(rows($p), $t.List)) };
sub cell-text($n) { <a table of things and words>.head(1 + $n mod 6).join('-') ~ $n }
law 'a table of one column has one cell in a row',  (1 .. 8).list, -> $n { my @w = (^$n).map({ "w$_" }); alike(rows(table-of(@w.join("\n"))), @w.map({ ($_,) }).List) };

law 'an empty table is an error',                   ("=begin table\n=end table\n", "=table\n", "=for table\n"), -> $t { throws-a({ EVAL "\n$t" }) };
law 'two rules with nothing between them are an error', @tables.grep(*.elems > 1).head(20).List, -> $t { my @l = drawn(@$t); my $r = rule(@$t, '=', '=');
    throws-a({ EVAL "\n=begin table\n{(@l[0], $r, $r, |@l.skip).join("\n")}\n=end table\n" }) };
law 'visible separators in one row and spaces in another are an error', @tables.grep(*.elems > 1).head(20).List, -> $t {
    throws-a({ EVAL "\n=begin table\n{drawn(@$t)[0]}\n{drawn(@$t, '    ')[1]}\n=end table\n" }) };

table 'layout', ("a | b\n---\nc | d", "a | b\n===|===\nc | d\n===|===\ne | f", "| a | b |\n| c | d |", "a | b |\nc | d |", "a || b", "a | b\n\nc | d", "a  b\n\nc  d", "a\n-\nb", "a | b\n---+---\nc | d\n---+---",
    "| a |", "a b  c\nd  e f", "  a\nb   c", "a | b\n  | c", "+---+\n| a |\n+---+", "a \\| b | c", "B<a> | C<b|c>", "a|b", "a +b", "a + b | c"), -> $t { my $p = table-of($t); $p.headers.raku ~ ' ' ~ $p.contents.raku };

done-laws;
