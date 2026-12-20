# Laws behind roast/S32-hash/adverbs.t, delete-adverb.t and exists-adverb.t
# Every way to write the adverbs :delete, :exists, :k, :v, :kv and :p together, on every kind of hash subscript,
# against a small model of what they mean.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $yes = True; my $no = False;
# Each spelling with its meaning. The first three or five are combined with everything, the others with a few.
my @delete = ('', False), (':!delete', False), (':delete', True), (':delete(0)', False), (':delete(False)', False), (':delete($no)', False), (':delete(1)', True), (':delete($yes)', True);
my @exists = ('', Any), (':exists', True), (':!exists', False), (':exists(1)', True), (':exists($yes)', True), (':exists(0)', False), (':exists($no)', False);
my @plain  = ('', ''), |<k v kv p>.map({ |((":$_", $_), (":!$_", "!$_")) });
my @spelt  = |<k v kv p>.map({ |((":$_\(\$yes)", $_), (":$_\(\$no)", "!$_")) });
my @adverbs = |(@delete[^3] X @exists[^3] X @plain), |(@delete[3 .. 7] X @exists[^3] X @plain[0, 5, 7]), |(@delete[^3] X @exists[3 .. 6] X @plain[0, 6, 8]), |(@delete[^3] X @exists[^1] X @spelt), |(@delete[^1] X @exists[1, 2] X @spelt[4 .. 7]);
my %means = @adverbs.map(-> $x { $x.map(*[0]).join => $x.map(*[1]).List });

# What the adverbs say about the keys, one after another, when %in holds the values: the answer for each key as a list.
sub answers($text, @keys, %in, $missing) { my ($delete, $exists, $form) = %means{$text}.list; my %left = %in;
    @keys.map(-> $k { my $has = %left{$k}:exists; my $value = $has ?? %left{$k} !! $missing; %left{$k}:delete if $delete; my $said = $exists.defined ?? $has === $exists !! $value;
        my $shown = $has || $form.starts-with('!');
        my $f = $form.subst('!'); $f eq '' ?? ($said,) !! !$shown ?? () !! $f eq 'k' ?? ($k,) !! $f eq 'kv' ?? ($k, $said) !! $f eq 'p' ?? ($k => $said,) !! ($said,) }).eager.List }
sub left-over($text, @keys, %in) { %means{$text}[0] ?? %( %in.grep(-> $p { !@keys.grep({ $_ eq $p.key }) }) ) !! %in }
# :exists with :k or :v has no meaning. (What becomes of it beside a :delete is not said.)
sub senseless($text) { my ($, $exists, $form) = %means{$text}.list; $exists.defined && $form eq 'k' | '!k' | 'v' | '!v' }

my %shapes = one => '$k', slice => '@k', range => '$lo .. $hi', whatever => '*', zen => '';

my @texts = %means.keys.grep({ !senseless($_) || !.contains('delete') }).sort;
# One key and a slice get every spelling, the others a part of them.
my @some = @texts.grep({ my $t = $_; my $m = %means{$t}; !$m[0] && !$m[1].defined && !$t.contains('delete') || !$t.contains('(') && $m[2] eq '' | 'kv' | '!p' | '!k' | 'v' || $m[2] eq '' }).List;
my %asked = one => @texts, slice => @texts, range => @some, whatever => @some, zen => @some.grep({ %means{$_}[0] || %means{$_}[1].defined || %means{$_}[2] }).List;
my %code = EVAL 'Map.new(' ~ %asked.keys.sort.map(-> $s { |%asked{$s}.map(-> $a { "'$s $a' => -> \\h, \$k, \@k, \$lo, \$hi \{ h\{%shapes{$s}\}$a \}" }) }).join(",\n") ~ ')';

my @kinds = 'Hash' => { my % = @$_ }, 'Hash[Int]' => { my Int % = @$_ }, 'Hash{Any}' => { my %{Any} = @$_ }, 'Hash[Int,Cool]' => { my Int %{Cool} = @$_ }, 'is default' => { my %h is default(42) = @$_; %h };
my %missing = 'Hash' => Any, 'Hash[Int]' => Int, 'Hash{Any}' => Any, 'Hash[Int,Cool]' => Int, 'is default' => 42;
my @filled = [], [a => 1], [a => 1, b => 2, c => 3, d => 4], |(^30).map({ [<a b c d e f>.grep({ rnd(2) }).map({ $_ => rnd(9) - 4 })] });
sub cases($shape, @texts, $n) { @texts.map(-> $t { |(^$n).map({ my @p := one-of(@filled); my $lo = rnd(6); ("$shape $t", one-of(@kinds).key, @p.map({ .key ~ .value }).join(' '), ((^5).map({ <a b c d e f X Y>[rnd(8)] }).head(rnd(5)).eager.List), <a b c d e f>[$lo], <a b c d e f g>[$lo + rnd(3) min 6]) }).eager }).eager.List }
my %kind = @kinds;
sub made($kind, $pairs) { %kind{$kind}($pairs.words.map({ .substr(0, 1) => .substr(1).Int }).Array) }

# The call, its answer and what it leaves, against the model. One key gives its answer bare, several give one list.
sub holds($case, $kind, $pairs, @k, $lo, $hi) { my ($shape, $text) = $case.split(' ', 2); my \h = made($kind, $pairs); my %in = $pairs.words.map({ .substr(0, 1) => .substr(1).Int }); my $one = $lo;
    my @keys = $shape eq 'one' ?? $one !! $shape eq 'slice' ?? |@k !! $shape eq 'range' ?? |($lo .. $hi) !! |h.keys;
    my Mu $got; my $e = exception-of({ my Mu $r := %code{$case}(h, $one, @k, $lo, $hi); $got := $shape eq 'one' ?? $r !! $r.List.eager; Nil }); $e = $got.exception if !$e.defined && $got ~~ Failure; $got.so if $got ~~ Failure;
    return ('refused' => $e ~~ X::Adverb, 'unchanged' => alike(h.sort.List, %in.sort.List)) if senseless($text);
    return $e.defined ?? Mismatch.new(got => $e.message, want => 'no exception') !! False if $e.defined; my @want = answers($text, @keys, %in, %missing{$kind}); my $form = %means{$text}[2];
    my $want = $shape eq 'one' ?? ($form.ends-with('kv') ?? @want[0] !! @want[0] ?? @want[0][0] !! ()) !! @want.map(*.Slip).List;
    ('answer' => alike($got<>, $want<>), 'left' => alike(h.sort.List, left-over($text, @keys, %in).sort.List)) }

# These go wrong on Rakudo, so they have a law of their own.
sub negated($text) { my ($, $exists, $form) = %means{$text}.list; $exists.defined && ($form eq '!kv' | '!p' || $form eq 'kv' | 'p' && !$exists) && !$text.contains('delete') }
law 'one key, with any adverbs, spelt any way',               cases('one', @texts.grep({ !negated($_) }).List, 2), &holds;
law 'a slice of keys, some twice, some not there',            cases('slice', @texts, 2), &holds;
law 'a range of keys',                                        cases('range', %asked<range>, 2), &holds;
law 'a whole hash {*}',                                       cases('whatever', %asked<whatever>, 2), &holds;
law 'a whole hash {} with at least one adverb that says something', cases('zen', %asked<zen>, 2), &holds;
law 'one key, with :exists and :kv or :p, one of them negated: the key and the answer', cases('one', @texts.grep({ negated($_) }).List, 4), &holds;

# ---- adverbs that do not go together, and ones nobody knows ----

my %what = '<a>' => 'slice', '<x>' => 'slice', '<a b>' => 'slice', '{"a" .. "b"}' => 'slice', '{*}' => 'slice', '{}' => 'slice';
# The spelling, the known adverbs in it and the unknown ones.
my @clashes = (':k:v', 'k v', ''), (':v:k', 'k v', ''), (':p:kv', 'kv p', ''), (':kv:p:zip:zop', 'kv p', 'zip zop'), (':k:p', 'k p', ''), (':k:foo', 'k', 'foo'), (':exists:foo', 'exists', 'foo'), (':zork:v', 'v', 'zork'), (':foo', '', 'foo'), (':bar(7)', '', 'bar');
my %refused = EVAL 'Map.new(' ~ (%what.keys.sort X @clashes).map(-> $x { "'$x[0]$x[1][0]' => \{ my \%h = a => 1, b => 2; my \$got = \%h$x[0]$x[1][0]; \$got.so; \$got ~~ Failure ?? \$got.exception !! Nil \}" }).join(",\n") ~ ')';
law 'adverbs that clash or are not known are refused, with their names and what they were asked of', (%what.keys.sort X @clashes).map({ (.[0], |.[1]) }).List, -> $at, $text, $known, $unknown { my Mu $said; my $e = exception-of({ $said = %refused{$at ~ $text}(); Nil }) // $said;
    $e !~~ X::Adverb ?? Mismatch.new(got => $e.^name, want => 'X::Adverb') !! ('source' => same-str($e.source, '%h'), 'what' => same-str($e.what, $at eq '{}' && !$known ?? '{} slice' !! %what{$at}), 'nogo' => alike($e.nogo.sort.List, $known.words.List), 'unexpected' => alike($e.unexpected.sort.List, $unknown.words.List)) };

done-laws;
