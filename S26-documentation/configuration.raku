# Laws behind roast/S26-documentation/09-configuration.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub pod-of(Str $text) { EVAL "\n$text\n\$=pod" }
# The config of a block that has these options.
sub config(Str $options, $name = 'foo') { pod-of("=begin $name $options\ntext\n=end $name\n")[0].config }

my @keys = <a b key title numbered k1 long-name author nested>;
my @ints = (flat 0, 1, -1, 42, 2 ** 31, -(2 ** 31), 2 ** 63, 10 ** 30, -(10 ** 30), (^30).map({ rnd(200001) - 100000 })).List;
my @rats = (^30).map({ (rnd(20001) - 10000) / 8 }).List;
my @nums = (^30).map({ (rnd(20001) - 10000) / 8 + 0e0 }).List;
my @strs = (^50).map({ my $t = (^(1 + rnd(10))).map({ one-of([flat 'a' .. 'z', 'A' .. 'Z', ' ', ',', '.', '-', '=', ';', '"', '1', 'é']) }).join.trim; $t eq '' ?? 'x' !! $t }).List;
my @values = (|@ints.map({ ($_, .Str) }), |@rats.map({ ($_, .raku) }), |@nums.map({ ($_, .raku) }), |@strs.map({ ($_, "'$_'") }), (True, 'True'), (False, 'False')).List;

# Each kind of value, in each of the ways to write it.
law ':key(v) and :key[v] give the value v with its type', @values, -> $v, $s { my $c = config(":key($s)"); my $d = config(":key[$s]");
    ('()' => alike($c<key>, $v), '[]' => alike($d<key>, $v), 'only that' => equal($c.elems, 1)) };
law ':key is True and :!key is False',              @keys, -> $k { my $c = config(":$k"); my $d = config(":!$k"); same($c{$k}, True) && same($d{$k}, False) };
law ':key<words> is a Str, also when it looks like a number', (flat <str a-b two, é>, (1 .. 5), '2.5'), -> $s { my $v = config(":key<$s>")<key>; $v ~~ Str && same-str($v, ~$s) };
law ':key<a b c> is the list of its words',         lists-of((^20).map({ 'w' ~ rnd(50) }), :n(40), :max(5)).grep(*.elems > 1).List, -> $l { my $v = config(":key<{$l.join(' ')}>")<key>; $v ~~ List && alike($v.map(*.Str).List, $l.List) };
law ':123key is key => 123, with leading zeros or without', pairs-of((0 .. 200), ('', '0'), :n(40)), -> $n, $z { my $v = config(":{$z}{$n}key")<key>; $v ~~ Int && equal($v, $n) };
law 'single and double quotes around plain text are the same', (^30).map({ (^(1 + rnd(8))).map({ one-of([flat 'a' .. 'z', ' ']) }).join }).List, -> $s { alike(config(":key('$s')")<key>, $s) && alike(config(":key(\"$s\")")<key>, $s) };

# Lists.
my @lists = lists-of(@values, :n(60), :max(5)).grep(*.elems > 1).List;
law ':key(a, b) and :key[a, b] are lists of those values', @lists, -> $l { my $want = $l.map(*[0]).List; my $s = $l.map(*[1]).join(', ');
    ('()' => alike(config(":key($s)")<key>.List, $want), '[]' => alike(config(":key[$s]")<key>.List, $want)) };

# Several options, on one line or more.
my @options = (^60).map({ my @k = @keys; (^(1 + rnd(5))).map({ (@k.splice(rnd(+@k), 1)[0], one-of(@values)).List }).eager.List.item }).List;
sub written($o) { $o.map({ ":{.[0]}({.[1][1]})" }) }
sub holds($c, $o) { my @wrong = $o.grep({ !($c{.[0]} eqv .[1][0]) }); ('elems' => equal($c.elems, $o.elems), 'values' => alike($c{$o.map(*[0])}.List, $o.map(*[1][0]).List)) }
law 'a block has all its options',                  @options, -> $o { holds(config(written($o).join(' ')), $o) };
law 'lines that start with = go on with the options', @options, -> $o { holds(config(written($o).join("\n=   ")), $o) };
law 'the order of the options does not matter',     @options, -> $o { holds(config(written($o).reverse.join(' ')), $o) };
law 'the paragraph form takes the same options',    @options, -> $o { holds(pod-of("=for foo {written($o).join(' ')}\ntext\n")[0].config, $o) };
law 'every kind of block takes options',            pairs-of(<pod para code input output table item item2 head1 comment defn nested Foo>, @options.head(30), :n(60)), -> $n, $o { my $c = config(written($o).join(' '), $n); $o.map({ $c{.[0]} eqv .[1][0] }).all.so };
law 'a block without options has an empty config',  <pod para code item head1 comment Foo>, -> $n { equal(config('', $n).elems, 0) };
law 'the options are not part of the contents',     @options.head(40), -> $o { my $b = pod-of("=begin foo {written($o).join(' ')}\ntext\n=end foo\n")[0]; equal($b.contents.elems, 1) && same-str($b.contents[0].contents.join, 'text') };
law 'an inner block has its own options',           pairs-of(@options, @options, :n(40)), -> $o, $i {
    my $b = pod-of("=begin foo {written($o).join(' ')}\n=begin bar {written($i).join(' ')}\nx\n=end bar\n=end foo\n")[0]; so all(holds($b.config, $o).map(*.value), holds($b.contents[0].config, $i).map(*.value)) };

# =config
law '=config type options is a Pod::Config of that type', pairs-of(<head1 head2 item code foo>, @options, :n(50)), -> $t, $o {
    my $b = pod-of("=begin pod\n=config $t {written($o).join(' ')}\n=end pod\n")[0].contents[0];
    $b ~~ Pod::Config && same-str($b.type, $t) && so holds($b.config, $o).map(*.value).all };

# Hashes, in a law of their own.
law ':key{a => 1} is a hash of those values',       @options.head(40), -> $o { my $h = config(':key{' ~ $o.map({ "'{.[0]}' => {.[1][1]}" }).join(', ') ~ '}')<key>; $h ~~ Map && so holds($h, $o).map(*.value).all };

table 'config', (':a<>', ':a()', ':a[]', ':a("")', ":a('x y')", ':a<1>', ':a(<1>)', ':a(1,)', ':a(+5)', ':a(1_000)', ':a(0x1F)', ':a(1/2)', ':a(Q[x])', ':a(q{x})', ':a<x y>', ':a("x\ty")', ':a(1) :a(2)', ':a:b', ':a(1):b(2)', ':a (1)', ':$x', ':a(1, (2, 3))', ':a(Inf)', ':a«x y»', 'a(1)', ':a => 1'),
    -> $t { my $c = config($t); $c.keys.sort.map({ "$_ => {$c{$_}.raku}" }).join(', ') };

table 'config-type', ('head1', 'C<>', 'L<>', 'item2', 'Foo'), -> $t { my $b = pod-of("=config $t :a(1)\n")[0]; $b.^name ~ ' ' ~ ($b.?type // '') };

done-laws;
