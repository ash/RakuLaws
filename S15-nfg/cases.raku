# Laws behind roast/S15-nfg/*.t with the strings those files use, and answers that were worked out by hand from the Unicode tables:
# every other file here compares two ways to get the same string, this one compares with lists of numbers.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub text(*@c) { Uni.new(|@c).Str }
my ($above, $below, $caron, $acute, $cgj) = 0x307, 0x323, 0x30C, 0x301, 0x34F;

# Change of case: the string, and the code points in NFD of it and of its uc, lc, tc and fc, with their number of characters.
my @cases =
    ((0x44, $below, $above), (0x44, $below, $above), 1, (0x64, $below, $above), 1, (0x44, $below, $above), 1, (0x64, $below, $above), 1),
    ((0x64, $below, $above), (0x44, $below, $above), 1, (0x64, $below, $above), 1, (0x44, $below, $above), 1, (0x64, $below, $above), 1),
    ((0x1F0, $below), (0x4A, $below, $caron), 1, (0x6A, $below, $caron), 1, (0x4A, $below, $caron), 1, (0x6A, $below, $caron), 1),
    ((0xFB00, $below), (0x46, $below, 0x46), 2, (0xFB00, $below), 1, (0x46, $below, 0x66), 2, (0x66, $below, 0x66), 2),
    ((0x61, $acute, $above), (0x41, $acute, $above), 1, (0x61, $acute, $above), 1, (0x41, $acute, $above), 1, (0x61, $acute, $above), 1),
    ((0xDF, $below), (0x53, $below, 0x53), 2, (0xDF, $below), 1, (0x53, $below, 0x73), 2, (0x73, $below, 0x73), 2);
law 'uc, lc, tc and fc of a letter with marks, by code points', @cases, -> @c { my $x = text(|@c[0]); my &is-it = -> $got, $codes, $n { alike($got.NFD.list.List, $codes.List) && equal($got.chars, $n) && ($got eq $x) === ($codes.List eqv text(|@c[0]).NFD.list.List) };
    ('one character' => equal($x.chars, 1), 'uc' => is-it($x.uc, @c[1], @c[2]), 'lc' => is-it($x.lc, @c[3], @c[4]), 'tc' => is-it($x.tc, @c[5], @c[6]), 'fc' => is-it($x.fc, @c[7], @c[8])) };
law 'a letter after prepended signs and before marks, in both cases', (0 .. 9).list, -> $n { my $p = "\c[ARABIC NUMBER SIGN]" x $n; my $e = "\c[COMBINING CARON]" x (9 - $n); alike("{$p}á$e".uc, "{$p}Á$e") && alike("{$p}Á$e".lc, "{$p}á$e") && equal("{$p}á$e".codes, 10) };

# How many characters.
my @marks = (), ($above,), ($below,), ($above, $below), ($cgj,), ($above, $cgj), ($cgj, $below), ($above, $cgj, $below), ($below, $above, $above), ($cgj, $cgj);
law 'a letter with marks and joiners is one character, whichever way it is made', (('o'.ord, 0x44, 0x64, 0x416) X @marks).List, -> ($l, $m) { my $s = $l.chr; $s ~= .chr for $m.list; ('from code points' => equal(text($l, |$m).chars, 1), 'joined' => equal($s.chars, 1), 'same' => same-str($s, text($l, |$m)), 'chrs' => equal(($l, |$m).chrs.chars, 1)) };
law 'the order of two marks of different classes does not matter', (0x44, 0x64, 0x6F, 0x41), -> $l { my ($a, $b, $c) = $l.chr, "\x0307", "\x0323"; alike($a ~ $b ~ $c, $a ~ $c ~ $b) && equal(($a ~ $b).chars, 1) && equal(($a ~ $b ~ $c).chars, 1) };
law 'letters joined with marks are as many characters', ((2 .. 6) X ("\x307", "\x323", "\x307\x323")).List, -> ($n, $m) { my @l = 'D' xx $n; my $j = @l.join($m); equal($j.chars, $n) && equal($j.NFD.elems, $n + ($n - 1) * $m.NFD.elems) };
law 'a character beside a line end', ("\xfacf", "\xfad0", "\xfad7", 'a', "a\r", "\x44\x307", "é"), -> $c { my $j = $c ~ "\n"; my @want = |$c.ords, 10; alike($j.NFC.list.List, @want.List) && equal($j.chars, $c.ends-with("\r") ?? $c.chars !! $c.chars + 1) && alike($c ~ "\na", ($c.comb, "\n", 'a').flat.join) };
my $act = "\c[COMBINING ACUTE ACCENT]";
law 'the code points of repeated marks joined to letters', (($act x 3 ~ 'a', (769, 769, 769, 97)), ('a' ~ $act x 3, (225, 769, 769)), ('a' x 2 ~ $act x 3, (97, 225, 769, 769)), ("a\r" ~ "\na", (97, 13, 10, 97)), ('e' ~ $act, (233,)), ('q' ~ $act x 2, (113, 769, 769))), -> ($s, $want) { alike($s.ords.List, $want) };

# From bytes, from a file and back.
my @bytes = ((68, 204, 135, 204, 163), 1), ((68, 204, 135, 204, 163, 68, 204, 135, 68, 204, 163), 3), ((13, 10), 1), ((101, 204, 129, 13, 10, 97), 3), ((240, 159, 135, 171, 240, 159, 135, 183), 1);
my $dir = $*TMPDIR.add("laws-nfg-cases-$*PID"); mkdir $dir; my $file = $dir.add('t');
law 'UTF-8 bytes, decoded and from a file, give whole characters', @bytes, -> ($b, $n) { my $s = buf8.new($b.list).decode('utf-8'); given open($file, :bin, :w) { .write(buf8.new($b.list)); .close }; my $t = slurp $file, enc => 'utf-8'; my $want = $b.list.grep(13) ?? $s.subst("\r\n", "\n", :g) !! $s;
    ('decode' => equal($s.chars, $n), 'slurp' => equal($t.chars, $n) && same-str($t, $want), 'bytes again' => $s.encode('utf-8').decode('utf-8') eq $s) };
law 'UTF-16 units give whole characters', (((68, 775, 803), 1), ((68, 775, 803, 68, 775, 68, 803), 3), ((0xD83C, 0xDDEB, 0xD83C, 0xDDF7), 1), ((101, 769, 97), 2)), -> ($u, $n) { my $s = buf16.new($u.list).decode('utf-16'); equal($s.chars, $n) && same-str($s.encode('utf-16').decode('utf-16'), $s) };
law 'a letter with marks and a bare one after it go through encode and back', (<utf-8 utf-16> X ('D', 'a', 'é')).List, -> ($enc, $l) { my $s = "$l\c[COMBINING DOT ABOVE]\c[COMBINING DOT BELOW]$l"; my $t = $s.encode($enc).decode($enc); equal($t.chars, 2) && same-str($t, $s) };
law 'a line end written in each encoding is two bytes and one character', <utf-8 ascii latin-1 windows-1252>, -> $enc { my $b = "\r\n".encode($enc); my $s = $b.decode($enc); given open($file, :w, :$enc) { .print: "goat\r\nboat\r\n"; .close }; my $r = do given open($file, :r, :bin) { my $x = .read(12).decode($enc); .close; $x };
    ('encoded' => alike($b.list.List, (0x0D, 0x0A)), 'decoded' => equal($s.chars, 1) && same-str($s, "\r\n"), 'file' => equal($file.s, 12) && equal($r.chars, 10) && same-str($r, "goat\r\nboat\r\n")) };
try unlink $file; try rmdir $dir;

# Long strings, many marks.
law 'a long Uni of letters with two marks', (10, 100, 1000, 10000), -> $n { my $s = Uni.new((flat (0x44, $above, $below) xx $n)).Str; equal($s.chars, $n) && equal($s.NFC.codes, 2 * $n) && alike($s.NFC.list.tail(2).List, (0x1E0C, 0x307)) };
my $zalgo = "N̴͔̈F̷͚́G̶͔̈́ ̷̃͜i̴̡͘s̴̰͘ ̶̫̉a̵̬͆w̴̢͒ę̴̏s̴̱̋o̴̫̓m̸̜͐e̶̥̋";
law 'a string with many marks: its characters and its length in every form', (('chars', 14), ('NFC', 56), ('NFD', 57), ('NFKC', 56), ('NFKD', 57)), -> ($f, $n) { equal($f eq 'chars' ?? $zalgo.chars !! $zalgo."$f"().elems, $n) };

# Regexes see characters.
my $Dd = text(0x44, $below, $above, 0x64, $below, $above);
my @matches = (/^..$/, True), (/^....$/, False), (/^......$/, False), (/^\w\w$/, True), (/^\w+$/, True), (/<[Dd]>/, False), (/<[D..d]>/, False), (/<[\x1E0C\x1E0D]>/, False), (/<[\x1E0C..\x1E0D]>/, False), (/^<:Lu><:Ll>$/, True), (/^<:L>+$/, True), (/^<:Ll>/, False);
law 'a pattern against two letters with marks',    @matches, -> ($r, $want) { my $m = $Dd ~~ $r; ?$m === $want && (!$want || equal($m.chars, 2)) };

# On several threads at once (last, because a crash would take the other laws with it).
# The numbers are drawn here and not in the threads: rnd is not made for several at once.
my @lists = (^8).map({ (^5).map({ 800 + rnd(51) }).eager.List }).eager.List;
law 'four threads each make the same 2000 strings', (@lists[0 .. 3], @lists[4 .. 7]), -> $l { my @p = $l.map(-> $c { start ((Uni.new(|$c) xx 2000)>>.Str).List }); await Promise.anyof(Promise.allof(@p), Promise.in(20)); so((^4).map({ @p[$_].status === Kept && @p[$_].result.elems == 2000 && so(@p[$_].result.map(* eq text(|$l[$_])).all) }).all) };

done-laws;
