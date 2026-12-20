# Laws behind roast/S02-literals/*.t: short programs, each with the value it has. Here stand the values that Roast itself names,
# beside the laws of the other files, which try the same rules on generated ones.
# Not covered: format.t (the Format class is of 6.e).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The program gives this value, of this type.
sub gives($src, $want) { my $got = EVAL $src; $got = $got.List if $got ~~ Seq; alike($got, $want) }
sub cases(*@c) { @c.map({ (.key, .value) }).List }

# ---- pairs ----
law 'pairs in all their spellings', cases(
    ｢(:a)｣ => (a => True), ｢(:!a)｣ => (a => False), ｢(:a(0))｣ => (a => 0), ｢(:a<foo>)｣ => (a => 'foo'), ｢(:a<foo bar>)｣ => (a => ('foo', 'bar')), ｢(:a[16,42])｣ => (a => [16, 42]), ｢(:a{ 42 + 24 })<a>()｣ => 66,
    ｢my $a = "abcd"; my @a = <efg hij>; my %a = klm => "nop"; (:$a, :@a, :%a)｣ => ((a => 'abcd'), (a => ['efg', 'hij']), (a => { klm => 'nop' })), ｢my &a = -> { "qrst" }; my $p = (:&a); ($p.key, $p.value === &a, $p.value.())｣ => ('a', True, 'qrst'),
    ｢(:42nd)｣ => (nd => 42), ｢(:99999999999999999999999dd)｣ => (dd => 99999999999999999999999), ｢sub foo(:$a, :$b, :$c) { ?($a && $b && $c) }; (foo(:a :b :c), foo(:a:b:c), foo(:a :b :!c))｣ => (True, True, False),
    ｢my $p = :a[1, 2, 3]; ($p.key, $p.value.join('|'))｣ => ('a', '1|2|3'), ｢my $p = :a{b => 'c'}; ($p.key, $p.value.keys.List, $p.value.values.List)｣ => ('a', ('b',), ('c',)), ｢(a => 3).elems｣ => 1,
    ｢sub f1n (:$a) { $a.WHAT.gist }; (f1n(a => 42), f1n(:a(42)), f1n(:a), f1n(:!a), f1n(:a[1, 2, 3]), f1n(:a{b => 3}))｣ => ('(Int)', '(Int)', '(Bool)', '(Bool)', '(Array)', '(Hash)'),
    ｢sub f1p ($a) { $a.WHAT.gist }; my $pair = (a => 42); (f1p("a" => 42), f1p(("a") => 42), f1p((a => 42)), f1p(("a" => 42)), f1p((:a(42)),  ), f1p((:a),      ), f1p((:!a),     ), f1p($pair))｣ => ('(Pair)' xx 8).List,
    ｢sub f2 (:$a!) { $a.WHAT.gist }; (f2(a => 42), f2(:a(42)), f2(:a))｣ => ('(Int)', '(Int)', '(Bool)'), ｢my $t = 1 => 1; my $f = 1 => 0; (?$t, ?$f, ($t ?? 1 !! 0), ($f ?? 1 !! 0))｣ => (True, True, 1, 1), ｢~(:foo<1 2 3>)｣ => "foo\t1 2 3"), -> $src, $want { gives($src, $want) };
law 'pairs side by side assigned to an array without commas are its elements', (｢my @a = :a:!b:42c; @a｣, ｢my @a = :a :!b :42c; @a｣), -> $src { gives($src, [a => True, b => False, c => 42]) };

# ---- an array or a hash as one item ----
law 'an array or a hash in a scalar, an element or a pair is one item', cases(
    ｢my @array = <a b c>; my $ref = @array; (~$ref, +$ref)｣ => ('a b c', 3), ｢my %hash = (a => 1, b => 2, c => 3); my $ref = %hash; (~$ref.values.sort, +$ref.values)｣ => ('1 2 3', 3),
    ｢my @array = <a b c>; my @other; @other[1] = @array; (@other[1].join(" "), +@other, +@other[1])｣ => ('a b c', 2, 3), ｢my %hash = (a => 1, b => 2, c => 3); my @other; @other[1] = %hash; (+@other, +@other[1])｣ => (2, 3),
    ｢my @array = <a b c>; my %other; %other<a> = @array; (+%other, +%other<a>)｣ => (1, 3), ｢my %hash = (a => 1, b => 2, c => 3); my %other; %other<a> = %hash; (+%other, +%other<a>)｣ => (1, 3),
    ｢my @array = <a b c>; my ($p, $q) = (key => @array), (:key(@array)); (~$p.value, +$p.value, ~$q.value, +$q.value)｣ => ('a b c', 3, 'a b c', 3),
    ｢my %hash = (a => 1, b => 2, c => 3); my ($p, $q) = (key => %hash), (:key(%hash)); (~$p.value.values.sort, +$p.value.values, ~$q.value.values.sort, +$q.value.values)｣ => ('1 2 3', 3, '1 2 3', 3),
    ｢my ($p, $q, $r) = (key => [<a b c>]), (:key([<a b c>])), ([<a b c>] => "value"); (~$p.value, +$p.value, ~$q.value, +$q.value, ~$r.key, +$r.key)｣ => ('a b c', 3, 'a b c', 3, 'a b c', 3),
    ｢my %h = ( 'a' => 1, 'b' => 2 ); my $h_ref = %h; $h_ref.{"a"}｣ => 1, ｢my $a = (\my %h)<a>; $a.defined｣ => False), -> $src, $want { gives($src, $want) };

# ---- characters ----
law 'characters by name and by number', cases(
    ｢("\c[LEFT CORNER BRACKET]", "\c[RIGHT WHITE CORNER BRACKET]", "\c[FULLWIDTH RIGHT PARENTHESIS]", "\c[LEFT DOUBLE ANGLE BRACKET]")｣ => ('「', '』', '）', '《'), ｢"\c[LATIN CAPITAL LETTER A, LATIN CAPITAL LETTER B]"｣ => 'AB',
    ｢"\c[LATIN CAPITAL LETTER A, COMBINING GRAVE ACCENT]"｣ => chrs(0x41, 0x300), ｢("\c[LATIN SMALL LETTER A WITH DIAERESIS,COMBINING CEDILLA]" ~~ /\w/).Bool｣ => True, ｢("\x20", "\xa0", "\x[20]", "\x[a0]", "\x[263a]", "\x[6211]")｣ => (' ', chr(160), ' ', chr(160), '☺', '我'),
    ｢("\x[41,42,43]", "\x[4f60,597d]", "\x41,42,43")｣ => ('ABC', '你好', 'A,42,43'), ｢("\o40", "\o240", "\o[40]", "\o[240]", "\o[23072]", "\o[61021]")｣ => (' ', chr(160), ' ', chr(160), '☺', '我'), ｢("\o[101,102,103]", "\o[47540,54575]", "\o101,102,103")｣ => ('ABC', '你好', 'A,102,103'),
    ｢("\c32", "\c160", "\c[32]", "\c[160]", "\c[9786]", "\c[25105]")｣ => (' ', chr(160), ' ', chr(160), '☺', '我'), ｢("\c[65,66,67]", "\c[20320,22909]", "\c65,66,67")｣ => ('ABC', '你好', 'A,66,67'), ｢("\040", "\08", "\0fff")｣ => (chr(0) ~ '40', chr(0) ~ '8', chr(0) ~ 'fff'),
    ｢("\x61", "\xE6", "\x5583", "\x28B81")｣ => ('a', 'æ', '喃', '𨮁'), ｢("\c97", "\c102oo", "\c123", "\c[12]3", "\c[13,10]", "\x41", "\o101")｣ => ('a', 'foo', chr(123), chr(12) ~ '3', chrs(13, 10), 'A', 'A'),
    ｢("x  \x[41,42,43]  x", "x  \x[41,42,00043]  x", "x  \c[65,66,67]  x", "x  \c[65,66,000067]  x")｣ => ('x  ABC  x' xx 4).List, ｢ord("\a")｣ => 7), -> $src, $want { gives($src, $want) };

# ---- strings with values in them ----
law 'variables, calls and blocks in strings', cases(
    ｢my @array = <a b c d>; (~@array, "@array[]", "@array")｣ => ('a b c d', 'a b c d', '@' ~ 'array'), ｢my $x = 'A'; ("\$x is $x", "ord of \$x is $x.ord()", "ord of \$x is $x.ord.fmt('%d')", "\$x is {$x}", "ord of \$x is {$x.ord()}", "hex {$x.ord().fmt('%x')}")｣ => ('$x is A', 'ord of $x is 65', 'ord of $x is 65', '$x is A', 'ord of $x is 65', 'hex 41'),
    "my \$x = 'A'; my \$y; my \$z; \n \$y = \"ord of \\\$x is \{\$x.ord().fmt('%x')}\";\n  \$z = 1;\n (\$y, \$z)" => ('ord of $x is 41', 1), ｢my %hash = (a => 1, b => 2); ("%hash<a>", "<%hash<a>>", "%hash{'b'}")｣ => ('1', '<1>', '2'), ｢my $hash = { a => 1, b => 2 }; ("$hash<a>", "<$hash<a>>")｣ => ('1', '<1>'),
    ｢my %hash = b => 2; ("%hash{}", "%hash")｣ => ("b\t2", '%' ~ 'hash'), ｢my $world = "World"; my @list = (1,2); my %hash = (1=>2); ("Hello $world", "@list[]\ 3 4", "@list 3 4", "%hash{}", "%hash")｣ => ('Hello World', '1 2 3 4', '@' ~ 'list 3 4', "1\t2", '%' ~ 'hash'),
    ｢sub func { return "func-y town" }; sub func_w_args($x,$y) { return "[$x][$y]" }; ("Wont you take me to &func()", "&func() is where I live", "&func_w_args("foo","bar"))")｣ => ('Wont you take me to func-y town', 'func-y town is where I live', '[foo][bar])'),
    ｢my $number = 1; ("2 + 2 = { 2+2 }", "$number {$number}", "$number {my $number=2}", "$number {my $number=2} $number")｣ => ('2 + 2 = 4', '1 1', '1 2', '1 2 1'), ｢sub t($p) { t $p-1 if $p-1 > 0; return "{$p}" }; t(3)｣ => '3',
    ｢my $world = "World"; ("$world.", "$world!", "$world.chars()", "$world.chars", "$world.flip.chars()", "$world.substr(0,1)", "Hello $world!")｣ => ('World.', 'World!', '5', 'World.chars', '5', 'W', 'Hello World!'),
    ｢my $world = "World"; ('Hello $world', '2 + 2 = { 2+2 }', '$world @list[] %hash{} &func()')｣ => ('Hello $' ~ 'world', '2 + 2 = {' ~ ' 2+2 }', '$' ~ 'world @' ~ 'list[] %' ~ 'hash{} &' ~ 'func()'), ｢my @list = (1,2); sub list_count (*@args) { +@args }; list_count("@list[]")｣ => 1,
    ｢(Q"abc\\d\\'\/", q"abc\\d\"\'\/", qq"abc\\d\"\'\/")｣ => ('abc' ~ '\\' x 2 ~ 'd' ~ '\\' x 2 ~ "'" ~ '\\' ~ '/', 'abc' ~ '\\' ~ 'd"' ~ '\\' ~ "'" ~ '\\' ~ '/', 'abc' ~ '\\' ~ "d\"'/"),
    ｢my $world = "World"; my @list = (1,2); my %hash = (1=>2); (qa"$world @list[] %hash{}", qb"$world \\\"\n\t")｣ => ('$' ~ 'world 1 2 %' ~ 'hash{}', '$' ~ 'world ' ~ '\\' ~ "\"\n\t"), ｢my $y = "foo$(my $x = 42)bar"; ($y, $x)｣ => ('foo42bar', 42),
    ｢("{\01;42}", "{;\01;42}", "{;;;;;;\01;42}", "{\1;42}", "{;\1;42}", "{;;;;;;\1;42}")｣ => ('42' xx 6).List, ｢my $a = 3; ("$a", "{3}")｣ => ('3', '3'), ｢('something'.new, +''.new)｣ => ('', 0),
    ｢my $foo = "FOO"; my $a = 42; ("$foo >>", "$foo>>", "$a [<file>]", "$a >> ")｣ => ('FOO >>', 'FOO>>', '42 [<file>]', '42 >> ')), -> $src, $want { gives($src, $want) };

# ---- quotes ----
law 'what a quote makes of brackets, backslashes and variables', cases(
    ｢(q{ foo bar }, q{ { foo } }, q{{ab}}, q{{ fo} }}, q{{ {{ } }} }})｣ => (' foo bar ', ' { foo } ', 'ab', ' fo} ', ' {{ } }} '), ｢(q{\n}, q{$x}, Q{\n}, Q{$x}, Q {\\}, Q{\\}.chars, q{\n}.chars)｣ => ('\\n', '$x', '\\n', '$x', '\\\\', 2, 2),
    ｢my @q = (q/$foo $bar/); my @r = '$foo $bar'; my @s = (Q:q/$foo $bar/); (+@q, @q[0], +@r, @r[0], +@s, @s[0])｣ => (1, '$foo $bar', 1, '$foo $bar', 1, '$foo $bar'),
    ｢my @q = (q (($foo $bar))); my @r = (q ( ($foo $bar))); (+@q, @q[0], +@r, @r[0])｣ => (1, '$foo $bar', 1, ' ($foo $bar)'), ｢my @q = (q[ [$foo $bar]]); my @r = (q[[$foo $bar]]); (+@q, @q[0], +@r, @r[0])｣ => (1, ' [$foo $bar]', 1, '$foo $bar'),
    ｢my ($foo, $bar) = <FOO BAR>; my @q = qq/$foo $bar/; my @r = "$foo $bar"; my @s = Q:qq/$foo $bar/; (+@q, @q[0], +@r, @r[0], +@s, @s[0])｣ => (1, 'FOO BAR', 1, 'FOO BAR', 1, 'FOO BAR'), ｢my @q; sub q { @_ }; @q = q(3,4); @q.elems｣ => 2, "(q\0foo bar\0)" => 'foo bar',
    ｢my @q = (Q/foo\\bar$foo/); (+@q, @q[0], Q /$s1, world/, Q /$s2, 世界/)｣ => (1, 'foo' ~ '\\' x 2 ~ 'bar$foo', '$s1, world', '$s2, 世界'), ｢(q<<hi>>, q<< <<woot>> >>, q< \> >, q< \< >)｣ => ('hi', ' <<woot>> ', ' > ', ' < '), ｢(q:b /\n\n\n/, q:b'\n\n', Q:b{a\nb})｣ => ("\n\n\n", "\n\n", "a\nb"),
    ｢('test\\', 'a\\b\''.chars)｣ => ('test' ~ '\\', 4), ｢(Q:b[\$foo], Q:b[\@foo], Q:b[\%foo], Q:b[\&foo()], Q:b[\{meow}], Q:b♥\♥♥, Q:b[\]], Q:b[\|])｣ => ('$foo', '@foo', '%foo', '&foo()', '{meow}', '♥', ']', '|'), ｢｢this is a string\n｣｣ => 'this is a string' ~ '\\n', ｢(‘"Beth's Cafe"’, “"Beth's Cafe"”)｣ => ("\"Beth's Cafe\"" xx 2).List,
    ｢my %t = (a => "perl", b => "rocks"); q:h /%t<>/｣ => "a\tperl\nb\trocks", ｢my sub f { "hello" }; sub f_utf8 { "你好" }; (q:f /&f(), world/, q:f /&f_utf8(), 世界/, q:c /{f}, world/)｣ => ('hello, world', '你好, 世界', 'hello, world'),
    ｢my @t = qw/a b c/; my $s = "someone is laughing"; my $t = "有人在笑"; (q:a /@t[]/, q:s /$s/, q:s /$t/)｣ => ('a b c', 'someone is laughing', '有人在笑'), ｢my @list = 'a'..'c'; (@list[ q（2） ], @list[ q《0》], @list[q〈1〉])｣ => ('c', 'a', 'b')), -> $src, $want { gives($src, $want) };
law 'a regex standing as a statement of its own matches against $_', cases(｢sub f { $_ = 'abc'; /a./; ~$/ }; f()｣ => 'ab', ｢sub f { $_ = 'abc'; rx/b./; ~$/ }; f()｣ => 'bc', ｢$_ = 'abc'; /a./; ~$/｣ => 'ab', ｢$_ = 'abc'; rx/b./; ~$/｣ => 'bc'), -> $src, $want { gives($src, $want) };
law 'words in quotes', cases(
    ｢my @q = (qw/$foo $bar/); my @r = <$foo $bar>; my @s = < $foo $bar >; my @t = (q:w/$foo $bar/); (@q, @r, @s, @t).map(*.List).List｣ => (('$foo', '$bar') xx 4).List, ｢my ($foo, $bar) = <FOO BAR>; my @q1 = qq:w/$foo "gorch $bar"/; my @q2 = qq:words/$foo "gorch $bar"/; (@q1.List, @q2.List)｣ => (('FOO', '"gorch', 'BAR"') xx 2).List,
    ｢my ($foo, $bar) = <FOO BAR>; my @q1 = qq:ww/$foo "gorch $bar"/; my @q2 = «$foo "gorch $bar"»; my @q3 = <<$foo "gorch $bar">>; my @q4 = qq:quotewords/$foo "gorch $bar"/; (@q1.List, @q2.List, @q3.List, @q4.List)｣ => (('FOO', 'gorch BAR') xx 4).List,
    ｢my $w = 'two words'; («a $w z».elems, <<a $w z>>.elems)｣ => (4, 4), ｢my ($x, $y) = <a b>; («$x $y» eq <a b>, «$x $y»)｣ => (True, ('a', 'b')), ｢my ($foo, $bar, $gorch) = 'FOO', 'BAR', 'foo bar'; my @q1 = «$foo $gorch $bar»; my @q2 = «$foo "$gorch" '$bar'»; (@q1.List, @q2.List)｣ => (('FOO', 'foo', 'bar', 'BAR'), ('FOO', 'foo bar', '$bar')),
    ｢my ($foo, $bar, $gorch) = 'FOO', 'BAR', 'foo bar'; my @q := «a b c "$foo" f g $gorch m n '$bar' x y z»; (+@q, @q.List)｣ => (14, ('a', 'b', 'c', 'FOO', 'f', 'g', 'foo', 'bar', 'm', 'n', '$bar', 'x', 'y', 'z')),
    ｢my ($alpha, $beta) = <foo bar>; (qw[a b], qqww[$alpha $beta], qq[$alpha $beta])｣ => (('a', 'b'), ('foo', 'bar'), 'foo bar'), ｢my $a = 42; (<<$a b c>>.WHAT.gist, qqww{$a b c}.WHAT.gist, qqw{$a b c}.WHAT.gist)｣ => ('(List)', '(List)', '(List)'), ｢<<<\>'n'>>.join('|')｣ => '<>|n',
    ｢my $x = '5 6'; (« $x », << $x >>, qqww:v{ $x })｣ => ((IntStr.new(5, '5'), IntStr.new(6, '6')) xx 3).List, ｢my $x = '5 6'; (« "$x" », << "$x" >>)｣ => ('5 6', '5 6'), ｢(join('a', <x y z>), <a b c>.WHAT.gist)｣ => ('xayaz', '(List)'), ｢({:a<d>, :b(2)}<a b c>)｣ => ('d', 2, Any),
    ｢?((1 | 3) < 3)｣ => True, ｢~<foo 3 4.5 5.60 1.2e1 -2+3i>.Array｣ => 'foo 3 4.5 5.60 1.2e1 -2+3i', ｢my @a = <foo 3 4.5 5.60 1.2e1 -2+3i>; (@a[0] ~~ Str, @a[1] ~~ Int, @a[2] ~~ Rat, @a[4] ~~ Num, @a[5] ~~ Complex, @a[1, 2, 3, 4, 5].map({ .WHAT.^name }).List)｣ => (True, True, True, True, True, <IntStr RatStr RatStr NumStr ComplexStr>),
    ｢sub f($x) { $x[0] }; f(my @x = (1, 2, 3))｣ => 1, "< foo\n\t    >" => 'foo', ｢(< >.WHAT.gist, < >.elems)｣ => ('(List)', 0), ｢my @old = 5, 8, 12; my @n1 = 17, 15, 14; my @n2 = 15, 7, 20; all(@n2) < any(@old); ?(all(@n1) > all(@old))｣ => True), -> $src, $want { gives($src, $want) };
my @list = <a b c d>;
law 'each white space character separates the words of < >, any other is part of them', ((("\t", "\r", "\n", ' ') X True), ((',', '/', '\\', ';', "\xa0") X False)).map(*.Slip).map(*.List).List, -> $sep, $splits {
    $splits ?? alike(EVAL("<$sep" ~ @list.join("$sep$sep") ~ "$sep>").List, @list.List) !! alike(EVAL('<' ~ @list.join($sep) ~ '>'), @list.join($sep)) };
my @ps-pe = '()<>[]{}«»༺༻༼༽᚛᚜⁅⁆⁽⁾₍₎〈〉❨❩❪❫❬❭❮❯❰❱❲❳❴❵⟅⟆⟦⟧⟨⟩⟪⟫⦃⦄⦅⦆⦇⦈⦉⦊⦋⦌⦍⦐⦏⦎⦑⦒⦓⦔⦕⦖⦗⦘⧘⧙⧚⧛⧼⧽〈〉《》「」『』【】〔〕〖〗〘〙〚〛〝〞︗︘︵︶︷︸︹︺︻︼︽︾︿﹀﹁﹂﹃﹄﹇﹈﹙﹚﹛﹜﹝﹞（）［］｛｝｟｠｢｣⸨⸩'.comb(2).grep({ $_ ne '()' }).List;
law 'q with a pair of brackets right after it, no space between', @ps-pe, -> $b { my ($o, $c) = $b.comb; alike(EVAL("(q{$o}abc$c, q{$o}blah blah blah$c, q{$o}a{$o}b{$c}$c)"), ('abc', 'blah blah blah', "a{$o}b$c")) };

# ---- heredocs ----
my $decl = ｢my $foo = 'FOO'; my $bar = 'BAR'; my $multiline = "Hello\nWorld"; my $spaced = "Hello\n    World"; my $one = 'foo'; ｣;
law 'heredocs: the programs of heredocs.t and quoting.t, each one Str', cases(
    "qq:to/FOO/;\nblah\n\$bar\nblah\n\$foo\nFOO\n" => "blah\nBAR\nblah\nFOO\n", "qq:to/FOO/;\n        blah\n        \$bar\n        blah\n        \$foo\n        FOO\n" => "blah\nBAR\nblah\nFOO\n", "q:to/FOO/;\n        blah blah\n        \$foo\n        FOO\n" => "blah blah\n\$foo\n",
    "q:heredoc/FOO/\nyoink\\n\nsplort\\\\n\nFOO\n;" => "yoink\\n\nsplort\\n\n", "qq:to/END/;\n        first line\n        \$multiline\n        another line\n        END\n" => "first line\nHello\nWorld\nanother line\n",
    "qq:to/END/;\n        first line\n        \$spaced\n        another line\n        END\n" => "first line\nHello\n    World\nanother line\n", "qq:to/END/;\n        first line\n        \$spaced        something\n        another line\n        END\n" => "first line\nHello\n    World        something\nanother line\n",
    "qq:to/END/;\n        line one\n\n        line two\n\n        \$one\n        END\n" => "line one\n\nline two\n\nfoo\n", "q:to<END>;\n\n\nsomething\n\n\nEND\n" => "\n\nsomething\n\n\n", "q:to<END>;\nEND\n" => '', "q:to<END>;\n\nEND\n" => "\n", "q:to<END>;\n\n\nEND\n" => "\n\n",
    "q:to /STREAM/;\nHello, World\nSTREAM\n" => "Hello, World\n", "q:to /结束/;\nHello, World\n结束\n" => "Hello, World\n"), -> $src, $want { my @q = EVAL("{$decl}my \@q = $src\n@" ~ "q"); ('one' => equal(+@q, 1), 'text' => alike(@q[0], $want)) };
law 'three heredocs with one terminator on a line, and one as an argument', cases(
    "my (\$a, \$b, \$c) = q:to/END/, q:to/END/, q:to/END/;\n    a\n    END\n    b\n    END\n    c\n    END\n(\$a, \$b, \$c)" => ("a\n", "b\n", "c\n"), "sub f(\$s) \{ \$s }; my \$a = 'foo'; my \$b = f(qq:to/END/);\n        \$a\n        END\n\$b" => "foo\n"), -> $src, $want { gives($src, $want) };

# ---- numbers ----
law 'number literals', cases(
    ｢(1.WHAT.^name, <1/2>, <1/2>.WHAT.^name, <-1/3>.WHAT.^name, <-1/3> * -3)｣ => ('Int', 0.5, 'Rat', 'Rat', 1.0), 
    ｢(<1+1i>, <+2+2i>, <-3+3i>, <+4-4i>, <-5-5i>, <3+2i>, <+3+2i>, <-3+2i>, <+3-2i>, <-3-2i>)｣ => (1+1i, 2+2i, -3+3i, 4-4i, -5-5i, 3+2i, 3+2i, -3+2i, 3-2i, -3-2i), ｢(<3.1+2.9i>, <+3.2+2.8i>, <-3.3+2.7i>, <+3.4-2.6i>, <-3.5-2.5i>)｣ => ((3.1, 2.9), (3.2, 2.8), (-3.3, 2.7), (3.4, -2.6), (-3.5, -2.5)).map({ Complex.new(|$_) }).List,
    ｢3.14159265358979323846264338327950288419716939937510e0｣ => 3.141592653589793e0, ｢(۵۵, ⅷ , ⅔, 𒑡  × 𒑒, ∞)｣ => (55, 8, 2/3, 2/3, Inf), ｢(1_0, 3.1_41, 10_0.8, 2.1_23, 0xdead_beef, 0b1101_1110_1010_1101_1011_1110_1110_1111, 2e0_1)｣ => (10, 3.141, 100.8, 2.123, 3735928559, 3735928559, 20e0),
    ｢(0xffffffff, 42, 0d42, 0d2, 0d3)｣ => (4294967295, 42, 42, 2, 3), ｢(:10('01110'), :10('0b1110'), :10(':2<1110>'), :10('0x20'), :10(':16<20>'), :10('0o377'), :10(':8<377>'), :10('0d37'), :10(':10<37>'))｣ => (1110, 14, 14, 32, 32, 255, 255, 37, 37),
    ｢(:16('0b1110'), :16('0d37'), :16('0d10'), :16('0fff'), :16('0x20'), :16('0o377'), :16(':8<377>'), :16(':2<1110>'), :16(':10<37>'))｣ => (0xB1110, 0xD37, 0xD10, 0xFFF, 32, 255, 255, 14, 37), ｢(:8('0b1110'), :8(':2<1110>'), :8('0x20'), :8(':16<20>'), :8('0o377'), :8(':8<377>'), :8('0d37'), :8(':10<37>'))｣ => (14, 14, 32, 32, 255, 255, 37, 37),
    ｢(:2('0b1110'), :2('0x20'), :2('0o377'), :2('0d37'))｣ => (14, 32, 255, 37), ｢:16<2_F_A_C_E_D>｣ => 0x2FACED, ｢(:16<dead_beef*16**8>, :16<dead_beef*16**0>)｣ => (3735928559 * 16 ** 8, 3735928559), ｢(:16<dead_beef.face> * 65536, :2<1.1> * 2 ** 10, :2<1.1*2**10>, :2<1.1> * :2<10> ** :2<10>).map({ +$_ == .Int ?? .Int !! $_ }).List｣ => (3735928559 * 65536 + 0xFACE, 1536, 1536, 6),
    ｢(:60[12,34,56], :100[3,'.',14,16], :100[10,10], :100[10,'.',10])｣ => (45296, 3.1416, 1010, 10.1), ｢(:8<177777>, :8<200000>, :8<377>, :8<400>, :8<77>, :2<1010>, :2<11111111111111111111111111111111>, :16<FF>, :10<42>)｣ => (65535, 65536, 255, 256, 63, 10, 4294967295, 255, 42), ｢'abcd'.substr(2e0)｣ => 'cd'), -> $src, $want { gives($src, $want) };
law 'a fraction of two radix literals', cases(｢<:13<01>/:13<07>>｣ => 1/7, ｢<:12<1a>/:12<7b>>｣ => 22/95), -> $src, $want { my $v = EVAL $src; $v ~~ Rat && $v == $want };
law 'a negative exponent in a radix literal', cases(｢:16<dead_beef*16**-1> * 16｣ => 3735928559, ｢:2<1.1*2**-1> * 4｣ => 3), -> $src, $want { my $v = EVAL $src; $v == $want };
law 'every digit of every radix, in capitals and small, alone and before one or two zeros', (2 .. 36).List, -> $b { my @d = ('0' .. '9', 'A' .. 'Z').flat.head($b);
    ('alone' => alike(EVAL('(' ~ @d.map({ ":$b\<$_>" }).join(', ') ~ ')'), (^$b).List), 'small' => alike(EVAL('(' ~ @d.map({ ":$b\<{.lc}>" }).join(', ') ~ ')'), (^$b).List), 'times N' => alike(EVAL('(' ~ @d.map({ ":$b\<{$_}0>" }).join(', ') ~ ')'), (^$b).map(* * $b).List),
     '100' => alike(EVAL("(:$b\<100>, :$b\<10>, :$b\<11>)"), ($b * $b, $b, $b + 1))) };
# The decimal digits below 0x1000: ten in a row for each script.
my @zeros = 0x30, 0x660, 0x6F0, 0x7C0, 0x966, 0x9E6, 0xA66, 0xAE6, 0xB66, 0xBE6, 0xC66, 0xCE6, 0xD66, 0xDE6, 0xE50, 0xED0, 0xF20;
law 'Numeric and Int of a string in the digits of any one script', @zeros, -> $z { my $s = chrs($z + 1, $z + 2, $z + 3); ('Numeric' => same($s.Numeric, 123), 'Int' => same($s.Int, 123)) };

# ---- allomorphs ----
law 'val of a text that is a number: the type, the number and the text', (('42', 42, IntStr, Int), ('1/5', 0.2, RatStr, Rat), ('6.02e23', 6.02e23, NumStr, Num), ('1+2i', 1+2i, ComplexStr, Complex)).List, -> @t { my ($s, $n, $A, $N) = @t; my $v = val($s);
    ('allomorph' => $v.WHAT === $A, 'number' => $v ~~ $N, 'Str' => $v ~~ Str, '+' => same(+$v, $n), '~' => alike(~$v, $s)) };
law 'val of a word is the word, and ~ of an allomorph a plain Str', (1,), -> $ { alike(val('foo'), 'foo') && alike(~<2>, '2') && (~<2>).WHAT === Str };
law 'qw:v and < >, qqww:v and « » agree, number by number', (1,), -> $ { my $num = "4.5"; my @types = <IntStr RatStr RatStr NumStr ComplexStr Str>;
    ('<>' => alike(<1 2/3 4.5 6e7 8+9i ten>, qw:v[1 2/3 4.5 6e7 8+9i ten]), '«»' => alike(«1 2/3 $num 6e7 8+9i ten», qqww:v[1 2/3 $num 6e7 8+9i ten]), 'the same' => alike(«1 2/3 $num 6e7 8+9i ten».List, <1 2/3 4.5 6e7 8+9i ten>.List), 'types' => <1 2/3 4.5 6e7 8+9i ten>.map(*.^name).List eqv @types.map(~*).List) };
my @ones = <1 1.0 1e0 1+0i>.List; my @twos = <2 2.0 2e0 2+0i>.List;
law 'cmp of allomorphs of any two types goes by the number', (|(@ones X @twos).map({ (|$_, Less) }), |(@twos X @ones).map({ (|$_, More) }), |<1 1.0 1e0 1+0i 1+1i>.map({ ($_, $_, Same) })).List, -> $a, $b, $want { ($a cmp $b) === $want };
law 'allomorphs of different types are not eqv, and of one type they are', (@ones X @ones).map(*.List).List, -> $a, $b { ($a eqv $b) === ($a.^name eq $b.^name) };
law 'so of an allomorph goes by its number, whatever its text', (|(<1>, <-1>, <1e0>, <-1e0>, <1.0>, <-1.0>, <1/0>, <-1/0>, <1+0i >, <1+1i >, <1-1i >, <-1+0i >, <-1+1i >, <-1-1i >, <0+1i >, <0-1i >, IntStr.new(1, ''), NumStr.new(1e0, ''), RatStr.new(1.0, ''), ComplexStr.new(1+1i, '')).map({ ($_, True) }),
    |(<0>, <0e0>, <-0e0>, <0.0>, <0/0>, <0+0i>, <0e0+0e0i>, <-0e0+0e0i>, <-0e0-0e0i>, <0e0-0e0i>, <0+0i >, IntStr.new(0, 'x')).map({ ($_, False) })).List, -> $a, $want { $a.so === $want && ?$a === $want && $a.Bool === $want };
law 'Real of an allomorph', ((<42>, 42), (<42e0>, 42e0), (<42.0>, 42.0)).List, -> $a, $want { same($a.Real, $want) };
sub warned(&code) { my $said = ''; my $v; { $v = code(); CONTROL { when CX::Warn { $said ~= .message; .resume } } }; ($v, $said) }
my class CustomNumeric does Numeric { method new { 42 } }
my class CustomReal does Real { method new { 42 } }
law 'Numeric and Real of a type object say that it is uninitialized, and where it has a new of its own, use it', (|((CustomNumeric, Int, Num, Rat, FatRat, Complex, IntStr, NumStr, RatStr, ComplexStr) X 'Numeric'), |((CustomReal, Int, Num, Rat, FatRat, Complex, IntStr, NumStr, RatStr, ComplexStr) X 'Real')).map(*.List).List, -> $T, $m {
    my ($v, $said) = warned({ $T."$m"() }); ('warning' => $said.contains('uninitialized') && $said.contains('numeric'), 'value' => $T.^name.starts-with('Custom') ?? same($v, 42) !! $v == 0) };
law 'Str(...) of an allomorph is a Str with the same text', (<42>, <4.5>, <1e3>, val('1+2i'), $*USER).List, -> $a { my $s = Str($a); ($s ~~ Str) && $s eq $a.Str && $s.chars == $a.Str.chars };

# ---- calls, versions, classes ----
law 'calls', cases(
    ｢sub foo(*@args, *%named) { (+@args, +%named) }; ((foo 1), foo(1), &foo.(1), &foo\ .(1), (foo :bar), foo(:bar))｣ => ((1, 0), (1, 0), (1, 0), (1, 0), (0, 1), (0, 1)), ｢sub succ($x) { $x + 1 }; succ  (1+2) * 30;｣ => 91, ｢"hello".substr: 1, 2｣ => 'el', ｢class Task { has $.a }; Task.new(a => 3 ).a｣ => 3), -> $src, $want { gives($src, $want) };
law 'versions as text', cases(｢~v1.2.3｣ => '1.2.3', ｢~v1.2.3+｣ => '1.2.3+', ｢~v1.2.3-｣ => '1.2.3-', ｢~v1.*.3｣ => '1.*.3'), -> $src, $want { gives($src, $want) };
my @true = ｢v1.2.3 eqv v1.2.3｣, ｢v1.2 === v1.2｣, ｢v1.2 ~~ v1.2｣, ｢v1.2.0 ~~ v1.2｣, ｢v1.2 ~~ v1.2.0｣, ｢v1.2 ~~ v1.0+｣, ｢v1.2 ~~ v1.2+｣, ｢v1.2 ~~ v1.2-｣, ｢v5 ~~ v1.2+｣, ｢v5 ~~ v5.2-｣, ｢v5.2.3 ~~ v5.2.*｣, ｢v5.2 ~~ v5.2.*｣, ｢v1.2 ~~ v1.3-｣, ｢v1.2.3 ~~ v1｣, ｢(v1.2 cmp v1.2) === Same｣, ｢(v1.2 cmp v3.2) === Less｣, ｢(v1.2 cmp v0.2) === More｣, ｢(v1.2 cmp v1.10) === Less｣,
    ｢v1.2 eqv v1.2.0｣, ｢v1.2.0 eqv v1.2｣, ｢v1.2.0 eqv v1.2.0.0.0.0.0｣;
my @false = ｢v5.2.3 eqv v1.2.3｣, ｢v1.2+ eqv v1.2｣, ｢v1.2- eqv v1.2｣, ｢v1.2 === v1.3｣, ｢v1.2 ~~ v6.2｣, ｢v1.2 ~~ v1.0-｣, ｢v5.2.3 ~~ v5.3.*｣, ｢v1.2 ~~ v1.3+｣, ｢v1.2.3 ~~ v2｣;
law 'versions compared', (|@true.map({ ($_, True) }), |@false.map({ ($_, False) })).List, -> $src, $want { gives("?($src)", $want) };

law 'allomorphs that differ in the number only, or in the text only, are not eqv; the same two parts are', ((IntStr, 42, 72), (RatStr, 42.0, 72.0), (NumStr, 42e0, 72e0), (ComplexStr, 42+0i, 72+0i)).List, -> $T, $n, $m { my $a = $T.new($n, 'x');
    ('number' => ($a eqv $T.new($m, 'x')) === False, 'text' => ($a eqv $T.new($n, 'a')) === False, 'both' => ($a eqv $T.new($m, 'a')) === False, 'neither' => ($a eqv $T.new($n, 'x')) === True) };

done-laws;
