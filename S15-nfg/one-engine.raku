# Laws behind roast/S15-nfg/from-file.t: UTF-16 units in a file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $file = $*TMPDIR.add("laws-utf16-$*PID.bin");
my @codes = (68, 775, 803), (68, 775, 803, 68, 775, 68, 803), |(^60).map({ (^(1 + rnd(8))).map({ (65 + rnd(26), 97 + rnd(26), 0xE9, 0x301, 0x307, 0x323, 0x4E2D, 0x1F42A)[rnd(8)] }).eager.List });   # the first two are Roast's
sub units(@c) { @c.map(-> $c { |($c < 0x10000 ?? ($c,) !! (0xD800 + ($c - 0x10000) +> 10, 0xDC00 + ($c - 0x10000) +& 1023)) }).List }
law 'a buf16 written to a file and read as utf-16 is the text of its units, characters put together', @codes, -> @c { my $h = $file.open(:w, :bin); $h.write(buf16.new(units(@c))); $h.close; my $got = $file.slurp(:enc<utf-16>); $file.unlink; my $want = Uni.new(|@c).Str;
    same-str($got, $want) && equal($got.chars, $want.chars) };
law 'the marks behind a letter are one character with it, read from such a file', (((68, 775, 803), 1), ((68, 775, 803, 68, 775, 68, 803), 3), ((101, 769, 97), 2)), -> ($c, $n) { $file.spurt(buf16.new($c.list)); my $s = $file.slurp(:enc<utf-16>); $file.unlink; equal($s.chars, $n) };

done-laws;
