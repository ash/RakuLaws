# Laws behind roast/S02-literals/quoting.t, quoting-unicode.t, string-interpolation.t and misc-interpolation.t:
# adverbs of a quote used together and in their one-letter spellings, what is glued to what inside « »,
# quotes inside quotes, and the curly quotes.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }
sub rows(@a, Int $n = 12) { @a.rotor($n, :partial).map(*.List.item).List }
# The values of several programs, from one EVAL.
our ($x, @a, %h); sub f($v = 'FF') { $v }
$x = 'XX'; @a = 1, 2, 3; %h = a => 'AA', b => 'BB';
sub all-of(@programs) { EVAL('(' ~ @programs.map({ "($_)" }).join(",\n") ~ ',)').List }
# A list of programs, and what each is, compared one by one.
sub each-is(@programs, @want) { my @got = all-of(@programs); my $i = (^@want).first({ !(@got[$_] eqv @want[$_]) });
    $i.defined ?? Mismatch.new(got => @got[$i], want => @want[$i], how => @programs[$i]) !! @got == @want }

# ---- adverbs ----
my @kinds = (('s', '$x', 'XX'), ('a', '@a[]', '1 2 3'), ('a', '@a[1]', '2'), ('h', '%h<a>', 'AA'), ('h', '%h<>', "a\tAA\nb\tBB"), ('f', '&f()', 'FF'), ('f', '&f("z")', 'z'), ('c', '{uc "z"}', 'Z'), ('c', '{6 * 7}', '42'),
    ('a', '@a', '@a'), ('h', '%h', '%h'), ('f', '&f', '&f')).List;
my @letters = <s a h f c>;
law 'a one-letter adverb may be glued to Q, q or qq', rows((@letters X @kinds).map(*.List).List, 10), -> $row { my (@p, @w);
    for $row.list -> ($l, $k) { my ($of, $src, $val) = $k.list; @p.append: "Q{$l}[<$src>]", "Q:{$l}[<$src>]"; @w.append: "<{$l eq $of ?? $val !! $src}>" xx 2 }
    each-is(@p, @w) };
law 'Qb, qb, Qs:b and Q:b turn the escapes on, Qw splits, Qww also keeps quoted words together', (1 .. 20).list, -> $n { my $t = '\\n' x $n;
    each-is(("qb\"$t\"", "Qb\{$t\}", "Q:b\{$t\}", "Qs:b\{$t\}", "q:b'$t'", "qb'$t\\t'.chars"), ("\n" x $n, "\n" x $n, "\n" x $n, "\n" x $n, "\n" x $n, $n + 1)) };
law 'Qw, Q:w, Qww and Q:ww of words, quotes, a backslash and braces', rows(words-domain(:n(30)), 4), -> $row { my ($v, $w) = $row.list[0], $row.list[* - 1];
    each-is(("Qw[\"$v $w\" \\ \{1+1\}]", "Q:w[$v $w \\ \{1+1\}]", "Qww[\"$v $w\" \\ \{1+1\}]", "Q:ww['$v $w' $v]"), (("\"$v", "$w\"", '\\', '{1+1}'), ($v, $w, '\\', '{1+1}'), ("$v $w", '\\', '{1+1}'), ("$v $w", $v))) };
law 'two adverbs interpolate their two kinds and nothing else', rows((@letters.combinations(2) X @kinds).map(*.List).List, 15), -> $row { my (@p, @w);
    for $row.list -> ($two, $k) { my ($of, $src, $val) = $k.list; @p.append: "Q:$two[0]:$two[1]\[<$src>]", "q:$two[1]:$two[0]\[<$src>]"; @w.append: "<{$of eq $two.any ?? $val !! $src}>" xx 2 }
    each-is(@p, @w) };
law 'q:s:a with a scalar, an array and a hash side by side', int-lists(:n(40)), -> $l { my $s = 'str'; my @b = $l.list; my %g = foo => 'bar'; str-is(q:s:a'$s@b[]%g', $s ~ @b ~ '%g') };
law 'with :b, k backslashes before a sigil or brace leave half of them, and an odd one stops it', rows(((0 .. 5) X @kinds).map(*.List).List, 9), -> $row { my (@p, @w);
    for $row.list -> ($n, $k) { my ($of, $src, $val) = $k.list; my $bs = '\\' x $n; @p.append: "Q:{$of}:b/$bs$src/", "Q:b:{$of}/$bs$src/", "Q:b:s:a:h:f:c/$bs$src/"; @w.append: (('\\' x $n div 2) ~ ($n %% 2 ?? $val !! $src)) xx 3 }
    each-is(@p, @w) };
my @unknown = 'd', 'g' .. 'm', 'p', 's', 'u' .. 'w', 'y', 'z', 'A' .. 'M', 'O' .. 'W', 'Y', 'Z';
law 'with :b, a backslash before any other letter is refused', @unknown.flat.List, -> $c { throws-a({ EVAL "Q:b[\\$c]" }, X::Backslash::UnrecognizedSequence) };
law 'spaces may stand between the q, its adverbs and the delimiter', (|(('foo', ' '),), |pairs-of(words-domain(:n(20)), (' ', '  ', "\t", "\n").List, :n(40))).List, -> $w, $g {
    each-is(("q{$g}:w$g/\$$w $w/", "q{$g}:w /\$$w $w/", "qq{$g}:w{$g}[$w $w]", "Q{$g}:s{$g}:a[\$x \@a[] \%h<a>]", "q{$g}:words [$w b]"), (("\$$w", $w), ("\$$w", $w), ($w, $w), 'XX 1 2 3 %h<a>', ($w, 'b'))) };

# ---- quotes inside quotes ----
our $bar;
law '\\qq[...] inside single quotes interpolates, \\q:s{...} the scalars only, \\q/.../ nothing', strings(:n(40)).grep({ !.contains(any <] } / \\>) }).List, -> $v { $bar = $v;
    my @got = EVAL(Q<(q[$foo \qq[$bar]], '$foo \qq[$bar]', '$foo \qq[@a[]] %h{}', q[$foo \q:s{$bar @a[]}], q{$foo \q/$bar/}, '\qq[{1 + 1}]$bar')>);
    my @want = "\$foo $v", "\$foo $v", '$foo 1 2 3 %h{}', "\$foo $v @" ~ 'a[]', '$foo $bar', '2$bar';
    alike(@got, @want) };
law 'a quote in $( ) or in a subscript may be the quote around it', words-domain(:n(40)), -> $w { my %g = $w => 'v';
    ('$( )' => str-is("a$("[" ~ "$w" ~ "]")b", "a[$w]b"), 'subscript' => str-is("<%g{"$w"}>", '<v>'), 'method' => str-is("<$w.subst("$w", "$w$w")>", "<$w$w>")) };

# ---- words between « » ----
my @word-lists = lists-of((|words-domain(:n(20)), '5', '42', '2.5', '1e3').List, :n(60), :max(4)).grep(*.elems).List;
# Pieces written one after another without a space: a literal, or a value; never two literals together, nor a literal after $v,
# nor a block after a variable, which it would subscript.
my @glued = (^120).map({ my @p; for ^(1 + rnd(5)) { my $k = one-of(('lit', '$v', '@w[]', '{ $v }', '{21*2}').List); $k = '@w[]' if @p && ($k eq 'lit' && @p[* - 1] eq 'lit' | '$v' || $k.starts-with('{') && @p[* - 1] eq '$v' | '@w[]'); @p.push: $k }; (@p.List, one-of(@word-lists), one-of(@word-lists)) }).List;
law 'literals and values glued together inside « » are one flat list of the words of each', @glued, -> $p, $v-words, $w-words { my $v = $v-words.join(' '); my @w = $w-words.list; my $src = $p.map({ $_ eq 'lit' ?? 'zz' !! $_ }).join;
    my @plain = $p.map({ $_ eq 'lit' ?? 'zz' !! $_ eq '@w[]' ?? |@w !! $_ eq '{21*2}' ?? '42' !! |$v.words }); my @want = @plain.map({ val($_) });
    ('« »' => alike(EVAL("« $src »").List, @want.List), '<< >>' => alike(EVAL("<< $src >>").List, @want.List), 'qqww' => alike(EVAL("qqww[ $src ]").List, @plain.map(~*).List)) };
law 'one value inside « » or qqww is a List of its words, or the one word, but not a Slip', @word-lists, -> $l { my $v = $l.join(' '); my @w = $l.list; my $first = $l[0]; my sub args(**@p) { @p.elems };
    my @got := « $v », << $v >>, qqww{ $v }, « @w[] », << @w[] >>, qqww{ @w[] }, « { $v } », << { $v } >>, qqww[ { $v } ];
    ('no Slip' => so(@got.map({ $_ !~~ Slip }).all), 'List' => $l.elems == 1 || so(@got.map({ $_ ~~ List }).all), 'words' => so(@got.map({ .List.join(' ') eq $v }).all), 'elems' => so(@got.map({ .List.elems == $l.elems }).all),
     'one argument' => args(« $v ») == 1 && args(<< a b >>) == 1 && args(qqww{ $v }) == 1) };
law 'quotes inside « »: single ones do not interpolate, double ones do, and both keep the words together', @word-lists, -> $l { my $v = $l.join(' ');
    ("'\$v'" => alike(« a '$v' b », ('a', '$v', 'b')), 'mixed' => alike(« '$v' "$v" 'x y' z », ('$v', val($v), 'x y', 'z')), 'alone' => alike(« "$v" », val($v)),
     'among words' => alike(« a "$v" $v m '$v' z », ('a', val($v), |$v.words.map({ val($_) }), 'm', '$v', 'z'))) };
law 'a space beside a block or a value separates the words', (|(('see', 2),), |pairs-of(words-domain(:n(20)), (0 .. 99).list, :n(60))).List, -> $w, $n { my $v = $w;
    ('both sides' => alike(«1 see{$n}it 3», (<1>, 'see', val(~$n), 'it', <3>)), 'before' => alike(« $v {$n}», ($w, val(~$n))), 'after' => alike(«{$n} $v », (val(~$n), $w))) };
law 'comments inside « » and << >> are skipped', (|(('one', 'two'),), |pairs-of(words-domain(:n(20)), words-domain(:n(20)), :n(40))).List, -> $v, $w { my $want = "$v $w";
    each-is(("« $v #`[[[comment]]] $w ».join(' ')", "« $v #`«com ment» $w ».join(' ')", "<< $v #`<<comment>> $w >>.join(' ')", "« $v #comment $w\n $w ».join(' ')", "<< $v #comment $w\n $w >>.join(' ')", "« $v #`(a\nb) $w ».join(' ')"), $want xx 6) };
law 'a colon pair inside « » and << >> is a Pair among the words', (|(('p', 1), ('def', 1)), |pairs-of(words-domain(:n(20)).grep(* ne 'D' | 'U').List, (0 .. 99).list, :n(40))).List, -> $k, $n {
    each-is(("<<:{$k}($n)>>.List", "<<:{$k}($n) junk>>", "<<:$k>>.List", "<<a :!$k>>", "<<:{$k}<moose>>>.List", "«:{$k}($n) :$k»"),
        (($k => $n,), ($k => $n, 'junk'), ($k => True,), ('a', $k => False), ($k => 'moose',), ($k => $n, $k => True))) };
law 'a colon pair inside « » may have the key D or U, with a value, as anywhere', <D U>, -> $k { my $p = EVAL(":{$k}(1)"); alike($p, $k => 1) && alike(EVAL("<<:{$k}(1) junk>>"), ($p, 'junk')) };

# ---- which characters are quotes ----
my @curly = ('‘', '’'), ('‚', '’'), ('’', '’'), ('‚', '‘'), ('’', '‘'), ('“', '”'), ('„', '”'), ('”', '”'), ('„', '“'), ('”', '“'), ('｢', '｣');
my @marks = <‘ ’ ‚ “ ” „ ' " a b>;
law 'a curly quote ends at its own partner; ASCII quotes and those of other kinds are text inside', (|(|@curly.map({ ($_, ("'", '"', "'", '"')) })), |pairs-of(@curly, lists-of(@marks, :n(40)), :n(120))).List, -> $q, $l { my $mine = $q[0] eq any(<‘ ’ ‚>) ?? <‘ ’ ‚> !! <“ ” „>; my $s = 'x' ~ $l.grep({ $_ ne $mine.any }).join ~ 'x';
    str-is(EVAL("$q[0]$s$q[1]"), $s) };
law 'a curly quote is not closed by an ASCII one', pairs-of(@curly, <' ">, :n(40)), -> $q, $ascii { throws-a({ EVAL("$q[0]phooey$ascii") }, X::Comp) };
law 'qww takes words in any of these quotes as one word', rows((@curly X words-domain(:n(8))).map(*.List).List, 11), -> $row {
    alike(EVAL('qww<a ' ~ $row.map(-> ($q, $w) { "$q[0]b $w$q[1]" }).join(' ') ~ ' z>'), ('a', |$row.map(-> ($q, $w) { "b $w" }), 'z')) };
law 'two characters that are not a pair of brackets do not quote: the first must close it too', (("\x[2603]", "\x[2604]"), ('!', '?'), ('/', '\\'), ('|', '!'), ('[', ')'), ('<', ']'), ('«', '>'), ('✓', '✗')).List, -> $o, $c {
    ('q' => throws-a({ EVAL "q$o.$c" }), 'm' => throws-a({ EVAL "'abc' ~~ m$o.$c" }), 'same on both sides' => $o eq ('[', '<', '«').any || str-is(EVAL("q$o.$o"), '.')) };
law 'a bracket left open in q is an error', ('<' => '>', '[' => ']', '{' => '}', '(' => ')', '«' => '»').map({ (.key, .value) }).List, -> $o, $c {
    ('one' => throws-a({ EVAL "q $o $o $c" }, X::Comp), 'two' => throws-a({ EVAL "q $o a$o$o b$c $c" }, X::Comp), 'closed' => str-is(EVAL("q $o $o$c $c"), " $o$c ")) };

# ---- rx ----
law 'rx with any delimiter and any of its adverbs is a Regex', (('/', '/'), ('{', '}'), ('[', ']'), ('!', '!'), ('<', '>'), ('|', '|'), ('«', '»')).List, -> $o, $c { my @adverbs = '', ':i', ':ignorecase', ':s', ':sigspace';
    my @rx = all-of(@adverbs.map({ "rx$_$o" ~ "foo$c" })); ('type' => so(@rx.map({ $_ ~~ Regex }).all), 'matches' => so(@rx.map({ 'a foo' ~~ $_ }).all), 'case' => alike(@rx.map({ ?('FOO' ~~ $_) }).List, (False, True, True, False, False))) };
law 'rx with an unknown adverb, or one that belongs to m, is an error', <unknown foo g global x nth pos p c continue ov ex>, -> $a { throws-a({ EVAL "rx:$a" ~ '{foo}' }, X::Syntax::Regex::Adverb) };

done-laws;
