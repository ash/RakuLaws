# Laws behind roast/S32-io/copy.t, move.t, rename.t, io-path-symlink.t and io-path.t (link): each as a sub and as a method, on files of every
# size, onto what is there and what is not, with :createonly, and what the failure says.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.resolve.add("rakulaws-s32-move-$*PID"); $dir.mkdir;
sub wipe($d) { for $d.dir { .d && !.l ?? wipe($_) !! .unlink }; $d.rmdir }
END { if $dir { wipe($dir) } }
my $n = 0;
sub fresh() { $dir.add("p{ $n++ }") }
sub made($bytes) { my $f = fresh(); $f.spurt($bytes); $f }
sub failed(\f, $type) { my $ok = f ~~ Failure && f.exception ~~ $type; $ok = False if f ~~ Failure && f.defined; $ok }
my @contents = (Blob.new, Blob.new(0), "some text\n".encode, 'é☃𝄞'.encode, Blob.new((^256).List), Blob.new((^5000).map(* % 251).List), |(^8).map({ Blob.new((^rnd(300)).map({ rnd(256) }).eager.List) })).List;
# Each routine as a sub and a method, and whether the source is gone afterwards.
my @ways = (('copy', &copy, False, X::IO::Copy), ('move', &move, True, X::IO::Move), ('rename', &rename, True, X::IO::Rename)).List;
my @forms = (@ways X ('sub', 'method', 'sub of strings', 'method, to a string,')).map(-> $p { my ($name, &f, $gone, $type) = $p[0].list; my &do = $p[1] eq 'sub' ?? &f !! $p[1] eq 'method' ?? -> $a, $b, *%o { $a."$name"($b, |%o) } !! $p[1] eq 'method, to a string,' ?? -> $a, $b, *%o { (~$a).IO."$name"(~$b, |%o) } !! -> $a, $b, *%o { f(~$a, ~$b, |%o) }; ("$p[1] $name", &do, $gone, $type) }).List;

law 'a copy has every byte and the source stays; after a move or a rename the source is gone', (@forms X @contents).map({ (.[0], .[1]) }).List, -> $f, $b { my ($, &do, $gone) = $f.list; my $from = made($b); my $to = fresh(); my \got = do($from, $to);
    ('True' => got === True, 'there' => $to.e && equal($to.s, $b.elems), 'bytes' => alike($to.slurp(:bin).list.List, $b.list.List), 'source' => $from.e === !$gone && ($gone || alike($from.slurp(:bin).list.List, $b.list.List))) };
law 'onto a file that is there it replaces it, all of it', (@forms X @contents.head(5)).map({ (.[0], .[1]) }).List, -> $f, $b { my ($, &do, $gone) = $f.list; my $from = made($b); my $to = made('something longer than before' x 3); so(do($from, $to)) && alike($to.slurp(:bin).list.List, $b.list.List) && $from.e === !$gone };
law 'with :createonly it refuses a file that is there, and both stay as they were; to a new name it goes', @forms, -> $, &do, $gone, $type { my $from = made('source'); my $to = made(''); my $no = failed(do($from, $to, :createonly), $type); my $kept = $to.s == 0 && $from.slurp eq 'source'; my $new = fresh(); ('refused' => $no, 'kept' => $kept, 'new' => so(do($from, $new, :createonly)) && same-str($new.slurp, 'source') && $from.e === !$gone) };
law 'from a file that is not there it fails and makes nothing, and the failure names both', @forms, -> $, &do, $, $type { my $from = fresh(); my $to = fresh(); my \got = do($from, $to); my $e = got.?exception; my $named = $e && same-str(~$e.from, ~$from) && same-str(~$e.to, ~$to); failed(got, $type) && $named && !$to.e && !$from.e };
law 'also with :createonly, onto a file that is there, which stays', @forms, -> $, &do, $, $type { my $from = fresh(); my $to = made('kept'); failed(do($from, $to, :createonly), $type) && same-str($to.slurp, 'kept') && !$from.e };
law 'copy and move of a file onto itself fail and leave it', @forms.grep({ !.[0].contains('rename') }).List, -> $, &do, $, $type { my $f = made('foo'); failed(do($f, $f), $type) && same-str($f.slurp, 'foo') };
law 'a directory is not copied or moved to where a file is', @forms.grep({ .[0].contains('copy') }).List, -> $, &do, $, $type { my $d = fresh(); $d.mkdir; my $f = made('f1'); failed(do($d, $f), $type) && same-str($f.slurp, 'f1') && $d.d };

# Links
my @links = ((&symlink, 'symlink', X::IO::Symlink), (&link, 'link', X::IO::Link)).map(-> ($f, $name, $type) { |(("sub $name", $f, $type), ("method $name", -> $a, $b, *%o { $a."$name"($b, |%o) }, $type)) }).List;
law 'a link gives True and reads as its target', @links, -> $, &do, $ { my $t = made('foo'); my $l = fresh(); do($t, $l) === True && $l.e && same-str($l.slurp, 'foo') && do { $t.spurt('bar'); same-str($l.slurp, 'bar') } };
law 'a link is refused where a file is, and the failure names target and link; the file stays', @links, -> $, &do, $type { my $t = made('foo'); my $l = made('old'); my \got = do($t, $l); my $e = got.?exception; my $named = $e && same-str(~$e.target, ~$t) && same-str(~$e.name, ~$l); failed(got, $type) && $named && same-str($l.slurp, 'old') };
law 'link refuses a target that is not there; symlink makes one that leads nowhere', @links, -> $name, &do, $type { my $t = fresh(); my $l = fresh(); my \got = do($t, $l); $name.contains('sym') ?? got === True && $l.l && !$l.e && do { $t.spurt('now'); same-str($l.slurp, 'now') } !! do { my $e = got.?exception; my $named = $e && same-str(~$e.target, ~$t) && same-str(~$e.name, ~$l); failed(got, $type) && $named && !$l.l } };
law 'a symlink made with :!absolute holds the target as it is given, so it is looked for beside the link', @links.grep({ .[0].contains('sym') }).List, -> $, &do, $ { my $t = fresh(); my $l = fresh(); my \got = do($t.basename.IO, $l, :!absolute); my $dangling = $l.l && !$l.e; $t.spurt('foo'); my $n = fresh(); my \abs = do($t.basename.IO, $n);
    ('made' => got === True && $dangling, 'reads' => same-str($l.slurp, 'foo'), 'absolute' => abs === True && ($*CWD.resolve.Str eq $dir.Str || !$n.e)) };

done-laws;
