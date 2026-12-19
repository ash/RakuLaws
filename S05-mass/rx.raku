# Laws behind roast/S05-mass/rx.t
#
# rx.t lists some seven hundred patterns, each with one subject. Here the patterns are
# generated, and the engine is compared with a backtracking matcher of a few lines that
# returns every way a pattern can match, in the order backtracking tries them.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# A pattern is a Hash: what it is (k), its source, and whether it can match nothing.
sub atom {
    given rnd(7) {
        when 0  { %( :k<any>, :src<.>, :!empty ) }
        when 1  { %( :k<set>, :src('<[ab]>'), :set('ab'), :!empty ) }
        when 2  { %( :k<set>, :src('<-[a]>'), :set('bc'), :!empty ) }
        default { my $c = <a b c>[rnd(3)]; %( :k<set>, :src("'$c'"), :set($c), :!empty ) }
    }
}
my @quantifiers = ('?', 0, 1, True), ('*', 0, 99, True), ('+', 1, 99, True), ('??', 0, 1, False), ('*?', 0, 99, False),
    ('+?', 1, 99, False), (' ** 2', 2, 2, True), (' ** 1..2', 1, 2, True), (' **? 1..3', 1, 3, False), (' ** 2..*', 2, 99, True);
sub pattern($depth) {
    return atom() if $depth == 0;
    given rnd(5) {
        when 0 { atom() }
        when 1 | 2 {
            my @p = (^(2 + rnd(2))).map({ pattern($depth - 1) }).eager;
            %( :k<seq>, :src(@p.map(*<src>).join(' ')), :@p, :empty(so @p.map(*<empty>).all) )
        }
        when 3 {
            my @p = (^2).map({ pattern($depth - 1) }).eager;
            %( :k<alt>, :src('[ ' ~ @p.map(*<src>).join(' || ') ~ ' ]'), :@p, :empty(so @p.map(*<empty>).any) )
        }
        default {
            my $p = pattern($depth - 1);
            $p = atom() if $p<empty>;            # no loops around an empty match
            my @q := @quantifiers[rnd(+@quantifiers)];
            %( :k<rep>, :src("[ $p<src> ]@q[0]"), :$p, :min(@q[1]), :max(@q[2]), :greedy(@q[3]), :empty(@q[1] == 0) )
        }
    }
}

# Every end a pattern can reach from $at, in the order backtracking reaches them.
sub ends($p, Str $s, Int $at) {
    given $p<k> {
        when 'any' { $at < $s.chars ?? ($at + 1,) !! () }
        when 'set' { $at < $s.chars && $p<set>.contains($s.substr($at, 1)) ?? ($at + 1,) !! () }
        when 'seq' {
            my @ends = $at,;
            for $p<p>.list -> $part { @ends = @ends.map({ |ends($part, $s, $_) }).eager }
            @ends.List
        }
        when 'alt' { $p<p>.list.map({ |ends($_, $s, $at) }).eager.List }
        when 'rep' { repeated($p, $s, $at, 0) }
    }
}
sub repeated($p, Str $s, Int $at, Int $done) {
    my @more = $done < $p<max> ?? ends($p<p>, $s, $at).map({ |repeated($p, $s, $_, $done + 1) }) !! ();
    my @stop = $done >= $p<min> ?? ($at,) !! ();
    ($p<greedy> ?? (|@more, |@stop) !! (|@stop, |@more)).List
}
# The first match there is: (from, to), or the empty list.
sub first-match($p, Str $s) {
    for 0 .. $s.chars -> $from { with ends($p, $s, $from).head { return ($from, $_) } }
    ()
}

my @patterns = (^70).map({ pattern(3) }).eager;
# Compiled together: one EVAL for each form.
my @plain = EVAL '[' ~ @patterns.map({ "rx/ $_<src> /" }).join(', ') ~ ']';
my @whole = EVAL '[' ~ @patterns.map({ "rx/ ^ [ $_<src> ] \$ /" }).join(', ') ~ ']';
my @group = EVAL '[' ~ @patterns.map({ "rx/ ( $_<src> ) /" }).join(', ') ~ ']';
my @cut   = EVAL '[' ~ @patterns.map({ "rx/ :r [ $_<src> ] /" }).join(', ') ~ ']';
my @longest = EVAL '[' ~ @patterns.map({ "rx/ ^ [ $_<src>.subst('||', '|', :g) ] \$ /" }).join(', ') ~ ']';

my @subjects = (^90).map({ (^rnd(6)).map({ <a b c>[rnd(3)] }).join }).eager;
# Cases show the source of the pattern, and its number.
my @cases = (^400).map({ my $n = rnd(+@patterns); ($n, @patterns[$n]<src>, @subjects[rnd(+@subjects)]) }).eager;
my @short = @cases.head(160);

sub span($m) { $m ?? ($m.from, $m.to) !! () }

law 'the first match is the one backtracking finds first', @cases, -> $number, $pattern, $string {
    alike(span($string.match(@plain[$number])), first-match(@patterns[$number], $string)) };
law 'an anchored pattern matches when some way of matching reaches the end', @cases, -> $number, $pattern, $string {
    alike(so($string ~~ @whole[$number]), so ends(@patterns[$number], $string, 0).first(* == $string.chars, :k).defined) };
law '| and || accept the same whole strings', @cases, -> $number, $pattern, $string {
    alike(so($string ~~ @longest[$number]), so($string ~~ @whole[$number])) };
law 'a group around a pattern captures the whole match', @cases, -> $number, $pattern, $string {
    my $m = $string.match(@group[$number]);
    !$m || ('span' => alike(span($m[0]), span($m)), 'first' => alike(span($m), first-match(@patterns[$number], $string))) };
law ':ex finds every way of matching, in the order of backtracking', @short, -> $number, $pattern, $string {
    my $p = @patterns[$number];
    my @want = (0 .. $string.chars).map(-> $from { |ends($p, $string, $from).map({ ($from, $_) }) });
    @want > 2000 || alike($string.match(@plain[$number], :ex).map(&span).List, @want.List) };
law ':ov finds the first way of matching at each position', @short, -> $number, $pattern, $string {
    my $p = @patterns[$number];
    my @want = (0 .. $string.chars).map(-> $from { my $e = ends($p, $string, $from).head; $e.defined ?? ($from, $e).item !! Empty });
    alike($string.match(@plain[$number], :ov).map(&span).List, @want.map(*.List).List) };
law 'without backtracking a match is still a way of matching', @cases, -> $number, $pattern, $string {
    my $m = $string.match(@cut[$number]);
    !$m || so ends(@patterns[$number], $string, $m.from).first(* == $m.to, :k).defined };

# Backtracking control.
my @runs = (^60).map({ 'a' x rnd(6) ~ 'b' x rnd(4) }).eager;
law 'a*: gives nothing back',               @runs, -> $s { alike(so($s ~~ / ^ a*: a /), False) };
law 'a* gives back what is needed',         @runs, -> $s { alike(so($s ~~ / ^ a* a /), $s.starts-with('a')) };
law 'a*: b needs no giving back',           @runs, -> $s { alike(so($s ~~ / ^ a*: b /), $s.contains('b')) };
law '[ ]: gives back nothing of the group', @runs, -> $s { alike(so($s ~~ / ^ [ab || a]: b $ /), $s eq 'abb') };

# Conjunction.
my %sets = 'a' => 'a', '<[ab]>' => 'ab', '<-[a]>' => 'bc', '.' => 'abc', '\w' => 'abc';
law 'p & q matches where both match the same text', pairs-of(@subjects, (1 .. 3).list), -> $s, $n {
    my $m = $s.match(/ ^ [ <[ab]> ** {$n} & <-[a]> ** {$n} ] /);
    alike(span($m), ($s.chars >= $n && !$s.substr(0, $n).comb.first(* ne 'b').defined ?? (0, $n) !! ())) };

# White space and comments mean nothing.
law 'white space and comments in a pattern match nothing', @subjects, -> $s {
    my $m = $s.match(/ a    b? # a comment with ( and '
        c?/);
    alike(span($m), span($s.match(/ab?c?/))) };

done-laws;
