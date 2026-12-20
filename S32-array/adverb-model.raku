# Laws behind roast/S32-array/adverbs.t, delete-adverb.t, delete-adverb-native.t and exists-adverb.t
# Every way to write the adverbs :delete, :exists, :k, :v, :kv and :p together, on one index and on a slice,
# against a small model of what they mean. The other kinds of array subscript are in adverb-shapes.raku.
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

# An array as the model has it: the elements that are there, by index; its length is one more than the last of them.
sub length-of(%in) { my $n = 0; for %in.keys { $n = $_ + 1 if $_ + 1 > $n }; $n }
# What the adverbs say about the indices, one after another: the answer for each as a list. A hole has no element.
sub answers($text, @at, %in, $missing) { my ($delete, $exists, $form) = %means{$text}.list; my %left{Int} = %in.pairs;
    @at.map(-> $i { my $has = %left{$i}:exists; my $value = $has ?? %left{$i} !! $missing; %left{$i}:delete if $delete; my $said = $exists.defined ?? $has === $exists !! $value;
        my $shown = $has || $form.starts-with('!'); my $f = $form.subst('!');
        $f eq '' ?? ($said,) !! !$shown ?? () !! $f eq 'k' ?? ($i,) !! $f eq 'kv' ?? ($i, $said) !! $f eq 'p' ?? ($i => $said,) !! ($said,) }).eager.List }
sub left-over($text, @at, %in) { my %left{Int} = %in.pairs; if %means{$text}[0] { %left{$_}:delete for @at }; %left }
# :exists with :k or :v has no meaning. (What becomes of it beside a :delete is not said.)
sub senseless($text) { my ($, $exists, $form) = %means{$text}.list; $exists.defined && $form eq 'k' | '!k' | 'v' }

my %shapes = one => '$i', native => 'my int $ = $i', back => '*-$b', slice => '@at', range => '$i .. $j', open => '$i ^..^ $j', lazy => 'lazy $i .. $j', endless => '$i .. *', mixed => '$i, *-$b, *-1', fraction => '@at[0] + 0.5, @at[0] + 1.25', whatever => '*', zen => '';
my @single = <one native back>; my @texts = %means.keys.grep({ !senseless($_) || !.contains('delete') }).sort;

my %asked = one => @texts, slice => @texts;
my %code = EVAL 'Map.new(' ~ %asked.keys.sort.map(-> $s { |%asked{$s}.map(-> $a { "'$s $a' => -> \\a, \$i, \$j, \$b, \@at \{ a[%shapes{$s}]$a \}" }) }).join(",\n") ~ ')';

my @kinds = 'Array' => { my @ = @$_ }, 'Array[Int]' => { my Int @ = @$_ }, 'is default' => { my @a is default(42) = @$_; @a };
my %missing = 'Array' => Any, 'Array[Int]' => Int, 'is default' => 42, 'Array[Str]' => Str; my %kind = |@kinds, 'Array[Str]' => { my Str @ = @$_ };
# An element of a row: a number, or a word as in Roast's a b c d.
sub element($w) { $w ~~ /^ '-'? \d+ $/ ?? $w.Int !! ~$w }
# The elements, '-' where there is a hole; the last one is always there.
my @rows = '', '5', '1 2 3 4', '0 1 2 3 4 5 6', |(^30).map({ my @e = (^rnd(7)).map({ rnd(4) ?? rnd(19) - 9 !! '-' }); @e.push(7) if @e && @e[*-1] eq '-'; @e.join(' ') });
my @whole = @rows.grep(!*.contains('- ')).List;
sub cases($shape, @texts, $n, :$full) { @texts.map(-> $t { |(^$n).map({ my $row = one-of($full ?? @whole !! @rows); my $i = rnd(8); my $n = $row.words.elems; ("$shape $t", one-of(@kinds).key, $row, $i, $i + rnd(4), ($n ?? 1 + rnd($n) !! 0), (^(1 + rnd(4))).map({ rnd(9) }).eager.List) }).eager }).eager.List }

# The call, its answer and what it leaves, against the model. One index gives its answer bare, several give one list.
sub holds($case, $kind, $row, $i, $j, $b, @at) { my ($shape, $text) = $case.split(' ', 2); my @e = $row.words.map({ $_ eq '-' ?? 0 !! element($_) }); my \a = %kind{$kind}(@e); my %in{Int}; for $row.words.kv -> $k, $w { if $w eq '-' { a[$k]:delete } else { %in{$k} = element($w) } }; my $n = +@e;
    return True if !$n && $shape eq 'back' | 'mixed';
    my @is = $shape eq 'one' | 'native' ?? $i !! $shape eq 'back' ?? $n - $b !! $shape eq 'slice' ?? |@at !! $shape eq 'range' ?? |($i .. $j) !! $shape eq 'open' ?? |($i ^..^ $j) !! $shape eq 'lazy' ?? |($i .. $j).grep(* < $n) !! $shape eq 'endless' ?? |($i ..^ $n) !! $shape eq 'mixed' ?? ($i, $n - $b, $n - 1).Slip !! $shape eq 'fraction' ?? (@at[0], @at[0] + 1).Slip !! |(^$n);
    my Mu $got; my $single = so $shape eq @single.any; my $e = exception-of({ my Mu $r := %code{$case}(a, $i, $j, $b, @at); $got := $single ?? $r !! $r.List.eager; Nil }); $e = $got.exception if !$e.defined && $got ~~ Failure; $got.so if $got ~~ Failure;
    my &state = { (a.elems, (^a.elems).map({ a[$_]:exists ?? a[$_].raku !! a[$_] === %missing{$kind} ?? '-' !! 'not a hole' }).join(' ')) };
    return ('refused' => $e ~~ X::Adverb, 'unchanged' => alike(state(), ($n, $row.words.map({ $_ eq '-' ?? '-' !! element($_).raku }).join(' ')))) if senseless($text);
    return Mismatch.new(got => $e.message, want => 'no exception') if $e.defined; my @want = answers($text, @is, %in, %missing{$kind}); my $form = %means{$text}[2];
    my $want = $single ?? ($form.ends-with('kv') ?? @want[0] !! @want[0] ?? @want[0][0] !! ()) !! @want.map(*.Slip).List; my %left := left-over($text, @is, %in); my $m = length-of(%left);
    ('answer' => alike($got<>, $want<>), 'left' => alike(state(), ($m, (^$m).map({ %left{$_}:exists ?? %left{$_}.raku !! '-' }).join(' ')))) }

# Every spelling with the arrays and the indices of the Roast files: (kind, elements, $i, $j, $b, @at).
my $ten = '1 2 3 4 5 6 7 8 9 10'; my @letters = 'Array', 'Array[Str]';
# The rows 1 to 10 come up with :delete and :exists, those with something gone with the spellings that delete, the letters with neither.
sub fixed($shape, @texts, @specs) { my @short = @specs.grep(*[1].words < 5); my @plain = @short.eager; my @numbers = @short.grep({ !.[1].contains('a') }); my @full = |@numbers, |@specs.grep(*[1] eq $ten); my @gone = @specs.grep({ !.[1].contains('a') });
    @texts.map(-> $t { my ($delete, $exists) = %means{$t}.list; my @some = $delete ?? @gone !! $exists.defined || $t.contains('delete') ?? @full !! @plain; |@some.map(-> $s { ("$shape $t", |$s) }) }).eager.List }
my @kindly = @kinds.map(*.key);
my @first = |@kindly.map({ ($_, '1 2 3 4', 11, 12, 1, (1,)) }), |@kindly.map({ ($_, '', 0, 1, 0, (1,)) }), ('Array', '1 2 3 4', 1, 2, 1, (1,)), ('Array[Int]', '1 2 3 4', 3, 4, 1, (1,)),
    |(@letters X (1, 11)).map({ (.[0], 'a b c d', .[1], .[1] + 1, 1, (1,)) }),
    |(('Array', $ten, (3, 9, 10, 1)), ('Array[Int]', $ten, (3, 9)), ('Array[Int]', '1 2 3 - 5 6 7 8 9', (8,)), ('Array[Int]', '1 2 3 - 5 6 7 8', (8, 7)), ('Array[Int]', '1 2 3 - 5 6 7', (7, 6)), ('Array[Int]', '1 2 3 - 5 6', (6, 5)), ('Array[Int]', '1 2 3 - 5', (5,)),
       ('Array', '1 2 3 4 5 6 7 8 9', (9, 8)), ('Array', '1 2 3 4 5 6 7 8', (8, 7)), ('Array', '1 2 3 4 5 6 7', (7,))).map(-> ($k, $row, $at) { |$at.map({ ($k, $row, $_, $_ + 1, 1, (1,)) }) });
my @sliced = |((1, 2), (11, 12), (1,), (11,), (1, 2, 11), (11, 3)).kv.map(-> $n, $at { (@kindly[$n % 3], '1 2 3 4', 1, 2, 1, $at) }),
    |(@letters X ((1,), (11,), (1, 2), (11, 12), (1, 12))).map({ (.[0], 'a b c d', 1, 2, 1, .[1]) }),
    |(('Array', $ten, ((1, 2, 4), (1, 2, 10), (2, 3), (4, 5))), ('Array[Int]', $ten, ((1, 3),)), ('Array[Int]', '1 - 3 - 5 6 7 8 9 10', ((1, 3), (2, 4, 9))), ('Array[Int]', '1 - - - - 6 7 8 9', ((2, 4, 9), (6, 8))),
       ('Array', '1 2 - - 5 6 7 8 9 10', ((2, 3), (1, 2))), ('Array', '1 - - - 5 6 7 8 9 10', ((3, 9),)), ('Array', '1 2 3 4 - - 7 8 9 10', ((4, 5), (4, 6))), ('Array', '1 2 3 4 - - - 8 9 10', ((7, 4),))).map(-> ($k, $row, $ats) { |$ats.map({ ($k, $row, 1, 2, 1, $_) }) });
law 'one index, with any adverbs, spelt any way',                    (|cases('one', @texts, 2), |fixed('one', @texts, @first)).List, &holds;
law 'a slice of indices, some twice, some past the end',             (|cases('slice', @texts, 2), |fixed('slice', @texts, @sliced)).List, &holds;

# ---- adverbs that do not go together, and ones nobody knows ----

my %what = '[1]' => 'element access', '[7]' => 'element access', '[my int $ = 1]' => 'element access', '[*-1]' => 'element access', '[0, 1]' => 'slice', '[0, 7]' => 'slice', '[@b]' => 'slice', '[1 .. 2]' => 'slice', '[7 .. 8]' => 'slice', '[*]' => 'whatever slice', '[]' => 'zen slice';
# The spelling, the known adverbs in it and the unknown ones.
my @clashes = (':k:v', 'k v', ''), (':v:k', 'k v', ''), (':p:kv', 'kv p', ''), (':kv:p:zip:zop', 'kv p', 'zip zop'), (':k:p', 'k p', ''), (':k:foo', 'k', 'foo'), (':exists:foo', 'exists', 'foo'), (':zork:v', 'v', 'zork'), (':foo', '', 'foo'), (':bar(7)', '', 'bar');
my %refused = EVAL 'Map.new(' ~ (%what.keys.sort X @clashes).map(-> $x { "'$x[0]$x[1][0]' => \{ my \@a = 1, 2, 3; my \@b = 0, 1; my \$got = \@a$x[0]$x[1][0]; \$got.so; \$got ~~ Failure ?? \$got.exception !! Nil \}" }).join(",\n") ~ ')';
law 'adverbs that clash or are not known are refused, with their names and what they were asked of', (%what.keys.sort X @clashes).map({ (.[0], |.[1]) }).List, -> $at, $text, $known, $unknown { my Mu $said; my $e = exception-of({ $said = %refused{$at ~ $text}(); Nil }) // $said;
    # An unknown adverb alone finds no candidate, except for [], and that is all that is said of it.
    $at ne '[]' && !$known ?? $e.defined !! $e !~~ X::Adverb ?? Mismatch.new(got => $e.^name, want => 'X::Adverb') !! ('source' => same-str($e.source, '@a'), 'what' => same-str($e.what, %what{$at}), 'nogo' => alike($e.nogo.sort.List, $known.words.List), 'unexpected' => alike($e.unexpected.sort.List, $unknown.words.List)) };

done-laws;
