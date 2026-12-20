# Laws behind roast/S02-magicals/dollar-underscore.t and dollar_bang.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

my @ints    = ints(:n(60));
my @strings = strings(:n(60));
my @lists   = int-lists(:n(80));
my @values  = flat @ints, @strings;
my @two     = (|((42, 43), ('x', 'a')), |pairs-of(@values, @values, :n(150))).List;

# ---- $_ ----
law 'given sets $_ to its argument',                  @values, -> $x { (given $x { $_ }) === $x && (do given $x { .WHAT }) === $x.WHAT };
law 'a method call without an invocant is on $_',     @strings, -> $s { given $s { str-is(.uc, $s.uc) && equal(.chars, $s.chars) && str-is(.substr(0, 1), $s.substr(0, 1)) } };
law 'for sets $_ to each element in turn',            @lists, -> $l { my @seen; @seen.push($_) for $l.list; alike(@seen, [|$l]) };
law 'in for, $_ is the element itself: changing it changes the array', @lists, -> $l { my @a = $l.list; $_++ for @a; alike(@a, [$l.map(* + 1)]) };
law 'map, grep and first set $_ for their block',     @lists, -> $l {
    alike($l.map({ $_ * 2 }).List, $l.map(* * 2).List) && alike($l.grep({ $_ > 0 }).List, $l.grep(* > 0).List) && $l.first({ $_ < 0 }) === $l.first(* < 0) };
law 'a block has its own $_: binding it inside leaves the outer one', @two, -> $x, $y {
    $_ = $x;
    { $_ := $y };                    my $bare  = $_ === $x;
    if 1 { $_ := $y };               my $if    = $_ === $x;
    if 0 { } else { $_ := $y };      my $else  = $_ === $x;
    my $n = 1; while $n-- { $_ := $y }; my $while = $_ === $x;
    ('bare block' => $bare, 'if' => $if, 'else' => $else, 'while' => $while) };
law 'but assigning to $_ in a bare block assigns to the outer one', @two, -> $x, $y { $_ = $x; { $_ = $y }; $_ === $y };
law 'given and for restore the outer $_ afterwards',  @two, -> $x, $y { $_ = $x; given $y { }; my $a = $_ === $x; for $y, $y { }; $a && $_ === $x };
law 'nested given: the inner topic inside, the outer after', @two, -> $x, $y {
    given $x { my $before = $_ === $x; my $inner = do given $y { $_ === $y }; $before && $inner && $_ === $x } };
law 'a sub has a fresh $_; a block called as a function takes its argument as $_', @two, -> $x, $y {
    $_ = $x; sub fresh() { $_.defined }; my &block = { $_ };
    ('sub' => !fresh(), 'block' => block($y) === $y, 'outer kept' => $_ === $x) };
law 'with sets $_ to a defined value and skips an undefined one', @values, -> $x {
    (do with $x { $_ }) === $x && (do with Int { 1 } else { 2 }) == 2 && (do without Str { $_ }) === Str };
law 'a pointy block with a parameter does not set $_', @two, -> $x, $y { $_ = $x; my $seen; for $y -> $v { $seen = $_ }; $seen === $x };
law 'a pointy block with an empty signature takes no topic', @values, -> $x { !(try { EVAL('for $x -> { my $z = 1 }; 1') }).defined };
law 'when compares against $_ and leaves the block',  @ints, -> $x {
    my $r = do given $x { when * < 0 { 'neg' }; when 0 { 'zero' }; default { 'pos' } }; str-is($r, $x < 0 ?? 'neg' !! $x == 0 ?? 'zero' !! 'pos') };
law '$_ is a variable like any other: it can be declared and passed', @values, -> $x { my $_ = $x; (-> $v { $v })($_) === $x && $_ === $x };

# ---- $! ----
my @messages = @strings.grep(*.chars).list;
law 'try sets $! to what was thrown',                 @messages, -> $m { try { die $m }; $! ~~ Exception && str-is($!.message, $m) };
law 'try that does not throw leaves $! undefined',    @values, -> $x { try { die 'first' }; try { $x }; !$!.defined };
law 'try returns Nil when it catches, the value when it does not', @values, -> $x { (try { die 'x'; $x }) === Nil && (try { $x }) === $x };
law 'die with an object: $! is that object, or carries it as payload', @ints, -> $x {
    my class MyErr is Exception { has $.n; method message { "n=$!n" } }
    try { die MyErr.new(n => $x) }; my $typed = $! ~~ MyErr && $!.n == $x;
    try { die $x }; $typed && $! ~~ X::AdHoc && $!.payload === $x };
law '$! belongs to the routine: a try inside a called sub does not touch the caller\'s', @messages, -> $m {
    sub quiet() { try { die 'inner' }; $!.message }
    try { die $m }; my $inner = quiet(); str-is($inner, 'inner') && str-is($!.message, $m) };
law 'CATCH sees the exception as $_',                 @messages, -> $m { my $topic;
    { die $m; CATCH { default { $topic = .message } } }; str-is($topic, $m) };
law 'a CATCH that handles the exception lets the code after its block go on', @messages, -> $m { my @trace;
    { @trace.push('in'); die $m; @trace.push('not here'); CATCH { when X::AdHoc { @trace.push('caught') } } }; @trace.push('after'); @trace.join(' ') eq 'in caught after' };

done-laws;
