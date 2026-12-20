# Laws behind roast/S02-literals/listquote.t and listquote-whitespace.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

my @words = words-domain(:n(60));
my @lists = lists-of(@words, :n(100), :max(6)).grep(*.elems >= 2).list;
my @gaps  = ' ', '  ', "\t", "\n", "\r\n", " \t ", "\n\n", "   \n   ", "\r";
my @list-gap = pairs-of(@lists, @gaps, :n(250));

law 'any run of spaces, tabs and line ends separates the words', @list-gap, -> $w, $g { alike(EVAL('<' ~ $w.join($g) ~ '>'), $w.List) };
law 'white space at the two ends is ignored',                    @list-gap, -> $w, $g { alike(EVAL('<' ~ $g ~ $w.join(' ') ~ $g ~ '>'), $w.List) };
law 'the result is a List of Str with as many elements as words', @lists, -> $w { my $l := EVAL("<$w.join(' ')>");
    ('List' => $l.WHAT === List, 'elems' => equal($l.elems, $w.elems), 'Str' => so $l.all ~~ Str) };
# \q, \qq, \qx, \qw ... begin a quote inside this one (\qq[...]), so a backslash before a word that is such a name is written twice.
sub slash($w) { $w ~~ /^ q q? [ ww? | x ]? $/ ?? '\\\\' !! '\\' }
law 'characters that are not white space do not separate', (|((['a', 'qx'], '\\'),), |pairs-of(@lists, (',', '/', '\\', ';', "\xA0", '.', '|', '-', '=', '"', "'", "\x[2060]", '_'), :n(250))).List, -> $w, $sep {
    str-is(EVAL('<' ~ ($sep eq '\\' ?? $w[0] ~ $w.skip.map({ slash($_) ~ $_ }).join !! $w.join($sep)) ~ '>'), $w.join($sep)) };
law 'a no-break space is part of a word',  @lists, -> $w { alike(EVAL('<' ~ $w.join("\xA0") ~ ' x>'), ($w.join("\xA0"), 'x')) };
law 'one word is a Str; none is the empty List', @words, -> $w {
    ('one' => str-is(EVAL("< $w >"), $w), 'none' => alike(EVAL('< >'), ()), '<> is an error' => !(try EVAL('<>')).defined) };

# ---- a list quote is a term ----
law 'subscripts and methods apply directly',  @lists, -> $w { my $t = $w.join(' '); my $i = $w.end;
    ('[0]' => str-is(EVAL("<$t>[0]"), $w[0]), '[*-1]' => str-is(EVAL("<$t>[*-1]"), $w[$i]), '.[i]' => str-is(EVAL("<$t>.[$i]"), $w[$i]),
     'elems' => same(EVAL("<$t>.elems"), $w.elems), 'join' => str-is(EVAL("<$t>.join('-')"), $w.join('-')), 'reverse' => alike(EVAL("<$t>.reverse.List"), $w.reverse.List)) };
law 'prefix operators apply to the whole list', @lists, -> $w { my $t = $w.join(' ');
    ('~' => str-is(EVAL("~<$t>"), $w.join(' ')), '+' => same(EVAL("+<$t>"), $w.elems), '?' => same(EVAL("?<$t>"), True), '~()' => str-is(EVAL("~(<$t>)"), $w.join(' '))) };
law 'two list quotes with a comma are two lists', pairs-of(@lists, @lists, :n(100)), -> $a, $b {
    my $l := EVAL("(<$a.join(' ')>, <$b.join(' ')>)");
    ('elems' => equal($l.elems, 2), 'first' => alike($l[0], $a.List), 'flat' => alike($l.flat.List, (|$a, |$b))) };
law 'a list quote assigns to an array and to a list of scalars', @lists, -> $w { my $t = $w.join(' ');
    ('array' => alike(EVAL("my \@a = <$t>; \@a"), [|$w]), 'scalars' => str-is(EVAL("my (\$p, \$q) = <$t>; \$p ~ '|' ~ \$q"), "$w[0]|$w[1]")) };
law 'a list quote is immutable',              @lists, -> $w { !(try { EVAL("my \$l := <$w.join(' ')>; \$l[0] = 'z'; 1") }).defined };
law 'a for loop walks the words in order',    @lists, -> $w { str-is(EVAL("my \$s = ''; \$s ~= \"[\$_]\" for <$w.join(' ')>; \$s"), $w.map({ "[$_]" }).join) };

# ---- as a subscript ----
law '%h<a> is %h{"a"} and %h<a b> is the slice', @lists, -> $w { my %h = $w.kv.map(-> $i, $k { $k => $i }); my $t = $w.join(' ');
    ('one' => same(EVAL("\%h<$w[0]>"), %h{$w[0]}), 'slice' => alike(EVAL("\%h<$t>"), %h{|$w}), ':exists' => same(EVAL("\%h<$w[0]>:exists"), True),
     'absent' => same(EVAL("\%h<zzzzzzzzzz>:exists"), False)) };
law 'a pair value :k<a b> is the list quote', @lists, -> $w { my $t = $w.join(' ');
    alike(EVAL(":k<$t>"), 'k' => $w.List) && alike(EVAL(":k<$w[0]>"), 'k' => $w[0]) };

# ---- backslashes and the delimiter ----
law 'a backslash is kept except before \\ or the delimiter', ('q', 'qx', |@words).List, -> $w {
    ('kept' => str-is(EVAL("<a{slash($w)}$w>"), "a\\$w"), 'doubled' => str-is(EVAL("<a\\\\$w>"), "a\\$w"), 'delimiter' => str-is(EVAL("<a\\>$w>"), "a>$w")) };
law 'balanced angle brackets nest',           @words, -> $w { str-is(EVAL("<a<$w>b>"), "a<$w>b") && alike(EVAL("<a <$w> b>"), ('a', "<$w>", 'b')) };
law '# does not start a comment in a list quote', @lists, -> $w { alike(EVAL("<$w.join(' #')>"), ($w[0], |$w[1..*].map({ "#$_" })).List) };

table 'list-quotes', ('<a b c>', '< a >', '<a>', '<>', '<a,b>', '<a b>.WHAT', '<1 2>', '<1 2>.map(*.WHAT)', '<a b>[2]', '<a b>[*-3]', '<a b>.elems', '+<a b c>', '<a b> eqv <a b>', '<a b> === <a b>',
    '<a b>.raku', '<a>.raku', '< a b >.Str', '<a b>.gist', '(<a b>,<c d>).raku', '<a b c>[1,2]', '<a b c>[^2]', '<<a b>>', '«a»', '<a b>.Array.raku', '<a b>.item.raku', '<a "b c">', '«a "b c"»'),
    -> $s { EVAL $s };

done-laws;
