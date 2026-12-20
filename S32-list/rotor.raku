# Laws behind roast/S32-list/rotor.t and batch.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(150), :max(12));
my @ln    = pairs-of(@lists, (1 .. 6).list);
my @lng   = triples-of(@lists, (1 .. 5).list, (0 .. 3).list);

# Whether the code dies with an exception of the type.
sub dies-with(&code, $type) { my $r = try code(); my $e = $! // ($r ~~ Failure ?? $r.exception !! Nil); $e ~~ $type }


# ---- batch ----

law 'the batches put together are the list',     @ln, -> @a, $n { alike(@a.batch($n).map(*.Slip).List, @a.List) };
law 'there are ceiling(elems / n) batches',      @ln, -> @a, $n { equal(@a.batch($n).elems, (@a.elems / $n).ceiling) };
law 'every batch but the last has n elements, and the last has the rest', @ln, -> @a, $n { my @b = @a.batch($n);
    !@b || (so @b.head(*-1).map(*.elems).all == $n and equal(@b[*-1].elems, (@a.elems - 1) % $n + 1)) };
law 'batch i is the slice from i * n',           @ln, -> @a, $n { my @b = @a.batch($n);
    so (^@b).map({ alike(@b[$_].List, @a[($_ * $n ..^ ($_ + 1) * $n).grep(* < @a.elems)].List) }).all };
law 'batch is rotor :partial',                   @ln, -> @a, $n { alike(@a.batch($n).map(*.List).List, @a.rotor($n, :partial).map(*.List).List) };
law 'batch(:elems) is batch',                    @ln, -> @a, $n { alike(@a.batch(:elems($n)).map(*.List).List, @a.batch($n).map(*.List).List) };
law 'a batch is a List, and batch gives a Seq',  @ln, -> @a, $n { @a.batch($n) ~~ Seq && so @a.batch($n).map({ $_ ~~ List && $_ !~~ Array }).all };
law 'batch of all or more is one batch',         @lists.grep(*.elems).list, -> @a {
    alike(@a.batch(@a.elems).map(*.List).List, (@a.List,)) && alike(@a.batch(@a.elems + 7).map(*.List).List, (@a.List,)) };
law 'batch(1) puts each element in its own',     @lists, -> @a { alike(@a.batch(1).map(*.List).List, @a.map({ ($_,) }).List) };
law 'batch of less than one is out of range',    (-3 .. 0).list, -> $n { dies-with({ (1, 2, 3).batch($n).elems }, X::OutOfRange) };

# ---- rotor ----

law 'rotor(n) drops what does not fill a group', @ln, -> @a, $n {
    ('count' => equal(@a.rotor($n).elems, @a.elems div $n), 'size' => so @a.rotor($n).map(*.elems).all == $n,
     'elements' => alike(@a.rotor($n).map(*.Slip).List, @a.head(@a.elems - @a.elems % $n).List)) };
law 'rotor(n) is the full batches',              @ln, -> @a, $n { alike(@a.rotor($n).map(*.List).List, @a.batch($n).grep(*.elems == $n).map(*.List).List) };
law 'rotor :partial keeps the short last group', @ln, -> @a, $n {
    alike(@a.rotor($n, :partial).map(*.Slip).List, @a.List) && equal(@a.rotor($n, :partial).elems, (@a.elems / $n).ceiling) };
law 'rotor(n => gap) starts group i at i * (n + gap)', @lng, -> @a, $n, $g { my @r = @a.rotor($n => $g);
    ('groups' => so (^@r).map({ alike(@r[$_].List, @a[$_ * ($n + $g) ..^ $_ * ($n + $g) + $n].List) }).all,
     'count' => equal(@r.elems, (@a.elems + $g) div ($n + $g))) };
law 'rotor(n => -k) overlaps by k',              @ln.grep(*.[1] > 1).list, -> @a, $n {
    my @r = @a.rotor($n => -1); my @all = @a.rotor($n => 1 - $n);
    ('step n - 1' => so (^@r).map({ alike(@r[$_].List, @a[$_ * ($n - 1) ..^ $_ * ($n - 1) + $n].List) }).all,
     'every window' => alike(@all.map(*.List).List, (0 .. @a.elems - $n).map({ @a[$_ ..^ $_ + $n].List }).List),
     'window count' => equal(@all.elems, 0 max (@a.elems - $n + 1))) };
law 'neighbours are rotor(2 => -1)',             @lists, -> @a {
    alike(@a.rotor(2 => -1).map(*.List).List, (@a Z @a.skip).map(*.List).List) };
law 'rotor with several sizes takes them in turn, again and again', triples-of(@lists, (1 .. 3).list, (1 .. 3).list), -> @a, $m, $n {
    my @r = @a.rotor($m, $n, :partial);
    ('elements' => alike(@r.map(*.Slip).List, @a.List), 'sizes' => so @r.head(*-1).kv.map(-> $i, $g { $g.elems == ($i %% 2 ?? $m !! $n) }).all,
     'without :partial' => alike(@a.rotor($m, $n).map(*.List).List, @r.kv.map(-> $i, $g { $g.elems == ($i %% 2 ?? $m !! $n) ?? $g.List !! Empty }).List)) };
law 'rotor takes its sizes as a list too',       triples-of(@lists, (1 .. 3).list, (1 .. 3).list), -> @a, $m, $n {
    alike(@a.rotor(($m, $n)).map(*.List).List, @a.rotor($m, $n).map(*.List).List) && alike(@a.rotor(($m, $n), :partial).map(*.List).List, @a.rotor($m, $n, :partial).map(*.List).List) };
law 'a size of * or Inf takes all that is left', @ln, -> @a, $n {
    alike(@a.rotor($n, *).map(*.List).List, (@a.elems > $n ?? (@a.head($n).List, @a.skip($n).List) !! @a.elems == $n ?? (@a.List,) !! ()).List) && alike(@a.rotor($n, Inf).map(*.List).List, @a.rotor($n, *).map(*.List).List) };
law 'rotor rounds a fractional size down',       @ln, -> @a, $n {
    alike(@a.rotor($n + 0.5).map(*.List).List, @a.rotor($n).map(*.List).List) && alike(@a.rotor($n + 0.5 => 1.5).map(*.List).List, @a.rotor($n => 1).map(*.List).List) };
law 'a gap further back than the group is out of range', (1 .. 4).list, -> $n {
    dies-with({ <a b c d e f>.rotor($n => -$n - 1).elems }, X::OutOfRange) };
law 'rotor gives a Seq of Lists and leaves the list alone', @ln, -> @a, $n { my @b = @a; my $r = @b.rotor($n);
    $r ~~ Seq && so $r.map({ $_ ~~ List }).all and alike(@b.List, @a.List) };
law 'rotor and batch of a range and of a lazy list', pairs-of((0 .. 12).list, (1 .. 5).list), -> $m, $n {
    ('range' => alike((^$m).rotor($n).map(*.List).List, (^$m).List.rotor($n).map(*.List).List),
     'batch' => alike((^$m).batch($n).map(*.List).List, (^$m).List.batch($n).map(*.List).List),
     'lazy' => alike((1 .. *).rotor($n).head($m).map(*.List).List, (^$m).map({ ($_ * $n + 1 .. ($_ + 1) * $n).List }).List)) };

table 'rotor-partial-gaps', @lng.grep({ .[2] < .[1] }).list, -> @a, $n, $g { @a.rotor($n => -$g, :partial).map(*.List).List };

# ---- any list of sizes, against the groups cut by hand ----

# The sizes, each with its gap, are used in turn; a group that cannot be filled ends it all, and is kept only with :partial.
sub groups(@a, &size, $partial, $most = Inf) { my @g; my $at = 0; my $i = 0;
    while $at <= @a && @g < $most { my ($n, $gap) = size($i++); if $n == 0 { @g.push(()); next }; last if $at == @a; my $k = $n min (@a - $at); last if $k < $n && $n != Inf && !$partial; @g.push(@a[$at ..^ $at + $k].List); last if $k < $n; $at += $n + $gap }; @g.List }
my @sizes = ((1 => 1, 3), (1 => 1, 3 => -1), (2 => -2, 1), (2, 3 => 1, 1), (2 => -1, 2), (1 => 0,), (0, 1), (0, 2 => -1), (0, 1, *), (1 => 1, *), (2 => -1, *));
sub size-and-gap($s) { $s ~~ Pair ?? ($s.key, $s.value) !! $s ~~ Whatever ?? (Inf, 0) !! ($s, 0) }
# Whether an empty group is given once more when nothing is left is not the law's business.
sub no-tail($g) { my @g = $g.List; @g.pop while @g && !@g[*-1]; @g.List }
law 'rotor with a list of sizes, some with a gap, an overlap or of nothing, cuts the groups one after another', (|(|(@sizes X (False, True)).map({ |((<a b c d e f g h>.List, |$_), ('a' .. 'h', |$_)) }), (<a b c d e f>.List, (2 => -2, 1), False), ((0, 1, 2, 3, 4, 5), (0, 1, *), False)), |triples-of((|@lists, <a b c d e f g h>, ^6).List, @sizes, (False, True).list)).List, -> $l, @s, $partial { my @a = |$l; my @want := no-tail(groups(@a, -> $i { size-and-gap(@s[$i % @s]) }, $partial));
    ('as arguments' => alike(no-tail($l.rotor(|@s, :$partial).map(*.List)), @want), 'as a list' => alike(no-tail($l.rotor(@s, :$partial).map(*.List)), @want)) };
law 'a gap after a group that went back over the one before it is counted from the end of that group', (3 .. 12).List, -> $m { ('3 => -3, 2 => 1, *' => alike((^$m).rotor(3 => -3, 2 => 1, *).map(*.List).List, ((0, 1, 2), (0, 1), |(((3 ..^ $m).List,) if $m > 3)).List), '3 => -2, 1 => 1, *' => alike((^$m).rotor(3 => -2, 1 => 1, *).map(*.List).List, ((0, 1, 2), (1,), |(((3 ..^ $m).List,) if $m > 3)).List)) };
law 'rotor with sizes that never end takes as many as it needs', triples-of((0 .. 16).list, (-> { 1 .. * }, -> { 1 ... * }, -> { (1 .. *).map(* + 0) }, -> { 1 .. Inf }), (False, True).list), -> $m, &sizes, $partial { my @a = ^$m; my @want := groups(@a, -> $i { ($i + 1, 0) }, $partial);
    ('a list that ends' => alike((^$m).rotor(sizes(), :$partial).map(*.List).List, @want), 'and one that does not' => alike((0 .. *).rotor(sizes()).head(4).map(*.List).List, ((0,), (1, 2), (3, 4, 5), (6, 7, 8, 9)))) };
my class Strict does Iterator { has $.max; has $.i = 0; has $.ended is rw = 0; method pull-one { $!ended++ if $!i >= $!max; $!i < $!max ?? $!i++ !! IterationEnd } }
law 'rotor and batch stop reading an iterator at its end', triples-of((0 .. 9).list, (2 => -1, 3 => -2, 2, 3, 1 => 1, 4 => -1, 5).list, (False, True).list), -> $m, $s, $partial { my $it = Strict.new(:max($m)); my $at = Strict.new(:max($m)); my $n = $s ~~ Pair ?? $s.key !! $s;
    my $r = Seq.new($it).rotor($s, :$partial).map(*.List).List; my $b = Seq.new($at).batch($n).map(*.List).List; ('rotor' => alike($r, groups((^$m).List, -> $ { size-and-gap($s) }, $partial)), 'batch' => alike($b, groups((^$m).List, -> $ { ($n, 0) }, True)), 'once' => ($it.ended <= 1 || size-and-gap($s)[1] > 0) && $at.ended <= 1) };

done-laws;
