# Laws behind roast/S32-str/uc.t, lc.t, tc.t, tclc.t, fc.t, capitalize.t, samecase.t and samemark.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @s = strings;
my @a = ascii-strings;
my @w = words-domain;

law 'uc is idempotent',                      @s, -> $x { same-str($x.uc.uc, $x.uc) };
law 'lc is idempotent',                      @s, -> $x { same-str($x.lc.lc, $x.lc) };
law 'fc is idempotent',                      @s, -> $x { same-str($x.fc.fc, $x.fc) };
law 'tc is idempotent',                      @s, -> $x { same-str($x.tc.tc, $x.tc) };
law 'tclc is idempotent',                    @s, -> $x { same-str($x.tclc.tclc, $x.tclc) };
law 'uc after lc after uc is uc',            @s, -> $x { same-str($x.uc.lc.uc, $x.uc) };
law 'fc does not see case',                  @s, -> $x {
    ('uc' => same-str($x.uc.fc, $x.fc), 'lc' => same-str($x.lc.fc, $x.fc), 'tc' => same-str($x.tc.fc, $x.fc)) };
law 'the subs agree with the methods',       @s, -> $x {
    ('uc' => same-str(uc($x), $x.uc), 'lc' => same-str(lc($x), $x.lc), 'tc' => same-str(tc($x), $x.tc),
     'tclc' => same-str(tclc($x), $x.tclc), 'wordcase' => same-str(wordcase($x), $x.wordcase)) };
law 'the sub fc agrees with the method',     @s, -> $x { same-str(fc($x), $x.fc) };
law 'every case routine returns a Str',      @s, -> $x {
    ('uc' => $x.uc ~~ Str, 'lc' => $x.lc ~~ Str, 'tc' => $x.tc ~~ Str, 'fc' => $x.fc ~~ Str,
     'tclc' => $x.tclc ~~ Str, 'wordcase' => $x.wordcase ~~ Str) };
law 'case routines leave their invocant alone', @s, -> $x { my $y = $x; my $before = $y.ords.List;
    $y.uc; $y.lc; $y.tc; $y.fc; $y.tclc; $y.wordcase; alike($y.ords.List, $before) };
law 'uc, lc and fc go through concatenation', pairs-of(@w, @w), -> $a, $b {
    ('uc' => same-str(($a ~ $b).uc, $a.uc ~ $b.uc), 'lc' => same-str(($a ~ $b).lc, $a.lc ~ $b.lc),
     'fc' => same-str(($a ~ $b).fc, $a.fc ~ $b.fc)) };
law 'uc and lc work character by character',  @s, -> $x {
    ('uc' => same-str($x.uc, $x.comb.map(*.uc).join), 'lc' => same-str($x.lc, $x.comb.map(*.lc).join)) };
law 'tc is tc of the first character and the rest as it was', @s, -> $x {
    same-str($x.tc, $x.substr(0, 1).tc ~ $x.comb.skip(1).join) };
law 'tclc is tc of the first character and lc of the rest',   @s, -> $x {
    same-str($x.tclc, $x.substr(0, 1).tc ~ $x.comb.skip(1).join.lc) };
law 'tclc is tc of lc',                      @s, -> $x { same-str($x.tclc, $x.lc.tc) };

# ASCII, where every answer is known without Unicode tables.
sub ascii-uc($x) { $x.trans(['a'..'z'] => ['A'..'Z']) }
sub ascii-lc($x) { $x.trans(['A'..'Z'] => ['a'..'z']) }
law 'ASCII: uc and lc move letters by 32 and nothing else', @a, -> $x {
    ('uc' => same-str($x.uc, $x.ords.map({ 97 <= $_ <= 122 ?? $_ - 32 !! $_ }).chrs),
     'lc' => same-str($x.lc, $x.ords.map({ 65 <= $_ <= 90 ?? $_ + 32 !! $_ }).chrs)) };
law 'ASCII: uc and lc are what trans does',  @a, -> $x {
    ('uc' => same-str($x.uc, ascii-uc($x)), 'lc' => same-str($x.lc, ascii-lc($x))) };
law 'ASCII: case routines keep the length',  @a, -> $x {
    ('uc' => equal($x.uc.chars, $x.chars), 'lc' => equal($x.lc.chars, $x.chars), 'fc' => equal($x.fc.chars, $x.chars),
     'tc' => equal($x.tc.chars, $x.chars), 'wordcase' => equal($x.wordcase.chars, $x.chars)) };
law 'ASCII: fc is lc',                       @a, -> $x { same-str($x.fc, $x.lc) };
law 'ASCII: lc of uc is lc, uc of lc is uc', @a, -> $x {
    ('lc' => same-str($x.uc.lc, $x.lc), 'uc' => same-str($x.lc.uc, $x.uc)) };
law 'ASCII: equal under fc is equal under uc and under lc', pairs-of(@a, @a), -> $x, $y {
    my $z = rnd(2) ?? $x.uc !! $y;
    ($x.fc eq $z.fc) == ($x.uc eq $z.uc) && ($x.fc eq $z.fc) == ($x.lc eq $z.lc) };

# wordcase (it was called capitalize)
law 'wordcase is idempotent',                @s, -> $x { same-str($x.wordcase.wordcase, $x.wordcase) };
law 'wordcase only changes case',            @s, -> $x { same-str($x.wordcase.fc, $x.fc) };
law 'wordcase of words is tclc of each word', lists-of(@w), -> @l {
    same-str(@l.join(' ').wordcase, @l.map(*.tclc).join(' ')) };
law 'wordcase keeps the spaces between words', lists-of(@w, :max(4)), -> @l { my $sep = ' ' x (1 + @l.elems);
    same-str(@l.join($sep).wordcase, @l.map(*.tclc).join($sep)) };
law 'wordcase is tclc of each word: a letter and the word characters after it, with - or \' inside', (flat @s, "it's", 'a-b c_d', "o'neil mc-donald", 'g--M', '3X', 'x𝄞y', "don't-stop", '€hAJiq', '_U4O', '4_VZi'), -> $x {
    same-str($x.wordcase, $x.subst(/ [ <:L> \w* ]+ % <[ \- ' ]> /, { tclc ~$/ }, :g)) };
law 'wordcase takes another filter, and a condition on the words', @s, -> $x {
    ('filter' => same-str($x.wordcase(:filter(&uc)), $x.subst(/ [ <:L> \w* ]+ % <[ \- ' ]> /, { uc ~$/ }, :g)),
     'where' => same-str($x.wordcase(:where({ .chars > 3 })), $x.subst(/ [ <:L> \w* ]+ % <[ \- ' ]> /, { $/.chars > 3 ?? tclc ~$/ !! ~$/ }, :g))) };
law 'wordcase of one word is tclc',          @w, -> $x { same-str($x.wordcase, $x.tclc) };
law 'wordcase does not care about the case it is given', @a, -> $x {
    ('uc' => same-str($x.uc.wordcase, $x.wordcase), 'lc' => same-str($x.lc.wordcase, $x.wordcase)) };

# samecase
law 'samecase with itself changes nothing',  @a, -> $x { same-str($x.samecase($x), $x) };
law 'samecase with an upper-case pattern is uc, with a lower-case one lc', @a, -> $x { my $n = $x.chars max 1;
    ('uc' => same-str($x.samecase('A' x $n), $x.uc), 'lc' => same-str($x.samecase('a' x $n), $x.lc)) };
law 'samecase gives the case of the pattern', pairs-of(@w, @w), -> $x, $p { my $y = $x.lc.samecase($x);
    my $q = ($p x 9).substr(0, $x.chars);
    ('back' => same-str($y, $x), 'pattern' => same-str($x.samecase($q).samecase($x), $x),
     'takes' => same-str($q.lc.samecase($q), $q)) };
law 'a short pattern goes on with its last character', pairs-of(@a, ('a', 'A', 'xY', 'Xy', 'abC')), -> $x, $p {
    same-str($x.samecase($p), $x.samecase($p ~ $p.substr(*-1) x $x.chars)) };
law 'samecase only changes case',            pairs-of(@a, @a), -> $x, $p {
    ('fc' => same-str($x.samecase($p).fc, $x.fc), 'chars' => equal($x.samecase($p).chars, $x.chars),
     'sub' => same-str(samecase($x, $p), $x.samecase($p))) };
law 'the pattern may be in any script',      pairs-of(@s, ('é', 'ж', 'λ', 'ß', 'É', 'Ж', 'Λ')), -> $x, $p {
    same-str($x.samecase($p), $p eq $p.lc ?? $x.lc !! $x.uc) };
law 'a pattern character without case leaves the case alone', pairs-of(@s, ('1', ' ', '-', '日', '€')), -> $x, $p {
    same-str($x.samecase($p), $x) && same-str($x.samecase('A' ~ $p), $x.substr(0, 1).uc ~ $x.comb.skip(1).join) };
law 'samecase with the empty pattern changes nothing', @s, -> $x { same-str($x.samecase(''), $x) };

# samemark
my @marked = flat 'zoo', 'ŏôō', 'tëxt', 'thiș', 'Àé', "e\x[301]", 'ñ', '', (^60).map({ (^rnd(7)).map({ one-of(<a e o u z à é ô ü ñ ő E Ö>) }).join });
sub bare($x) { $x.samemark('a') }
law 'samemark with itself changes nothing',  @marked, -> $x { same-str($x.samemark($x), $x) };
law 'samemark with an unmarked pattern strips the marks', pairs-of(@marked, @a.grep(*.chars)), -> $x, $p {
    same-str($x.samemark($p), $x.NFD.grep({ uniprop($_, 'General_Category') ne 'Mn' }).map(*.chr).join) };
law 'samemark keeps the number of characters and the base letters', pairs-of(@marked, @marked), -> $x, $p {
    ('chars' => equal($x.samemark($p).chars, $x.chars), 'base' => same-str(bare($x.samemark($p)), bare($x)),
     'sub' => same-str(samemark($x, $p), $x.samemark($p))) };
law 'samemark takes the marks of the pattern', pairs-of(@marked, @marked), -> $x, $p {
    my $q = ($p ~ 'a' x $x.chars).substr(0, $x.chars);
    same-str($q.samemark($x).samemark($q), $q) };
law 'samemark with the empty pattern changes nothing', @marked, -> $x { same-str($x.samemark(''), $x) };
law 'samemark does not see marks already there', pairs-of(@marked, @marked.grep(*.chars)), -> $x, $p {
    same-str(bare($x).samemark($p), $x.samemark($p)) };

table 'uc',       @s, -> $x { $x.uc };
table 'lc',       @s, -> $x { $x.lc };
table 'tc',       @s, -> $x { $x.tc };
table 'tclc',     @s, -> $x { $x.tclc };
table 'fc',       @s, -> $x { $x.fc };
table 'wordcase', (flat @s, "it's", 'a-b c_d', "o'neil mc-donald", 'ǆ ǆ', "tab\tseparated"), -> $x { $x.wordcase };
table 'samecase', pairs-of(@s, @s, :n(100)), -> $x, $p { $x.samecase($p) };
table 'samemark', pairs-of(@marked, @marked, :n(100)), -> $x, $p { $x.samemark($p) };

done-laws;
