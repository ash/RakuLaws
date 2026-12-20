# Laws behind roast/S29-conversions/hash.t and ord_and_chr.t
# The round trips of ord, ords, chr and chrs are in S32-str/chars.raku; here is what those leave out.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# hash()
my @keys = 'a' .. 'h';
my @pairs = (^120).map({ (^rnd(7)).map(-> $ { one-of(@keys) => rnd(20) }).eager.List.item }).List;
sub expected($l) { my %h; %h{.key} = .value for @$l; %h }
law 'hash of pairs is the hash of those pairs, the last of a key winning', @pairs, -> $l { my %want := expected($l);
    ('sub' => alike(hash(|$l), %want), 'a list' => alike(hash($l.List), %want), 'method' => alike($l.List.hash, %want), '%()' => alike(%($l.List), %want)) };
law 'hash of keys and values takes them two by two', @pairs, -> $l { my %want := expected($l); my @kv = $l.map({ |(.key, .value) });
    ('sub' => alike(hash(|@kv), %want), 'method' => alike(@kv.hash, %want), 'zip' => alike(flat($l.map(*.key) Z $l.map(*.value)).hash, %want)) };
law 'hash of an odd number of values is an error', (1, 3, 5, 7), -> $n { throws-a({ hash(1 .. $n) }, X::Hash::Store::OddNumber) };
law 'hash() is a new empty Hash, and false',       (^5).list, -> $ { 'foo' ~~ /foo/; my $h = hash(); $h ~~ Hash && equal($h.elems, 0) && !$h && !($h === hash()) };
law 'hash of a hash has the same pairs and is a hash', @pairs, -> $l { my %h := expected($l); alike(hash(%h), %h) && alike(%h.hash, %h) && equal(%h.hash.elems, %h.elems) };
law 'hash copies its values',                      @pairs.grep(*.elems).List, -> $l { my %h := expected($l); my $k = $l[0].key; my %c = hash(%h); %c{$k} = 'new'; equal(%h{$k}, expected($l){$k}) };

# chr and ord
my @code = flat 0 .. 31, 0x7F, 0xA0, 0x378, 0xFFFE, 0xFFFF, 0x2FFFE, 0x2FFFF, 0x10FFFD, 0x10FFFE, 0x10FFFF, (^80).map({ rnd(0xD800) }).grep({ .chr.NFC[0] == $_ }), (^80).map({ 0xE000 + rnd(0x102000) }).grep({ .chr.NFC[0] == $_ });
law 'ord undoes chr for controls, noncharacters and unassigned codes too', @code, -> $c { same($c.chr.ord, $c) && same(ord(chr($c)), $c) };
law 'chr of a code out of range is an error',      (-1, -100, 0x10FFFF + 1, 0x7FFFFFFF, 2 ** 31, 2 ** 63 - 1, 2 ** 63, 2 ** 100), -> $c { ('sub' => throws-a({ chr($c) }), 'method' => throws-a({ $c.chr })) };
law 'chr of a surrogate is an error',              (0xD800, 0xDBFF, 0xDC00, 0xDFFF, 0xD912), -> $c { throws-a({ chr($c) }) };
law 'chr and chrs take numeric strings and other numbers', @code.grep(* > 31).head(60).List, -> $c { ('string' => same-str(chr(~$c), chr($c)), 'method' => same-str((~$c).chr, $c.chr), 'Num' => same-str(chr($c.Num), chr($c)), 'Rat' => same-str(($c + 0.5).chr, $c.chr), 'chrs' => same-str(chrs(~$c, ~$c), $c.chr ~ $c.chr)) };
law 'ord of an empty string is undefined, ords has nothing', [1], -> $ { !ord('').defined && !''.ord.defined && equal(''.ords.elems, 0) && same-str(().chrs, '') };
law 'ord sees the composed character',             ((0x41, 0x307, 0x226), (0x65, 0x301, 0xE9), (0x6F, 0x308, 0xF6), (0x4E, 0x303, 0xD1), (0x1100, 0x1161, 0xAC00)), -> $a, $b, $both { equal(chrs($a, $b).ord, $both) && same-str(chrs($a, $b), chr($both)) };
law 'ord of a number is that of its string',       ints(:n(50)), -> $n { equal($n.ord, (~$n).ord) && alike($n.ords.List, (~$n).ords.List) };
law '"\c[n]", "\x[h]" and "\o[o]" in a string are chr', (0x41, 0xE9, 0x20AC, 0x1F42A), -> $c { use MONKEY-SEE-NO-EVAL; same-str(EVAL("\"\\c[$c]\\x[{$c.base(16)}]\\o[{$c.base(8)}]\""), $c.chr x 3) };

# The code table, written out: characters as they are in this file, and their numbers.
my @table = "\0" => 0, "\t" => 9, "\n" => 10, "\r" => 13, ' ' => 32, '!' => 33, '0' => 48, '9' => 57, '@' => 64, 'A' => 65, 'Z' => 90, 'a' => 97, 'z' => 122, '~' => 126, '¡' => 161, 'ß' => 223, 'ä' => 228, 'é' => 233, 'ÿ' => 255, 'Ā' => 256, 'Ω' => 937, 'я' => 1103, 'א' => 1488, '€' => 8364, '日' => 26085, '가' => 44032, '🐪' => 128042;
law 'ord and chr follow the code table',           @table, -> $p { ('ord' => equal(ord($p.key), $p.value), 'chr' => same-str(chr($p.value), $p.key), 'methods' => equal($p.key.ord, $p.value) && same-str($p.value.chr, $p.key)) };
my $alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
law 'a piece of the alphabet is a range of codes, 65 being A', ((0, 11), (0, 1), (0, 26), |(^30).map({ my $f = rnd(26); ($f, 1 + rnd(26 - $f)) })).List, -> $from, $n { my $s = $alphabet.substr($from, $n); my \r = 65 + $from .. 64 + $from + $n;
    ('ords' => alike(ords($s).List, r.List) && alike($s.ords.List, r.List), 'chrs' => same-str(chrs(r), $s) && same-str(r.chrs, $s) && same-str(r.List.chrs, $s)) };
law 'ords and chrs of any characters of the table', lists-of(@table.grep(*.value > 31).List, :n(60)), -> $l { my $s = $l.map(*.key).join; ('ords' => alike($s.ords.List, $l.map(*.value).List), 'chrs' => same-str($l.map(*.value).List.chrs, $s)) };

done-laws;
