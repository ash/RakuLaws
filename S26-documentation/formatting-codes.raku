# Laws behind roast/S26-documentation/08-formattingcodes.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# What a paragraph with the given text holds.
sub parts(Str $text) { (EVAL "\n=pod $text\n\n\$=pod")[0].contents[0].contents }
sub tree($p) { $p ~~ Pod::FormattingCode ?? $p.type ~ '(' ~ $p.contents.map(&tree).join ~ ')' !! ~$p }
sub text($p) { $p ~~ Str ?? $p !! $p.contents.map(&text).join }

sub word { (^(1 + rnd(6))).map({ one-of(['a' .. 'z']) }).join }
sub words($n) { (^(1 + rnd($n))).map({ word }).join(' ') }
my @nesting = <B I U K T R N>;               # codes that may hold other codes
my @words = (^80).map({ words(4) }).List;

law 'X<text> is a FormattingCode of type X with that text', pairs-of(flat(@nesting, 'C', 'S', 'H', 'J').List, @words, :n(100)), -> $c, $w { my $p = parts("$c\<$w>");
    ('one part' => equal($p.elems, 1), 'class' => $p[0] ~~ Pod::FormattingCode, 'type' => $p[0] ~~ Pod::FormattingCode && same-str($p[0].type, $c), 'text' => same-str(text($p[0]), $w)) };
law 'the text around a code stays, with its spaces', triples-of(@words, @nesting, @words, :n(80)), -> $a, $c, $b { my $p = parts("$a $c\<$b> $a, x");
    ('parts' => equal($p.elems, 3), 'before' => same-str(~$p[0], "$a "), 'after' => same-str(~$p[2], " $a, x"), 'code' => same-str(tree($p[1]), "{$c}($b)")) };

# Codes in codes, to any depth: a list of strings and (code, list).
sub inline($depth) { (^(1 + rnd(3))).map({ $depth && rnd(2) ?? (one-of(@nesting), inline($depth - 1)).List !! word() ~ ' ' }).eager.List }
sub source($l, $open = '<', $close = '>') { $l.map({ $_ ~~ Str ?? $_ !! .[0] ~ $open ~ source(.[1], $open, $close) ~ $close }).join }
sub model($l) { $l.map({ $_ ~~ Str ?? $_ !! "{.[0]}({model(.[1])})" }).join }
sub plain($l) { $l.map({ $_ ~~ Str ?? $_ !! plain(.[1]) }).join }
my @inline = (^120).map({ ("x ", |inline(3), "y").List.item }).List;
law 'codes nest to any depth',                      @inline, -> $l { same-str(parts(source($l)).map(&tree).join, model($l)) };
law 'and leave the text as it is without them',     @inline, -> $l { same-str(parts(source($l)).map(&text).join, plain($l)) };
law '« » does what < > does',                       @inline, -> $l { same-str(parts(source($l, '«', '»')).map(&tree).join, model($l)) };
law 'codes next to each other stay apart',          lists-of(@nesting, :n(50), :max(6)).grep(*.elems).List, -> $l { alike(parts($l.map({ "$_\<a>" }).join).map(*.type).List, $l.List) };

# C and V do not look inside.
law 'a code inside C<> is text',                    pairs-of(@nesting, @words, :n(50)), -> $c, $w { same-str(parts("C\<$c\<$w>>").map(&tree).join, "C($c\<$w>)") };
law 'V<> gives its text as written and no code',    @inline, -> $l { my $p = parts("V\<{source($l)}>"); same-str($p.join, source($l)) && so($p.all ~~ Str) };
law 'angles that balance are text inside C<>',      pairs-of(@words, @words, :n(40)), -> $a, $b { same-str(parts("C\<$a\<$b> $a>").map(&tree).join, "C($a\<$b> $a)") };
law 'C<< >> holds angles that do not balance',      pairs-of(@words, ('<', '>', '->', '<=', 'a > b'), :n(40)), -> $w, $x { same-str(text(parts("C\<\< $w $x $w >>")[0]).trim, "$w $x $w") };
law 'the text of C<> is verbatim, also the space at its start', @words.head(30), -> $w { same-str(text(parts("C\< $w >")[0]), " $w ") };
law 'angles without a capital letter before them are text', pairs-of(@words, ('a < b', 'a > b', 'b<c>', '<x>', '3 <= 4', '->', '1<2>'), :n(40)), -> $w, $t { my $p = parts("$w $t $w"); same-str($p.join, "$w $t $w") && equal($p.elems, 1) };

# E<>: a character by its number, its name or its HTML entity.
my @chars = flat 0x41 .. 0x5A, 0xA1, 0xE9, 0x3BB, 0x20AC, 0x65E5, 0x1F42A, 0x1D11E;
sub e($what) { parts("E\<$what>")[0].contents.join }
law 'E<n> is the character with code n, in any radix', @chars, -> $c { my $want = $c.chr;
    ('decimal' => same-str(e($c), $want), '0x' => same-str(e('0x' ~ $c.base(16)), $want), '0o' => same-str(e('0o' ~ $c.base(8)), $want), '0b' => same-str(e('0b' ~ $c.base(2)), $want), '0d' => same-str(e("0d$c"), $want)) };
law 'E<NAME> is the character of that name',        @chars, -> $c { same-str(e($c.chr.uniname), $c.chr) };
law 'E<entity> is what HTML means by it',           (amp => '&', lt => '<', gt => '>', quot => '"', Assign => '≔', sup2 => '²', alpha => 'α', Omega => 'Ω', eacute => 'é', hellip => '…', laquo => '«', raquo => '»', euro => '€', copy => '©', nbsp => "\xA0").list, -> $p {
    same-str(e($p.key), $p.value) };
law 'E<> with several, divided by ;, is all of them', lists-of(@chars, :n(50), :max(5)).grep(*.elems).List, -> $l { my $p = parts('E<' ~ $l.join(';') ~ '>')[0];
    ('text' => same-str($p.contents.join, $l.chrs), 'meta' => alike($p.meta.map(*.Str).List, $l.map(*.Str).List)) };
law 'the meta of E<> is what was written',          @chars, -> $c { alike(parts("E\<0x{$c.base(16)}>")[0].meta.map(*.Str).List, ('0x' ~ $c.base(16),)) };

# L, X and D: a text and something about it.
law 'L<text|target> has the text as contents and the target as meta', pairs-of(@words, ('http://raku.org/a?b=c', '#anchor', '/type/Int', 'a b'), :n(50)), -> $w, $u { my $p = parts("L\<$w|$u>")[0];
    ('type' => same-str($p.type, 'L'), 'text' => same-str($p.contents.join, $w), 'target' => same-str($p.meta.join, $u)) };
law 'the text of a link may hold codes',            pairs-of(@inline, ('a', 'http://raku.org'), :n(50)), -> $l, $u { my $p = parts("L\<{source($l)}|$u>")[0]; same-str($p.contents.map(&tree).join, model($l)) && same-str($p.meta.join, $u) };
law 'L<target> alone has it as contents and no meta', ('http://raku.org', '#a', 'x'), -> $u { my $p = parts("L\<$u>")[0]; same-str($p.contents.join, $u) && equal($p.meta.elems, 0) };
law 'D<term|synonym;synonym> has the synonyms as meta', pairs-of(@words, lists-of(@words, :n(40), :max(3)).grep(*.elems), :n(50)), -> $w, $l { my $p = parts("D\<$w|{$l.join(';')}>")[0]; same-str($p.contents.join, $w) && alike($p.meta.map(*.Str).List, $l.List) };
law 'X<text|a,b;c> has a list of entries as meta, each a list of levels', pairs-of(@words, lists-of(lists-of((^20).map({ word }), :n(30), :max(3)).grep(*.elems).eager.List, :n(30), :max(3)).grep(*.elems), :n(60)), -> $w, $l {
    my $p = parts("X\<$w|{$l.map(*.join(',')).join(';')}>")[0]; same-str($p.contents.join, $w) && alike($p.meta.map({ .map(*.Str).List }).List, $l.map(*.List).List) };
law 'X<|entry> has no contents',                    @words.head(20), -> $w { my $p = parts("X\<|$w>")[0]; same-str($p.contents.join, '') && same-str($p.meta.map(*.list.Slip).join, $w) };

# The same codes in the other places that hold text.
law 'codes are read in headings, items and table-free blocks alike', pairs-of(('head1', 'head3', 'item', 'item2', 'para', 'Foo'), @inline, :n(60)), -> $k, $l {
    same-str((EVAL "\n=$k {source($l)}\n\n\$=pod")[0].contents[0].contents.map(&tree).join, model($l)) };
law 'a code may go on over a line end',             pairs-of(@nesting, @words, :n(30)), -> $c, $w { same-str(parts("a $c\<$w\n$w> b").map(&tree).join, "a {$c}($w $w) b") };

table 'codes', ('B<>', 'B< a >', 'B<<a>>', 'B<< a >>', 'B<<<a>>>', 'C<< a >>', 'C<<a>>', 'C«a»', 'E<nosuch>', 'E<>', 'E<0x41;amp>', 'L<a|b|c>', 'L<|b>', 'L<a|>', 'X<a|b>', 'X<a|b,c>', 'X<a|b,c;d>', 'X<a>', 'X<|a>', 'D<a|b;c>', 'D<a>', 'Z<a b>',
    'S<a   b>', 'V<a  b>', 'V<B<a>>', 'M<a:b>', 'M<a>', 'P<a:b>', 'A<a>', 'Q<a>', 'B<a', 'B <a>', 'aB<c>', 'B<a> B<b>', 'B<a>B<b>', 'G<a>', 'W<a>', 'F<a>', 'O<a>', 'Y<a>', 'B<a < b>', 'B[a]', 'B(a)'),
    -> $t { parts($t).map({ $_ ~~ Str ?? .raku !! "{.type}:{.contents.map({ $_ ~~ Str ?? .raku !! tree($_) }).join(',')}:{.meta.raku}" }).join(' ') };

done-laws;
