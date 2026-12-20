# Laws behind roast/S32-str/format.t: the class Format and .fmt with a Format, which exist from language version 6.e on
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# A format is a list of directives with text between them. Roast's own: foo, %5s, %5s:%5s and zippo%10sbar.
my @text      = '', ':', 'foo', 'zippo', 'bar', ' ', '%%', 'ß = ';
my @directive = <%s %5s %-5s %10s %05d %d %x %.3s>;
my @formats   = |(('foo',), ('', '%5s', ''), ('', '%5s', ':', '%5s', ''), ('zippo', '%10s', 'bar'), ('',), ('%%',), ('', '%s', '=', '%s', '')),
                |(^60).map({ (one-of(@text), |(^rnd(4)).map({ |(one-of(@directive), one-of(@text)) })) });
sub written(@f) { @f.join }
sub directives(@f) { @f.grep({ /^ '%' <-[%]> / }).elems }
# Arguments that fit any directive: whole numbers written as Int, and for the ones of s words too.
sub arguments(@f, $k) { @f.grep({ /^ '%' <-[%]> / }).kv.map(-> $i, $d { $d ~~ /s$/ ?? <foo bar bar 42 x>[($i + $k) % 5] !! 42 + $k * 624 + $i }).List }

law 'a Format is a Format, and its Callable a Callable with a Signature', @formats, -> @f { my $f = Format.new(written(@f));
    ('Format' => $f ~~ Format, 'Callable' => $f.Callable ~~ Callable, 'Signature' => $f.Callable.signature ~~ Signature) };
law 'arity and count are the number of directives', @formats, -> @f { my $f = Format.new(written(@f));
    ('arity' => $f.arity == directives(@f), 'count' => $f.count == directives(@f)) };
law 'the Callable of a Format has the arity and count of the Format', @formats, -> @f { my $c = Format.new(written(@f)).Callable; $c.arity == directives(@f) && $c.count == directives(@f) && $c.signature.arity == directives(@f) };
law 'a Format as a string is what it was made of', @formats, -> @f { my $f = Format.new(written(@f)); same-str(~$f, written(@f)) && same-str("$f", written(@f)) && same-str($f.Str, written(@f)) };
law 'calling a Format is sprintf', (@formats X (0 .. 3)).list, -> (@f, $k) { my $f = Format.new(written(@f)); my @a = arguments(@f, $k); my $want = sprintf(written(@f), |@a);
    ('call' => same-str($f(|@a), $want), 'in a string' => same-str("'$f(|@a)'", "'$want'"), 'Callable' => same-str($f.Callable.(|@a), $want)) };
law 'a wrong number of arguments is refused', @formats, -> @f { my $f = Format.new(written(@f)); my @a = arguments(@f, 0);
    ('one more' => exception-of({ $f(|@a, 1) }).defined, 'one less' => !@a || exception-of({ $f(|@a.head(*-1)) }).defined) };

law 'Formatter reads every format: the grammar, the code and the tree', @formats, -> @f { my $s = written(@f);
    ('grammar' => Formatter::Syntax.parse($s) ~~ Match, 'CODE' => Formatter.CODE($s) ~~ Callable, 'AST' => Formatter.AST($s) ~~ RakuAST::Node) };
law 'the code of Formatter gives what sprintf gives', (@formats X (0 .. 1)).list, -> (@f, $k) { my @a = arguments(@f, $k); same-str(Formatter.CODE(written(@f)).(|@a), sprintf(written(@f), |@a)) };

# .fmt with a Format takes as many elements at a time as it has directives. Formats with %s only: they take any value.
my @s-formats = '%s', '%5s', '%s=%s', '%5s:%5s', '%-3s|%3s|%s', 'x%sx';
my %takes     = '%s' => 1, '%5s' => 1, '%s=%s' => 2, '%5s:%5s' => 2, '%-3s|%3s|%s' => 3, 'x%sx' => 1;
my @seps      = ':', ',', ' ', '', '::';
sub in-groups(@l, $f, $sep) { @l.rotor(%takes{$f}).map({ sprintf($f, |$_) }).join($sep) }
my @lists     = |(<a a b b>, <a b c d e f>, (1 .. 6).List, (), ('only',)), |lists-of(<a b cc 7>, :n(30));
law 'a list with a Format takes as many elements as there are directives, joined by the separator', (@lists X @s-formats X @seps).grep({ .[0] %% %takes{.[1]} }).list, -> (@l, $f, $sep) { my $o = Format.new($f); my $want = in-groups(@l, $f, $sep);
    ('List' => same-str(@l.List.fmt($o, $sep), $want), 'Seq' => same-str(@l.Seq.fmt($o, $sep), $want)) };
law 'an Array with a Format does the same', (@lists X @s-formats X @seps).grep({ .[0] %% %takes{.[1]} }).list, -> (@l, $f, $sep) { same-str(@l.Array.fmt(Format.new($f), $sep), in-groups(@l, $f, $sep)) };
law 'without a separator .fmt puts a space', (@lists X @s-formats).grep({ .[0] %% %takes{.[1]} }).list, -> (@l, $f) { my $o = Format.new($f); same-str(@l.List.fmt($o), @l.List.fmt($o, ' ')) };
law 'a list that does not come out even is an error of the number of directives', (@lists X @s-formats).grep({ .[0] !%% %takes{.[1]} }).list, -> (@l, $f) {
    throws-a({ @l.List.fmt(Format.new($f), ',') }, X::Str::Sprintf::Directives::Count) };
law 'a Format without directives gives the empty string for an empty list and is an error for any other', @lists, -> @l { my $o = Format.new('foo'); my $x = exception-of({ @l.List.fmt($o) });
    @l ?? $x ~~ X::Str::Sprintf::Directives::Count !! !$x.defined && same-str(().fmt($o), '') };
law 'that error counts the arguments it has and the one it would use', (<a b c>, <a b>, (1 .. 5).List).list, -> @l { my $x = exception-of({ @l.fmt(Format.new('foo')) });
    ('args-have' => $x.args-have == 0, 'args-used' => $x.args-used == 1, 'format' => same-str(~$x.format, 'foo')) };
law 'a lazy List or Seq is refused, saying .fmt', (<a a b b>, <a b>, (1, 2, 3)).list, -> @l {
    my $a = exception-of({ @l.lazy.List.fmt(Format.new('%5s')) }); my $b = exception-of({ @l.lazy.Seq.fmt(Format.new('%5s')) });
    ('List' => $a ~~ X::Cannot::Lazy && $a.action eq '.fmt', 'Seq' => $b ~~ X::Cannot::Lazy && $b.action eq '.fmt') };

# What has keys: one directive takes the key, two take key and value. The order is that of the hash, so the pieces are sorted.
my @words = |(<a b b>, ('a',), (), <x y z x x>), |lists-of(<a b c d>, :n(25));
sub sorted($s, $sep) { $s.split($sep).sort.List }
law '.fmt of a Set, Bag, Mix, Map or Hash with a Format of one directive formats the keys', (<Set SetHash Bag BagHash Mix MixHash> X @words).list, -> ($to, @w) { my $h = @w."$to"();
    ('keys' => alike(sorted($h.fmt(Format.new('%5s'), ':'), ':'), $h.keys.map({ sprintf('%5s', $_) }).sort.List || ('',))) };
law 'with one of two directives it formats keys and values', (<Set SetHash Bag BagHash Mix MixHash> X @words).list, -> ($to, @w) { my $h = @w."$to"();
    alike(sorted($h.fmt(Format.new('%5s:%5s'), ','), ','), $h.pairs.map({ sprintf('%5s:%5s', .key, .value) }).sort.List || ('',)) };
law 'a Map and a Hash do the same', (|@words, <a b>).map(*.unique.List).list, -> @w { my %h = @w.kv.map(-> $i, $k { $k => $i + 1 }); my $m = %h.Map;
    my $one = @w.map({ sprintf('%5s', $_) }).sort.List || ('',); my $two = @w.kv.map(-> $i, $k { sprintf('%5s:%5s', $k, $i + 1) }).sort.List || ('',);
    ('Hash, one' => alike(sorted(%h.fmt(Format.new('%5s'), ':'), ':'), $one), 'Map, one' => alike(sorted($m.fmt(Format.new('%5s'), ':'), ':'), $one),
     'Hash, two' => alike(sorted(%h.fmt(Format.new('%5s:%5s'), ','), ','), $two), 'Map, two' => alike(sorted($m.fmt(Format.new('%5s:%5s'), ','), ','), $two)) };

done-laws;
