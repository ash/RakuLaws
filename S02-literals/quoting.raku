# Laws behind roast/S02-literals/quoting.t and quoting-unicode.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

# Text with nothing special in it for any quote: letters, digits, spaces, line ends, some punctuation.
my @plain = strings(:n(120));
# Text made of what quotes do treat specially.
my @spice = '\\', "'", '"', '$', '@', '%', '&', '{', '}', '[', ']', '<', '>', '(', ')', 'a', 'b', 'n', 't', ' ', '#', ':', '.', '0', '!', '/', '|';
my @raw = flat '\\', '\\\\', 'a\\' ~ 'qq[$x]b', '\\' ~ 'q[x]', '\\' ~ 'qq[{1}]', "'", '"', '$x', '@a[]', '%h<a>', '&f()', '{1}', 'a\\nb', '\\x41', '$', '@', '%', '&', '{', '}', '\\q', 'q', '#`(x)', "it's", 'say "hi";', '$x.uc()', '@a', 'a@b.c',
    (^150).map({ (^(1 + rnd(8))).map({ one-of(@spice) }).join });

sub q-escaped(Str $s)  { $s.subst('\\', '\\\\', :g).subst("'", "\\'", :g) }
sub qq-escaped(Str $s) { $s.subst(/ <[\\ " $ @ % & { }]> /, { '\\' ~ $/ }, :g) }

# ---- the round trip ----
law 'Str.raku EVALs back to the string',                  (flat @plain, @raw), -> $s { str-is($s.raku.EVAL, $s) };
law 'a string with backslashes before \\ and \' in single quotes', @raw, -> $s { str-is(EVAL("'" ~ q-escaped($s) ~ "'"), $s) };
law 'a string with its special characters escaped in double quotes', @raw, -> $s { str-is(EVAL('"' ~ qq-escaped($s) ~ '"'), $s) };
law '｢...｣ takes everything as written',                  (flat @plain, @raw), -> $s { str-is(EVAL('｢' ~ $s ~ '｣'), $s) };

# ---- plain text is the same in every quote ----
law 'plain text is itself in every kind of quote', @plain, -> $s {
    ("''" => str-is(EVAL("'$s'"), $s), '""' => str-is(EVAL("\"$s\""), $s), 'q[]' => str-is(EVAL("q[$s]"), $s), 'qq[]' => str-is(EVAL("qq[$s]"), $s),
     'Q[]' => str-is(EVAL("Q[$s]"), $s), 'q{}' => str-is(EVAL('q{' ~ $s ~ '}'), $s), 'q<>' => str-is(EVAL("q<$s>"), $s), 'qq{}' => str-is(EVAL('qq{' ~ $s ~ '}'), $s),
     '‘’' => str-is(EVAL("‘$s’"), $s), '“”' => str-is(EVAL("“$s”"), $s), 'q()' => str-is(EVAL("q ($s)"), $s)) };
law 'plain text is itself between any non-bracket delimiters', (|(("two\nlines", ','), ("two\nlines", ';')), |pairs-of(@plain, ('/', '!', '|', ',', '*', '^', '~', '+', '?', ';', '"'), :n(250))).List, -> $s, $d {
    $s.contains($d) || ('q' => str-is(EVAL("q$d$s$d"), $s), 'qq' => str-is(EVAL("qq$d$s$d"), $s), 'Q' => str-is(EVAL("Q$d$s$d"), $s)) };
law 'spaces between the q and its delimiter are allowed', @plain, -> $s {
    ('q' => str-is(EVAL("q  [$s]"), $s), 'qq' => str-is(EVAL("qq \{$s\}"), $s), 'Q' => str-is(EVAL("Q\t<$s>"), $s)) };
law 'the long names: Q:q is q, Q:qq is qq, :single and :double',  @plain, -> $s {
    ('Q:q' => str-is(EVAL("Q:q[$s]"), $s), 'Q:qq' => str-is(EVAL("Q:qq[$s]"), $s), 'Q:single' => str-is(EVAL("Q:single[$s]"), $s), 'Q:double' => str-is(EVAL("Q:double[$s]"), $s)) };

# ---- brackets ----
my @brackets = '(' => ')', '[' => ']', '{' => '}', '<' => '>', '«' => '»', '༺' => '༻', '༼' => '༽', '᚛' => '᚜', '⁅' => '⁆', '⁽' => '⁾', '₍' => '₎',
    '〈' => '〉', '❨' => '❩', '❪' => '❫', '❬' => '❭', '❮' => '❯', '❰' => '❱', '❲' => '❳', '❴' => '❵', '⟅' => '⟆', '⟦' => '⟧', '⟨' => '⟩',
    '⟪' => '⟫', '⦃' => '⦄', '⦅' => '⦆', '⦇' => '⦈', '⦉' => '⦊', '⦋' => '⦌', '⦑' => '⦒', '⦓' => '⦔', '⦕' => '⦖', '⦗' => '⦘', '⧘' => '⧙', '⧚' => '⧛', '⧼' => '⧽',
    '〈' => '〉', '《' => '》', '「' => '」', '『' => '』', '【' => '】', '〔' => '〕', '〖' => '〗', '〘' => '〙', '〚' => '〛', '〝' => '〞',
    '︗' => '︘', '︵' => '︶', '︷' => '︸', '︹' => '︺', '︻' => '︼', '︽' => '︾', '︿' => '﹀', '﹁' => '﹂', '﹃' => '﹄', '﹇' => '﹈',
    '﹙' => '﹚', '﹛' => '﹜', '﹝' => '﹞', '（' => '）', '［' => '］', '｛' => '｝', '｟' => '｠', '｢' => '｣', '⦍' => '⦐', '⦏' => '⦎', '‹' => '›', '⸨' => '⸩';
my @bracketed = pairs-of(@brackets.map({ (.key, .value) }).list, ascii-strings(:n(40)), :n(300));
law 'q with any pair of Unicode brackets',         @bracketed, -> $b, $s { str-is(EVAL('q ' ~ $b[0] ~ $s ~ $b[1]), $s) };
law 'qq and Q with any pair of Unicode brackets',  @bracketed, -> $b, $s {
    ('qq' => str-is(EVAL('qq ' ~ $b[0] ~ $s ~ $b[1]), $s), 'Q' => str-is(EVAL('Q ' ~ $b[0] ~ $s ~ $b[1]), $s)) };
law 'a balanced pair of the same brackets nests',  @bracketed, -> $b, $s { my ($o, $c) = $b.list;
    str-is(EVAL('q ' ~ $o ~ 'a' ~ $o ~ $s ~ $c ~ 'b' ~ $c), 'a' ~ $o ~ $s ~ $c ~ 'b') };
law 'doubled brackets let single ones stand unbalanced', @bracketed, -> $b, $s { my ($o, $c) = $b.list;
    str-is(EVAL('q ' ~ $o ~ $o ~ $c ~ $s ~ $o ~ $c ~ $c), $c ~ $s ~ $o) };
law 'an escaped delimiter is that character in q', @bracketed, -> $b, $s { my ($o, $c) = $b.list;
    str-is(EVAL('q ' ~ $o ~ $s ~ '\\' ~ $c ~ 'x' ~ '\\' ~ $o ~ $c), $s ~ $c ~ 'x' ~ $o) };
law 'the other brackets are ordinary text',        @bracketed, -> $b, $s { my ($o, $c) = $b.list;
    my $other = $o eq '[' ?? '}{' !! ']['; str-is(EVAL('q ' ~ $o ~ $other ~ $s ~ $c), $other ~ $s) };

# ---- backslashes ----
my %escape = n => 10, t => 9, r => 13, f => 12, b => 8, a => 7, e => 27, '0' => 0;
my @escapes = %escape.keys.sort.list;
law 'the letter escapes of double quotes',         @escapes, -> $c { equal(EVAL('"\\' ~ $c ~ '"').ord, %escape{$c}) && equal(EVAL('"\\' ~ $c ~ '"').chars, 1) };
law 'the letter escapes are not escapes in single quotes or Q', @escapes, -> $c {
    ("''" => str-is(EVAL("'\\$c'"), "\\$c"), 'q[]' => str-is(EVAL("q[\\$c]"), "\\$c"), 'Q[]' => str-is(EVAL("Q[\\$c]"), "\\$c"), '｢｣' => str-is(EVAL("｢\\$c｣"), "\\$c")) };
law ':b turns the letter escapes on, :!b off',     @escapes, -> $c {
    ('Q:b' => str-is(EVAL("Q:b[\\$c]"), EVAL("\"\\$c\"")), 'q:b' => str-is(EVAL("q:b[\\$c]"), EVAL("\"\\$c\"")),
     'Q:backslash' => str-is(EVAL("Q:backslash[\\$c]"), EVAL("\"\\$c\"")), 'qq:!b' => str-is(EVAL("qq:!b/\\$c/"), "\\$c")) };
my @punct = ('!', '#', '%', '&', '*', '+', ',', '-', '.', '/', ':', ';', '=', '?', '@', '^', '|', '~', '$', '"', "'", '\\');
law 'a backslash before punctuation gives the punctuation in double quotes', @punct, -> $p { str-is(EVAL('"a\\' ~ $p ~ 'b"'), "a{$p}b") };
law 'in single quotes a backslash stays unless before \\ or the delimiter', @punct.grep({ $_ ne "'" && $_ ne '\\' }).list, -> $p {
    str-is(EVAL("'a\\{$p}b'"), "a\\{$p}b") };
law 'Q keeps every backslash; q halves doubled ones', (1 .. 8).list, -> $k { my $bs = '\\' x (2 * $k);
    ('Q' => equal(EVAL("Q[$bs]").chars, 2 * $k), 'q' => equal(EVAL("q[$bs]").chars, $k), 'qq' => equal(EVAL("qq[$bs]").chars, $k), "''" => equal(EVAL("'$bs'").chars, $k)) };

# ---- what interpolates where ----
my $x = 'XX'; my @a = 1, 2, 3; my %h = a => 'AA'; sub f { 'FF' }
my @probe = '$x' => 'XX', '@a[]' => '1 2 3', '%h<a>' => 'AA', '&f()' => 'FF', '{ 6 * 7 }' => '42', '$x.chars()' => '2', '@a[1]' => '2', '@a.elems()' => '3';
law 'double quotes interpolate; single quotes, Q and ｢｣ do not', @probe, -> $p { my ($src, $val) = $p.kv;
    ('""' => str-is(EVAL("\"<$src>\""), "<$val>"), 'qq' => str-is(EVAL("qq[<$src>]"), "<$val>"), "''" => str-is(EVAL("'<$src>'"), "<$src>"),
     'q' => str-is(EVAL("q[<$src>]"), "<$src>"), 'Q' => str-is(EVAL("Q[<$src>]"), "<$src>"), '｢｣' => str-is(EVAL("｢<$src>｣"), "<$src>")) };
my @switch = 's' => 'scalar', 'a' => 'array', 'h' => 'hash', 'f' => 'function', 'c' => 'closure';
my @crossed = (@probe X @switch).map(-> $t { ($t[0].key, $t[0].value, $t[1].key, $t[1].value) }).list;
my %kind = '$x' => 's', '@a[]' => 'a', '%h<a>' => 'h', '&f()' => 'f', '{ 6 * 7 }' => 'c', '$x.chars()' => 's', '@a[1]' => 'a', '@a.elems()' => 'a';
law 'Q with one adverb interpolates that kind only', @crossed, -> $src, $val, $short, $long {
    my $want = %kind{$src} eq $short ?? "<$val>" !! "<$src>";
    ('short' => str-is(EVAL("Q:{$short}[<$src>]"), $want), 'long' => str-is(EVAL("Q:{$long}[<$src>]"), $want), 'q' => str-is(EVAL("q:{$short}[<$src>]"), $want)) };
law 'qq with one adverb negated leaves that kind alone', @crossed, -> $src, $val, $short, $long {
    str-is(EVAL("qq:!{$short}/<$src>/"), %kind{$src} eq $short ?? "<$src>" !! "<$val>") };
law 'an escaped sigil does not interpolate',        @probe, -> $p { my $src = $p.key; str-is(EVAL("\"\\$src\""), $src) };
law 'a sigil with nothing to interpolate is itself', ('@', '%', '&', '@ a', 'a@b', '@a', '%h', '&f', '100%', '% h', '& f', 'x @a y', 'x %h y'), -> $s { str-is(EVAL("\"$s\""), $s) };

# ---- words ----
my @word-lists = lists-of(words-domain(:n(60)), :n(100), :max(6)).grep(*.elems >= 2).list;
law '<a b c> is the list of its words',             @word-lists, -> $w { alike(EVAL("<$w.join(' ')>"), $w.List) };
law 'every spelling of the word quote agrees',      (['a', 'q'], |@word-lists).List, -> $w { my $t = $w.join(' '); my $want = $w.List;
    ('qw' => alike(EVAL("qw[$t]"), $want), 'q:w' => alike(EVAL("q:w[$t]"), $want), 'Q:w' => alike(EVAL("Q:w[$t]"), $want), 'qw//' => alike(EVAL("qw/$t/"), $want),
     'q:words' => alike(EVAL("q:words[$t]"), $want), 'qqw' => alike(EVAL("qqw[$t]"), $want), 'qq:w' => alike(EVAL("qq:w[$t]"), $want),
     'qww' => alike(EVAL("qww[$t]"), $want), 'qqww' => alike(EVAL("qqww[$t]"), $want), '«»' => alike(EVAL("«$t»"), $want), '<<>>' => alike(EVAL("<<$t>>"), $want),
     'q:ww' => alike(EVAL("q:ww[$t]"), $want), 'q:quotewords' => alike(EVAL("q:quotewords[$t]"), $want)) };
law 'one word alone in <> or «» is a Str; in qw[] a list of one', ('q', |words-domain(:n(60))).List, -> $w {
    ('<>' => str-is(EVAL("<$w>"), $w), '«»' => str-is(EVAL("«$w»"), $w), 'qw' => alike(EVAL("qw[$w]"), ($w,)), 'qqww' => alike(EVAL("qqww[$w]"), ($w,))) };
law 'a word quote is the .words of the plain quote', @word-lists, -> $w { my $t = $w.join("  \t ");
    alike(EVAL("<$t>"), EVAL("'$t'").words.List) };
law '«» splits an interpolated variable into words; <> does not interpolate', @word-lists, -> $w { my $v = $w.join(' ');
    ('«»' => alike(EVAL('«a $v b»'), ('a', |$w, 'b')), 'qqw' => alike(EVAL('qqw[a $v b]'), ('a', |$w, 'b')), '<>' => alike(EVAL('<a $v b>'), ('a', '$v', 'b'))) };
law 'quotes inside «» and qww keep their words together', @word-lists, -> $w { my $v = $w.join(' ');
    ('«""»' => alike(EVAL("«a \"$v\" b»"), ('a', $v, 'b')), "«''»" => alike(EVAL("«a '$v' b»"), ('a', $v, 'b')), 'qww' => alike(EVAL("qww[a '$v' b]"), ('a', $v, 'b')),
     '«"$v"»' => alike(EVAL('«a "$v" b»'), ('a', $v, 'b')), 'qw' => alike(EVAL("qw[a '$v' b]").elems, +$w + 2)) };

# ---- a quote is a term ----
law 'methods and operators apply to a quote as to its value', @plain, -> $s {
    ('method' => equal(EVAL("'$s'.chars"), $s.chars), 'concat' => str-is(EVAL("'$s' ~ q[$s]"), $s ~ $s), 'x' => str-is(EVAL("\"$s\" x 2"), $s x 2),
     'index' => str-is(EVAL("q[$s].uc"), $s.uc)) };
law 'a quote is a Str',                             @plain, -> $s { EVAL("q[$s]").WHAT === Str && EVAL("\"$s\"").WHAT === Str && EVAL("｢$s｣").WHAT === Str };

table 'quotes', (｢'\q'｣, ｢'a\qq[$x]b'｣, ｢'a\q[$x]b'｣, ｢"\$x"｣, ｢"$x$x"｣, ｢"$x."｣, ｢"$x.uc"｣, ｢"$x.uc()"｣, ｢"@a"｣, ｢"@a[]"｣, ｢"@a[0]"｣, ｢"%h"｣, ｢"%h{}"｣, ｢"%h<a>"｣,
    ｢"&f"｣, ｢"&f()"｣, ｢"{}"｣, ｢"{ }"｣, ｢"a{'b'}c"｣, ｢"$x[0]"｣, ｢"$x<a>"｣, ｢"@a[0][0]"｣, ｢"@a.join('-')"｣, ｢"$x:"｣, ｢"$x::"｣, ｢"$x-y"｣, ｢"$x'y"｣, ｢"x@a.elems()y"｣,
    ｢q:s:a[$x @a[]]｣, ｢qq:!s:!a/$x @a[] {1}/｣, ｢Q:c[{1}$x]｣, ｢qq:!c/{1}$x/｣, ｢<a b>.raku｣, ｢< a >.raku｣, ｢<>.raku｣, ｢< >.raku｣, ｢«»｣, ｢qw[].raku｣,
    ｢q:ww[a "b c" 'd e' f]｣, ｢«a "b c"d»｣, ｢«$x @a[] "@a[]"»｣, ｢«a b#c d»｣, ｢<a #b c>｣, ｢<a b>.WHAT｣, ｢qw[1 a 2.5]｣, ｢qqw:v[1 a]｣, ｢qw:v[1 a]｣, ｢q:v[42]｣, ｢Q:w:v[1 2]｣,
    ｢q[a[b]c]｣, ｢q[[a]b]]｣, ｢q<<a>b>>｣, ｢q{{{a}}}｣, ｢"a" "b"｣, ｢'a''b'｣, ｢“a”｣, ｢„a”｣, ｢‚a’｣, ｢‘a’｣, ｢„a“｣, ｢”a”｣, ｢’a’｣, ｢‘a'｣, ｢“a"｣, ｢'a’｣, ｢"a”｣, ｢q a b a｣),
    -> $s { EVAL $s };

done-laws;
