# Laws behind roast/S02-lexical-conventions/comments.t, minimal-whitespace.t, one-pass-parsing.t, pod-in-multi-line-exprs.t,
# sub-block-parsing.t, unicode-whitespace.t, unicode.t and unspace.t: whole programs, each with the value it has, or with the
# error it must be refused with.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The program gives this value, of this type.
sub gives($src, $want) { my $got = EVAL $src; $got = $got.List if $got ~~ Seq; alike($got, $want) }
# Many programs (program => value) in one EVAL, each a block of its own; the first with another value is reported.
sub all-give(@cases) { my @got = EVAL('(' ~ @cases.map({ "(do \{\n{.key}\n})," }).join("\n") ~ ')').map({ $_ ~~ Seq ?? .List !! $_ }); my $i = (^@cases).first({ !(@got[$_] eqv @cases[$_].value) });
    $i.defined ?? Mismatch.new(got => @got[$i], want => @cases[$i].value, how => @cases[$i].key) !! @got == @cases }

# ---- embedded comments ----
my @brackets = ('(', ')'), ('[', ']'), ('{', '}'), ('<', '>'), ('«', '»'), ('「', '」'), ('『', '』'), ('（', '）'), ('《', '》'), ('〈', '〉'), ('᚛', '᚜'), ('⁅', '⁆'), ('⁽', '⁾'), ('❨', '❩'), ('❮', '❯'), ('❰', '❱'), ('❲', '❳'),
    ('⟦', '⟧'), ('⦅', '⦆'), ('⦓', '⦔'), ('⦕', '⦖'), ('【', '】'), ('〝', '〞');
law 'an embedded comment in any pair of brackets, wherever it stands', @brackets, -> $o, $c {
    my $s = "#`$o blah blah $c"; my $t = "#`{$o}注释$c";
    all-give((("($s 1, 2)" => (1, 2)), ("#`$o\n  Multiline\n  comments\n$c 1" => 1), ("my \$var = $s 32; \$var" => 32), ("my \$var = 3 + $s 56; \$var" => 59), ("2 $s * 3" => 6), ("13 $s   +21" => 34),
        ("my \@l = 'a'..'c'; \@l[ {$t}2 ]" => 'c'), ("my \@l = 'a'..'c'; \@l[ 0 $t]" => 'a'), ("my \@l = 'a'..'c'; \@l[{$t}1]" => 'b'), ("my \$var = \\$s 12; \$var" => 12), ("'A'\\$s.lc" => 'a'), ("2 * 3\n $s" => 6))) };
law 'in two or three brackets, with fewer of them inside, and nested', @brackets.grep({ .[0] ne '〝' }).List, -> $o, $c {
    my ($oo, $cc, $ooo, $ccc) = $o x 2, $c x 2, $o x 3, $c x 3;
    all-give((("5 * #`$oo $o $cc 5" => 25), ("6 * #`$oo $c $cc 6" => 36), ("#`$ooo\n  Or this {$o}also$c works...\n$ccc 1" => 1), ("my \$var = \\#`$ooo comment $ccc 12; \$var" => 12), ("-1 #`$ooo\n  Even {$o}this$c $ooo also $ccc works...\n$ccc" => -1),
        ("2 * 3\n #`$ooo\n comment$ccc" => 6), ("'cat', #`$oo\n  unmatched $c and $o $o $o $o   (ignored)\n  Plus a nested $oo ... $cc pair\n$cc 'dog'" => ('cat', 'dog')), ("3, #`$o\n  {$o}Nested$c works also $o$c\n$c 4" => (3, 4)),
        ("3, #`$o\n comment\n #`$o\n  internal comment\n $c\n more\n $c 4" => (3, 4)), ("3, #`$o\n comment\n #`〔\n  internal comment\n 〕\n more\n $c 4" => (3, 4)))) };

# ---- programs and what they give ----
my $tabs = "\t\t\t";
my @gives =
    'a comment of signs' => ("#=======\n#=======\nuse strict; 1", 1),
    'q{ }' => ('my $a; $a = q{ 32 }; $a', ' 32 '),
    '=begin comment before the last statement' => ("my \$var = 1;\n\n=begin comment\n\nThis is a comment without\na \"=cut\".\n\n=end comment\n\n    \"bar\";", 'bar'),
    '=comment in an expression' => ("10 +\n\n=comment TimToady is here!\n\n1;", 11),
    '=comment of two lines in an expression' => ("20 +\n\n=comment TimToady and audreyt\nare both here, yay!\n\n2;", 22),
    'pod in a block' => ("my \$mysub = \{\n\n    1;\n\n=begin pod\n\n=end pod\n\n};\n\$mysub()", 1),
    'pod in a hash' => ("my \$myhash = \{\n\n    'baz' => 3,\n\n=begin pod\n\n=end pod\n\n};\n\$myhash<baz>", 3),
    'pod in a hash, more after it' => ("my \$h = \{\n    'baz' => 3,\n\n=begin pod\n\n=end pod\n\n  'b' => 4 };\n\$h<b>", 4),
    'pod in an array' => ("my \$myarray = [\n\n    4,\n\n=begin pod\n\n=end pod\n\n];\n\$myarray[0]", 4),
    'Thing .new' => ('class Thing1 { method whatever (Int $a) { 3 * $a } }; my \a = Thing1 .new; my \b = Thing1. new; (a.^name, b.whatever(5))', ('Thing1', 15)),
    '$o .method(...)' => ('class Thing2 { method whatever (Int $a) { 3 * $a } }; my $o = Thing2.new; ($o .whatever(5), $o. whatever(5))', (15, 15)),
    '[+] @x' => ('my @rt; [+] @rt', 0),
    'a class of brackets' => ('my regex r { <[ } > ]> }; ("}" ~~ /^<r>$/).Bool, (">" ~~ /^<r>$/).Bool, ("]" ~~ /<r>/).Bool', (True, True, False)),
    'if()' => ('sub if() { "#foo" }; sub put-it(*@a) { @a.join }; put-it if();', '#foo'),
    'sub { }()' => ('(sub { 42 }(), sub{ 43 }())', (42, 43)),
    'sub { }() as an argument' => ('sub l(**@a) { @a.List }; l sub { 42 }(), 43, sub ($t) { $t }("arf"), "x"', (42, 43, 'arf', 'x')),
    '$n ++$m with such an infix' => ('my $n = 1; my $m = 2; sub infix:<++>($x, $y) { 42 }; my $r = $n ++$m; my $s = $n ++ $m; ($r, $s, $n + 0, $m + 0)', (42, 42, 1, 2)),
    '$n+\ +$m' => ('my $n = 1; my $m = 2; (($n+\ +$m), $n + 0, $m + 0)', (3, 1, 2)),
    'numbers and unspace' => ("(4\\       .sqrt, 4\\#`(quux).sqrt)", (2e0, 2e0)),
    'strings and unspace' => ("(\"x\"\\     .chars, \"x\"\\     .chars(), \"xxxxxx\"\\.chars, \"xxxxxx\"\\\n    .chars)", (1, 1, 6, 6)),
    'a sub and unspace' => ("sub foo(\$x='a') \{ \$x }; \$_ = 'b'; ((foo\\.lc  ), (foo\\ .lc ), (foo\\ ('x')), (foo \\ .lc), (foo\\    .lc), (foo\\#`( comment ).lc), (foo\\ # comment\n    .lc), (\&foo\\ .\\ (\"x\")), (foo\\  (\"x\")\\  .\\  lc))", ('a', 'a', 'x', 'b', 'a', 'a', 'a', 'x', 'x')),
    'a sub, unspace and pod' => ("sub foo(\$x='a') \{ \$x }; (foo\\\n=begin comment\nblah blah blah\n=end comment\n    .lc)", 'a'),
    'foo.lc and foo .lc' => ('sub foo($x="a") { $x }; sub bar($x="a") { $x }; $_ = "b"; ((foo.lc   ), (foo .lc  ), (bar.lc   ), (bar .lc  ))', ('a', 'b', 'a', 'b')),
    ':foo\ ("bar")' => ('((:foo\ ("bar")), (:foo\ <bar>))', ((foo => 'bar'), (foo => 'bar'))),
    '.123' => ('(( .123), (.123), ( .123).^name)', (0.123, 0.123, 'Rat')),
    '5.Str\.Str' => ('5.Str\.Str', '5'),
    '&infix:<+>(\ 5, 5)' => ('(&infix:<+>(5, 5), &infix:<+>(\ 5, 5), &infix:<+>( \ 5, 5), &infix:<+>( 5\ , 5), &infix:<+>( 5 \ , 5))', (10, 10, 10, 10, 10)),
    '/\#/' => ('("#" ~~ /\#/).Str, ("a" ~~ /\#/).defined, ("a#b" ~~ /a\#b/).Str', ('#', False, 'a#b')),
    'abs\ (42)' => ('(abs\ (42), abs\(42), abs\ (-42))', (42, 42, 42)),
    '"foo".\ \ raku' => ('("foo".\ \ raku, "foo"\ \ .raku)', ('"foo"', '"foo"'));
law 'programs with comments, pod, white space and unspace give what they say', @gives.map({ (.key, |.value) }).List, -> $name, $src, $want { gives($src, $want) };
# Rakudo 2026.11 does not read these; Roast skips them there and asks for them in unspace.t.
my @pod-unspace = "=\\ begin comment\nblah blah blah\n=\\ end comment\n", "=\\ for comment\nblah\nblah\nblah\n\n", "=\\ comment blah blah blah\n", "=\\\n=begin nested_pod\nblah blah blah\n=end nested_pod\nbegin comment\nblah blah blah\n=\\\n=begin nested_pod\nblah blah blah\n=end nested_pod\nend comment\n",
    "=\\\n=for nested pod\nblah\nblah\nblah\n\nfor comment\nblah\nblah\nblah\n\n", "=\\\n=nested pod blah blah blah\ncomment blah blah blah\n",
    "=\\{$tabs}#1\n=\\{$tabs}#2\n=\\{$tabs}#3\n=comment blah blah blah\nfor comment\t\t#3\nblah\nblah\nblah\n\nbegin comment\t\t#2\nblah blah blah\n=\\{$tabs}#4\n=comment blah blah blah\nend comment\t\t#4\nbegin comment\t\t#1\nblah blah blah\n=\\{$tabs}#5\n=\\{$tabs}#6\n=for comment\nblah\nblah\nblah\n\ncomment blah blah blah\t#6\nend comment\t\t#5\n";

# ---- programs refused, and with what ----
my @refused =
    ("3 * #` (invalid comment) 2", X::Comp), ("3 * #`\t[invalid comment] 2", X::Comp), ("3 * #`  \{invalid comment\} 2", X::Comp), ("3 * #`\n<invalid comment> 2", X::Syntax::Comment::Embedded), ("    #`!\n    comment\n    !\n", X::Syntax::Comment::Embedded),
    ('my $a = #`\  (comment) 32', X::Syntax::Comment::Embedded), ('my $a; $a = q# 32 #;', X::Comp), ('my @arr = <1 2 3 4 5>; @arr [0]', X::Syntax::Missing), ('my %hash = a => 1, b => 2; %hash <a>', X::Comp), ('my %hash = a => 1, b => 2; %hash {"a"}', X::Comp),
    ('42 i', X::Comp), ('42. i', X::Comp), ('my $o = 42; $o ++', X::Comp), ('my $o = 42; $o. ++', X::Obsolete), ('my @rt80330; [+]@rt80330', X::Syntax::Confused),
    ('42.:all', X::Syntax::Number::IllegalDecimal), ('say 42.:all', X::Syntax::Number::IllegalDecimal), ('sub foo;', X::UnitScope::Invalid), ("sub x \{ die }\nx();", Exception), ("sub x \{ die };\nx();", Exception), ('sub foo($x="a") { $x }; fo\ o.lc', X::Comp),
    ('sub f { 3 } sub g { 3 }', X::Syntax::Confused), ('my $n = 1; my $m = 2; sub infix:<++>($x, $y) { 42 }; $n++$m', X::Syntax::Confused), ('my $n = 1; my $m = 2; sub infix:<++>($x, $y) { 42 }; $n.++ $m', X::Syntax::Confused), ('my $n = 1; $n ++', X::Comp), ("'a'\\#`〝 comment 〟.lc", X::Comp);
law 'programs refused, each with its own kind of error', @refused, -> $src, $type { throws-a({ EVAL $src }, $type) };
law 'a decimal point before a comma, = or : has two errors, the first an illegal decimal', ('42.,', '42.=', '42.:').List, -> $src {
    my $e; { EVAL $src; CATCH { default { $e = $_ } } }; ('a group' => $e.^name eq 'X::Comp::Group', 'of' => so $e.sorrows.map(*.^name).any eq 'X::Syntax::Number::IllegalDecimal') };
law 'what is refused has run nothing', ('$n++$m', '$n ++', '$n.++ $m', '$n++; $n ++', '$n++; $n. ++').List, -> $src { my $n = 1; my $m = 2; ('refused' => throws-a({ EVAL $src }), 'n' => equal($n, 1), 'm' => equal($m, 2)) };

# ---- white space ----
my @split = 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0x1680, |(0x2000 .. 0x2006), |(0x2008 .. 0x200A), 0x2028, 0x2029, 0x205F, 0x3000; my @whole = 0xA0, 0x2007, 0x202F;
law 'one program with each white space character between all its words, in < > too', (|@split.map({ ($_, True) }), |@whole.map({ ($_, False) })).List, -> $c, $splits { my $s = chr $c;
    gives("my{$s}\@x{$s}={$s}<a{$s}b{$s}c>;{$s}sub{$s}y{$s}(\@z){$s}\{{$s}\@z[{+$splits}]{$s}\};{$s}y(\@x)", $splits ?? 'b' !! "a{$s}b{$s}c") };
law 'and after the backslash of an unspace', (|@split, |@whole).List, -> $c { my $s = chr $c; gives("multi foo() \{ 'a' }; multi foo(\$x) \{ \$x }; \$_ = 'b'; foo\\{$s}.lc", 'a') };

# ---- names ----
my @names = <foo bar id übervar schloß fü öok møøse bïte såck une_variable_française blâ frénch bléch 一 二 恆等 ཀ ཁ い に الصفحة פוו לה באר זהות aáeéiíoóöőuúüű áéóőöúűüí űáéóőöúüí óőöú один раз два идентичный äöü möp ä straßenname>;
law 'the names of unicode.t: declared and not used, used, called with and without parentheses, as parameters and placeholders', @names.map(*.Str).List, -> $n {
    all-give((("my \$$n; sub $n \{}; 1" => 1), ("my \$$n = 2; sub $n (\$x) \{ \$x }; $n\(\$$n)" => 2), ("sub $n (\$$n) \{ \$$n }; my \$x = 3; $n\(\$x)" => 3), ("my sub $n (\$x) \{ 1000 + \$x }; ($n 17)" => 1017), ("my sub $n () \{ 42 }; ($n)" => 42),
        ("my sub abc (:\$$n) \{ 1000 + \$$n }; (abc($n => 42), abc(:{$n}(43)))" => (1042, 1043)), ("my sub f(*\%x) \{ \%x<$n> }; f($n => 3)" => 3), ("<foo bar>.map(\{ tc \$^$n }).join(' ')" => 'Foo Bar'),
        ("my class A \{ has \$!$n = 'pugs'; method $n \{ \$!{$n}.tc() } }; A.new().{$n}()" => 'Pugs'))) };

# ---- unspace inside pod ----
law 'pod markers may have unspace in them, when the pod stands in an unspace', @pod-unspace, -> $p { gives("sub foo(\$x = 'a') \{ \$x }; foo\\\n$p    .lc", 'a') };

done-laws;
