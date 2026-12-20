# Laws behind roast/S02-types/bool.t, parsing-bool.t, version.t, unicode.t and instants-and-durations.t, the small
# parts bool.raku, version.raku and instant.raku leave out.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @values = (42, 0, 'RT', '', 'x', 2.5, 0e0, (1, 2), [], True, False).List;

# Bool.
law 'a value but True or but False has that truth and is otherwise the same', @values.grep(* !~~ Bool).List, -> $v { my $t = $v but True; my $f = $v but False; my $u = $v but Bool::True; my $g = $v but Bool::False;
    ('true' => ?$t === True && ?$u === True && !$t === False, 'false' => ?$f === False && ?$g === False && !$f === True, 'the value' => same-str(~$t, ~$v) && same-str(~$f, ~$v) && $t ~~ $v.WHAT && ($v !~~ Numeric || $t == $v && $f == $v)) };
law 'roll of Bool gives both values, and never anything else', (100, 200, 300).List, -> $n { my @a = Bool.roll($n); @a == $n && ?@a.grep({ $_ }) && ?@a.grep({ !$_ }) && so(@a.map({ $_ === True || $_ === False }).all) };
law 'Bool.roll(*) never runs out',       (10, 50, 200).List, -> $n { my @a = Bool.roll(*)[^$n]; equal(@a.elems, $n) && so(@a.map({ .WHAT === Bool && .defined }).all) && equal(Bool.roll(*).head($n).elems, $n) };
law 'the type Bool is an Int, and false', (1,), -> $ { (Bool ~~ Int) === True && same(?Bool, False) && same(so(Bool), False) && same(!Bool, True) && same(not(Bool), True) };
law 'and, or, && and || called by name: one argument is itself, none the value that changes nothing', @values, -> $v { ('and' => same(infix:<and>($v), $v) && same(infix:<&&>($v), $v), 'or' => same(infix:<or>($v), $v) && same(infix:<||>($v), $v), 'nothing' => infix:<and>() === True && infix:<&&>() === True && infix:<or>() === False && infix:<||>() === False) };
law '[or] and [and] of one thing are that thing, of nothing False and True', @values, -> $v { my $or = [or] $v; my $and = [and] $v; my $none = [or]; my $all = [and]; my $or2 = [||] (); my $and2 = [&&] (); same($or, $v<>) && same($and, $v<>) && $none === False && $all === True && $or2 === False && $and2 === True };
law 'a comparison before || gives a Bool, native or not', (-3 .. 3).list, -> $n { my int $i = $n; my $x = ((($i) < 1) || 3); my $y = (($n < 1) || 3); my $z = (((my int $ = 0) < 1) || 3); $x === ($n < 1 ?? True !! 3) && $y === $x && $z === True };
law 'no Bool can be made with new',      (Bool, True, False).List, -> \t { throws-a({ t.new }, X::Constructor::BadType) };
law 'or takes the first true operand, False written either way', @values, -> $v { my $a = (try { $v or Bool::False }); my $b = (try { Bool::False or $v }); my $c = (try { $v or False }); my $d = (try { False or $v }); ?$v ?? same($a, $v) && same($b, $v) && same($c, $v) && same($d, $v) !! $a === False && same($b, $v) && $c === False && same($d, $v) };

# Version.
law 'the versions of the language are newer than v2, whatever letter or star comes after the 6', ('6', '6.*', |('a' .. 'z').map({ "6.$_" }), |('c' .. 'zz').map({ "6.$_" })).List, -> $s { my $v = Version.new($s); ($v cmp v2) === More && (v2 cmp $v) === Less };
law 'the versions written out, too',     (v6, v6.c, v6.d, v6.*).List, -> $v { ($v cmp v2) === More && (v2 cmp $v) === Less && $v > v2 };

# Characters and code points.
my @marks = (0x300, 0x301, 0x307, 0x323, 0x308, 0x330).List;
law 'a letter with any marks is one character, and counts its code points after composing', pairs-of((<C A e o z>).List, lists-of(@marks, :n(60), :max(4)).map(*.List).List, :n(200)), -> $c, $m { my $s = ($c.ord, |$m)».chr.join; $s = Uni.new($c.ord, |$m).Str; equal($s.chars, 1) && equal($s.codes, Uni.new($c.ord, |$m).NFC.elems) };
law 'marks that compose with nothing stay code points', ("\x[0043,0323]", "q\x[0301]", "x\x[0330,0301]").List, -> $s { equal($s.chars, 1) && equal($s.codes, $s.ords.elems) && equal($s.codes, $s eq "x\x[0330,0301]" ?? 3 !! 2) };
law 'a letter written with its marks or composed by name is one character', (1,), -> $ { equal("\c[LATIN CAPITAL LETTER A WITH DOT ABOVE, COMBINING DOT BELOW]".chars, 1) && equal("\c[LATIN CAPITAL LETTER A, COMBINING DOT ABOVE, COMBINING DOT BELOW]".chars, 1) && "\c[LATIN CAPITAL LETTER A WITH DOT ABOVE, COMBINING DOT BELOW]" eq "\c[LATIN CAPITAL LETTER A, COMBINING DOT ABOVE, COMBINING DOT BELOW]" };
law 'a carriage return and a line feed are one character and two code points', words-domain(:n(40)), -> $w { my $s = $w ~ "\r\n" ~ 'bar'; equal($s.codes, $w.codes + 5) && equal($s.chars, $w.chars + 4) && equal("\r\n".codes, 2) };

# Instant.
law 'an Instant as an Instant is itself', (0, 1, 1e9.Int, 1.5).List, -> $s { my $i = Instant.from-posix($s); $i.Instant === $i && now.Instant.WHAT === Instant && now.Instant.defined && Instant.Instant === Instant && !Instant.Instant.defined };

done-laws;
