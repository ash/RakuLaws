# Laws behind roast/S15-string-types/*.t: the string of Roast itself, with its code points written out by hand.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $s = "\x[1E9B]\x[323]";
law 'a letter with two marks is one character, and each form has the code points Unicode says', ((NFC, (0x1E9B, 0x323)), (NFD, (0x17F, 0x323, 0x307)), (NFKC, (0x1E69,)), (NFKD, (0x73, 0x323, 0x307))), -> \form, @codes { my $n = $s."{form.^name}"();
    ('type' => $n.WHAT === form, 'codes' => alike($n.list.List, @codes) && equal($n.codes, +@codes), 'text' => same-str($n.Str, form ~~ any(NFC, NFD) ?? $s !! "\x[1E69]"), 'Str' => $s.WHAT === Str && equal($s.chars, 1) && equal($s.ord, 0x1E9B) && equal($s.codes, 2)) };
law 'the raku of a Uni is upper case hex in a call of new, its gist in angle brackets', (((0x44, 0x307, 0x323), 'Uni.new(0x0044, 0x0307, 0x0323)', 'Uni:0x<0044 0307 0323>'), ((0x1F468,), 'Uni.new(0x1f468)', 'Uni:0x<1f468>'), ((0xAB, 0x6F), 'Uni.new(0x00ab, 0x006f)', 'Uni:0x<00ab 006f>')), -> @c, $raku, $gist { my $u = Uni.new(|@c); same-str($u.raku, $raku) && same-str($u.gist, $gist) };
law 'Uni(n) is a Uni of that one code point, and compares as one', pairs-of((97, 98, 0x307, 0x1F468), (97, 98, 0x307, 0x1F468)), -> $a, $b { my ($x, $y) = Uni($a), Uni($b); ('type' => $x.WHAT === Uni && alike($x.list.List, ($a,)), 'cmp' => ($x cmp $y) === ($a <=> $b), '~~' => ($x ~~ $y) === ($a == $b)) };

done-laws;
