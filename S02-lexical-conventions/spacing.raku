# Laws behind roast/S02-lexical-conventions/unspace.t, minimal-whitespace.t, unicode-whitespace.t, unicode.t, comments.t,
# finish-pod.t, one-pass-parsing.t and sub-block-parsing.t: unspace before every kind of postfix, a dot before one, the white space
# that splits a word list and ends a line, names with marks, embedded comments and what parsing in one pass means.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;
use MONKEY-TYPING;

# Many programs in one EVAL, each as an element of a list; the first that does not give its value is reported.
sub all-of(@programs) { EVAL('(' ~ @programs.map({ "($_)" }).join(",\n") ~ ',)').List }
sub each-is(@programs, @want) { my @got = all-of(@programs); my $i = (^@want).first({ !(@got[$_] eqv @want[$_]) });
    $i.defined ?? Mismatch.new(got => @got[$i], want => @want[$i], how => @programs[$i]) !! @got == @want }

# What may be written for nothing between a term and its postfix.
my @unspace = "\\", "\\ ", "\\    ", "\\\t", "\\\n", "\\\n    ", "\\#`(a comment)", "\\ #`[a comment] ", "\\ # a comment\n", "\\ \\ ", "\\ \\  \\\n ", "\\\x[2003]",
    "\\\n=begin comment\nblah\n=end comment\n", "\\\n=for comment\nblah\nblah\n\n    ", "\\\n=comment blah blah\n\n    ";
my @plain-unspace = @unspace.grep({ !.contains('=') }).List;
my @spaced = @plain-unspace.grep({ $_ ne '\\' }).List;      # a bare backslash will do before a bracket or a dot only
my @ints = (0 .. 60).List;

# ---- unspace before a postfix ----
class Things { our sub foo($a) { $a }; our @a = 1, 2, 3; our %a = a => 1, b => 2; our $s = 'abc' }
my @after-name = 'foo~(42)' => 42, 'abs~(-42)' => 42, 'Things::foo~(42)' => 42, '@Things::a~[1]' => 2, '%Things::a~{"b"}' => 2, '%Things::a~<b>' => 2, '%Things::a~«b»' => 2, '$Things::s~.uc' => 'ABC', 'IO::Path~.^name' => 'IO::Path', 'Things~.^name' => 'Things', '&Things::foo~(7)' => 7, '&foo~.(7)' => 7;
sub foo($x = 'a') { $x }
law 'unspace before (...), [...], {...}, <...> and a method, after a name, a long name or a type', @plain-unspace, -> $u { each-is(@after-name.map({ .key.subst('~', $u) }).List, @after-name.map(*.value).List) };
my @after-term = 'uc t~.Str' => ('"x"', 'X'), 't~[1]' => ('[1, 2]', 2), 't~.[1]' => ('[1, 2]', 2), 't~{"b"}' => ('{ a => 1, b => 2 }', 2), 't~<b>' => ('{ a => 1, b => 2 }', 2), 't~.Str' => ('42', '42'), 't~.[2, 1, 0]' => ('[1, 2, 3]', (3, 2, 1));
law 'unspace before the same after a name without a sigil', @plain-unspace, -> $u { each-is(@after-term.map({ "do \{ my \\t = {.value[0]}; {.key.subst('~', $u)} \}" }).List, @after-term.map({ .value[1] }).List) };
law 'unspace in a colon pair, before its value',          @spaced, -> $u { my $n = 7; each-is((":foo{$u}(\"bar\")", ":foo{$u}<bar>", ":foo{$u}[1, 2]", ":foo{$u}\{ a => 1 }", "uc :foo{$u}(\"bar\").value"), (foo => 'bar', foo => 'bar', foo => [1, 2], foo => { a => 1 }, 'BAR')) };
law 'unspace holding a pod comment before a method',      @unspace, -> $u { each-is(("'abc'{$u}.uc", "foo(){$u}.uc"), ('ABC', 'A')) };
law 'unspace more than once, and on both sides of the dot', (|(("\\ ", "\\ ", 3), ("\\   ", "\\   ", 10)), |triples-of(@spaced, @spaced, @ints, :n(40))).List, -> $u, $v, $n { each-is(("{$n}{$u}{$v}.succ", "{$n}{$u}.{$v}succ", "foo{$u}($n){$v}.{$u}succ", "'a'{$u}.parse-base{$v}(16)", "'a'.{$u}{$v}uc"), ($n + 1, $n + 1, $n + 1, 10, 'A')) };
law 'unspace before a method on a constant',              @plain-unspace, -> $u { EVAL("my constant nums = 3; my \\f = nums{$u}.map(\{ \$_ + 1 \}); my constant g = nums{$u}.map(\{ \$_ * 2 \}); (f, g)").map(*.List).List eqv ((4,), (6,)) };
law 'unspace around a comma and inside parentheses',      pairs-of(@spaced, @ints, :n(40)), -> $u, $n { each-is(("\&infix:<+>({$u}5, $n)", "\&infix:<+>( {$u}5, $n)", "\&infix:<+>(5$u, $n)", "\&infix:<+>(5 $u, $n)", "5 +$u$n"), (5 + $n) xx 5) };

# ---- ++, -- and hyper ----
law 'x++ with a dot, with unspace or with both is x++',   (|(("\\       ", 4), ("\\       ", 5), ("\\ ", 1)), |pairs-of(@plain-unspace, @ints, :n(40))).List, -> $u, $n { each-is(("do \{ my \$x = $n; (\$x.++, \$x) \}", "do \{ my \$x = $n; (\$x{$u}.++, \$x) \}", "do \{ my \$x = $n; (\$x{$u}++, \$x) \}", "do \{ my \$x = $n; (\$x.--, \$x) \}", "do \{ my \$x = $n; (\$x{$u}.--, \$x) \}", "do \{ my \$x = $n; (\$x{$u}--, \$x) \}").map({ .subst(', $x)', ', +$x)').subst('($x', '(+$x') }).List,
    (($n, $n + 1), ($n, $n + 1), ($n, $n + 1), ($n, $n - 1), ($n, $n - 1), ($n, $n - 1))) };
law 'the same for >>++ and »++ on an array, the unspace before or after the dot', (|(("\\ ", (2, 3, 4)), ("\\ ", (4, 5, 6))), |pairs-of(@spaced.grep({ !.contains('#') }).List, lists-of(@ints, :n(30), :max(4)).grep(*.elems).List, :n(30))).List, -> $u, $l { my $want = [$l.map(* + 1)];
    each-is(('@a>>++', '@a.>>++', "\@a$u.>>++", "\@a$u.»++", "\@a>>$u.++", "\@a$u.>>$u.++", "\@a»$u.++").map({ "do \{ my \@a = {$l.join(', ')},; $_; \@a \}" }).List, $want xx 7) };
law 'a postfix after a space, or with a term right after it, is an error', ('$n ++', '$n ++ ', '$n. ++', '42 i', '42. i', '$n ! ', '$n.++ $m', '$n\ ++ $m', '$n++$m', '$n++ $m').List, -> $src { throws-a({ EVAL "my \$n = 1; my \$m = 2; $src" }, X::Comp) };
# In two EVALs for all the numbers: a new operator is expensive to declare.
my $with-plusplus = 'my sub infix:<++>($x, $y) { "$x,$y" }; ';
my &infix-or-postfix = EVAL($with-plusplus ~ 'sub ($a, $b) { my $n = $a; my $m = $b; ($n ++ $m, $n ++$m, $n, $m, $n++, +$n) }');
law 'an infix ++ is used where there is a space before it, the postfix where there is none', pairs-of(@ints, @ints, :n(20)), -> $a, $b { infix-or-postfix($a, $b).map(*<>).head(2).List eqv ("$a,$b", "$a,$b") && infix-or-postfix($a, $b)[4, 5] eqv ($a, $a + 1) };
law 'without a space it is the postfix, after which no term may come', ('$n++$m', '$n.++ $m').List, -> $src { throws-a({ EVAL($with-plusplus ~ 'my $n = 1; my $m = 2; ' ~ $src) }, X::Comp) };
law 'unspace splits an operator in two',                  pairs-of(@spaced, @ints, :n(30)), -> $u, $n { each-is(("do \{ my \$n = 5; my \$m = $n; \$n+$u+\$m \}",), (5 + $n,)) };

# ---- a name, then a dot ----
law 'f.method is f().method, f .method is f($_.method)',  (|(('a', 'b'),), |pairs-of(words-domain(:n(20)), words-domain(:n(20)), :n(40))).List, -> $a, $b { my sub solo($x? = $a) { $x }; my sub both(|c) { c.elems ?? c[0] !! $a }; $_ = $b;
    (solo.uc, (solo .uc), solo\.uc, solo\ .uc, (solo \ .uc), both.uc, (both .uc)).List eqv ($a.uc, $b.uc, $a.uc, $a.uc, $b.uc, $a.uc, $b.uc) };
law 'white space around the dot of a method on a type',   (Int, Str, Rat, Array, IO::Path, Things).List, -> $t { my $n = $t.^name; each-is(("$n .WHAT", "$n. WHAT", "$n\n    .WHAT", "$n .raku"), ($t, $t, $t, $n)) };
law 'a comma after a block argument, with space or unspace before it, goes on with the arguments', (|(('', (1, 2, 3)), (' ', (1, 2, 3)), ("\\ ", (1, 2, 3))), |pairs-of((' ', '', |@spaced), lists-of(@ints, :n(20), :max(4)).List, :n(40))).List, -> $u, $l { my sub call(&x, *@y) { x(@y) }; my $args = $l.map({ ", $_" }).join;
    EVAL("(call \{ [\@^x] \}$u$args)") eqv [|$l] };
augment class Block { method laws-call(Code $x: *@y) { $x.(@y) } }
law 'a colon after a block makes it the invocant, with space or unspace before it', (|(('', (1, 2, 3)), (' ', (1, 2, 3)), ("\\ ", (1, 2, 3))), |pairs-of((' ', '', |@spaced), lists-of(@ints, :n(20), :max(4)).grep(*.elems).List, :n(40))).List, -> $u, $l { EVAL("(laws-call \{ [\@^x] \}$u: {$l.join(', ')})") eqv [|$l] };

# ---- white space of any script ----
my @splits = 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0x1680, |(0x2000 .. 0x2006), |(0x2008 .. 0x200A), 0x2028, 0x2029, 0x205F, 0x3000;
law 'a word list splits at every white space character', @splits, -> $c { my $s = chr $c; each-is(("<a{$s}b{$s}{$s}c>", "«a{$s}b{$s}c»", "qw/{$s}a{$s}b c{$s}/", "qqw\{a{$s}b{$s}c\}"), ('a', 'b', 'c') xx 4) };
law 'but not at a no-break space, nor at a character that only looks like one', (0xA0, 0x2007, 0x202F, 0x200B, 0xFEFF, 0x2060).List, -> $c { my $s = chr $c; my $w = "a{$s}b"; my @got = all-of(("<$w c>", "«$w c»", "qw/$w c/")); so @got.map({ $_ eqv ($w, 'c') }).all };
law 'a line end of any kind after a brace ends the statement', (0x0A, 0x0B, 0x0C, 0x0D, 0x85, 0x2028, 0x2029).List, -> $c { my $s = chr $c; ('blocks' => equal(EVAL("\{ 1 \} $s \{ 2 \}"), 2), 'sub' => equal(EVAL("sub f \{ 3 \}$s f() + 1"), 4), 'a space does not' => throws-a({ EVAL "sub f \{ 3 \} f() + 1" }, X::Syntax::Confused)) };

# ---- names ----
my @names = 'पहला', 'दूसरा', 'टोटल', 'ชื่อ', 'שָׁלוֹם', 'идентичный', 'äöü', 'straßenname', 'e' ~ chr(0x301) ~ 'té', 'ἀριθμός', '名前';
law 'a name may have marks in it: a variable, a sub called with parentheses or without, a parameter, a method', @names, -> $n {
    EVAL("my \$$n = 2; sub $n\(\$x = 1) \{ \$x + 38 \}; my class A \{ method $n \{ 'm' \} \}; my &f = -> :\$$n \{ \$$n \}; (\$$n, {$n}(4), ($n 5), ($n), A.$n, f($n => 8), f(:{$n}(9)), \{ \$^$n * 2 \}(5), <1 2>.map: \{ \$^$n + 1 \})").map({ $_ ~~ Seq ?? .List !! $_ }).List eqv (2, 42, 43, 39, 'm', 8, 9, 10, (2, 3)) };

# ---- quotes ----
my $ls = chr(0x2018); my $rs = chr(0x2019); my $low = chr(0x201A);
law 'q with curly quotes: either opening one, and the other inside is text', words-domain(:n(30)), -> $w { each-is(("q$ls $w $rs", "q$low $w $rs", "q$ls $low $w $rs", "q$low $ls $w $rs", "$ls$low$w$rs", "$low$w$rs"), (" $w ", " $w ", " $low $w ", " $ls $w ", "$low$w", $w)) };
law 'a bracket closes with its own partner only',       ((0x298D, 0x2990, 0x298E), (0x298F, 0x298E, 0x2990), (0x301D, 0x301E, 0x301F), (0x3010, 0x3011, 0x3015), (0x2983, 0x2984, 0x2986)).List, -> $open, $close, $other { my ($o, $c, $x) = ($open, $close, $other).map(*.chr); ('own' => EVAL("q$o test $c") eq ' test ', 'other' => throws-a({ EVAL "q$o test $x" }), 'other inside' => EVAL("q$o a $x b $c") eq " a $x b ", 'comment' => EVAL("'a'\\#`$o comment $c.uc") eq 'A' && throws-a({ EVAL "'a'\\#`$o comment $x.uc" }, X::Comp)) };
law '# is no delimiter',                                <q qq Q qw m s>, -> $q { throws-a({ EVAL "my \$a = {$q}# 32 #;" }, X::Comp) };

# ---- comments ----
my @brackets = ('(', ')'), ('[', ']'), ('{', '}'), ('<', '>'), ('«', '»'), ('{{', '}}'), ('<<<', '>>>');
law 'a program of nothing but an embedded comment, or of a comment at its end', @brackets, -> $o, $c { ('only' => EVAL("#`$o foo $c") === Nil, 'lines' => EVAL("#`$o foo\n bar\n$c\n") === Nil, 'at the end' => EVAL("2 * 3\n #`$o\n comment$c") == 6) };
law 'brackets of another kind inside an embedded comment are text, open or closed', (@brackets X @brackets).map({ (|.[0], |.[1]) }).grep({ .[0].comb[0] ne .[2].comb[0] }).List, -> $o, $c, $p, $q { each-is(("3 #`$o a #`$p b $q c $c", "4 #`$o a $p b $c", "5 #`$o a $q$q b $c", "#`$o $p $c 6"), (3, 4, 5, 6)) };
law 'a # inside an embedded comment hides nothing: the comment ends at the first closing bracket', @brackets, -> $o, $c { each-is(("7 #`$o\n comment\n # $c",), (7,)) && throws-a({ EVAL " #`$o\n comment\n # $c\n $c 3" }) };
law 'nothing may stand between #` and its bracket',     (' ', '\\ ', '\\  ', "\n", '\\').List, -> $s { throws-a({ EVAL "my \$a = #`{$s}(comment) 32" }) };
law 'unspace cannot stand between the # and the bracket of a comment in an unspace', ('\\ ', '\\  ', "\\\t").List, -> $u { throws-a({ EVAL "foo\\#{$u}( comment ).lc" }) };

# ---- $=finish ----
law '$=finish is the text after =finish',               lists-of(words-domain(:n(20)), :n(10), :max(4)).grep(*.elems).List, -> $l { my $text = $l.map({ "$_ (\n" }).join; my $file = $*TMPDIR.add("laws-finish-$*PID.raku"); $file.spurt("print \$=finish;\n\n=finish\n$text"); my $out = run($*EXECUTABLE, $file, :out).out.slurp(:close); $file.unlink; same-str($out, $text) };

# ---- one pass ----
law 'a sub with the name of a statement: with parentheses it is called, before white space it is the statement', <if unless while until for given when>, -> $kw { my $d = "sub $kw\() \{ '#foo' \}; my \$got; sub put-it(*@a) \{ @a.join \}; ";
    ('()' => EVAL("$d put-it $kw\();") eq '#foo', 'at the end' => EVAL("$d put-it $kw;") eq '#foo', 'a space' => throws-a({ EVAL "$d put-it $kw ;" }), 'without the sub' => throws-a({ EVAL "'OK' $kw+1" })) };
law 'a sub is known by its &name before its declaration, wherever the semicolons are', (1 .. 20).list, -> $n { my $i = 0; my $body = 'my %f; %f{ lc( "A" ) } = &fa; sub fa() { return "fa called"; }~%f{ lc( "B" ) } = &fb; sub fb() { return "fb called."; }~ %f{ @_[0] || "a" }()';
    so ("\n", "\n;\n", ";\n", " ;").map({ my &f = EVAL('sub { ' ~ $body.subst('~', $_, :g) ~ ' }'); f() eq 'fa called' && f('b') eq 'fb called.' }).all };
law 'a declared sub is called on the line after it, with a semicolon or without', (1 .. 20).list, -> $n { EVAL("sub x \{ $n \}\n    x();") == $n && EVAL("sub x \{ $n \};\n    x();") == $n && throws-a({ EVAL "sub x \{ die 'in x' \};\n x();" }, X::AdHoc) && throws-a({ EVAL "sub x \{ die 'in x' \}\n x();" }, X::AdHoc) };

done-laws;
