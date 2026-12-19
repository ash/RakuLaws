# Laws behind roast/S05-transliteration/trans-tr-lowercase-operator.t and trans-TR-operator.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ab = (^150).map({ (^rnd(12)).map({ <a b c d e>[rnd(5)] }).join }).eager;
my @texts = strings(:n(80));

# One for each combination of adverbs: the operator, and .trans with the same.
my @forms =
    ('plain', -> $_ is rw { tr/a..c/x..z/ }, -> $_ { TR/a..c/x..z/ }, -> $_ { .trans('a..c' => 'x..z') }), ('short', -> $_ is rw { tr/abcd/xy/ }, -> $_ { TR/abcd/xy/ }, -> $_ { .trans('abcd' => 'xy') }),
    (':d', -> $_ is rw { tr:d/abc/x/ }, -> $_ { TR:d/abc/x/ }, -> $_ { .trans('abc' => 'x', :d) }), (':c', -> $_ is rw { tr:c/ab/x/ }, -> $_ { TR:c/ab/x/ }, -> $_ { .trans('ab' => 'x', :c) }),
    (':s', -> $_ is rw { tr:s/abc/x/ }, -> $_ { TR:s/abc/x/ }, -> $_ { .trans('abc' => 'x', :s) }), (':d:c', -> $_ is rw { tr:d:c/ab// }, -> $_ { TR:d:c/ab// }, -> $_ { .trans('ab' => '', :d, :c) }),
    (':c:s', -> $_ is rw { tr:c:s/ab/x/ }, -> $_ { TR:c:s/ab/x/ }, -> $_ { .trans('ab' => 'x', :c, :s) }), (':delete', -> $_ is rw { tr:delete/abc/x/ }, -> $_ { TR:delete/abc/x/ }, -> $_ { .trans('abc' => 'x', :d) }),
    (':complement', -> $_ is rw { tr:complement/ab/x/ }, -> $_ { TR:complement/ab/x/ }, -> $_ { .trans('ab' => 'x', :c) }), (':squash', -> $_ is rw { tr:squash/abc/x/ }, -> $_ { TR:squash/abc/x/ }, -> $_ { .trans('abc' => 'x', :s) });
my @cases = (^400).map({ (rnd(+@forms), rnd(4) ?? one-of(@ab) !! one-of(@texts)) }).eager;

law 'tr/// changes $_ as .trans does',          @cases, -> $form, $s {
    my ($name, $tr, $TR, $trans) = @forms[$form].list;
    my $v = $s;
    $tr($v);
    $name => same-str($v, $trans($s)) };
law 'TR/// gives what .trans does and leaves $_ alone', @cases, -> $form, $s {
    my ($name, $tr, $TR, $trans) = @forms[$form].list;
    my $v = $s;
    my $got = $TR($v);
    (($name => same-str($got, $trans($s))), ('left alone' => same-str($v, $s))) };

# What tr/// returns.
law 'tr/// returns the string before and after', @ab, -> $s {
    my $v = $s; my $d = $v ~~ tr/abc/xyz/;
    ('before' => same-str($d.before, $s), 'after' => same-str($d.after, $v), 'Str' => same-str(~$d, $v), 'changed' => same-str($v, $s.trans('abc' => 'xyz')),
     'type' => $d ~~ StrDistance) };
law 'and as a number how many characters it changed', @ab, -> $s {
    my $v = $s; my $d = $v ~~ tr/abc/xyz/;
    ('number' => equal(+$d, $s.comb(/ <[abc]> /).elems), 'an Int' => +$d ~~ Int) };
law 'TR/// works where $_ cannot change, tr/// does not', @ab.grep(*.contains('a')).head(30).eager, -> $s {
    ('TR' => same-str(do { my sub f($_) { TR/a/b/ }; f($s) }, $s.trans('a' => 'b')), 'tr' => throws-a({ my sub f($_) { tr/a/b/ }; f($s) })) };
law 'tr[][] and tr||| are tr///',               @texts, -> $s {
    my ($a, $b, $c) = $s xx 3;
    $a ~~ tr/a..z/A..Z/; $b ~~ tr[a..z][A..Z]; $c ~~ tr|a..z|A..Z|;
    ('[ ]' => same-str($b, $a), '| |' => same-str($c, $a)) };
law 'an escape in tr/// is the character',      (^60).map({ (^rnd(8)).map({ ('a', '\\', '/', "\t", ' ', '$')[rnd(6)] }).join }).eager, -> $s {
    my ($a, $b, $c) = $s xx 3;
    $a ~~ tr/\\/x/; $b ~~ tr/\//x/; $c ~~ tr/\t/x/;
    ('\\\\' => same-str($a, $s.comb.map({ $_ eq '\\' ?? 'x' !! $_ }).join), '\/' => same-str($b, $s.comb.map({ $_ eq '/' ?? 'x' !! $_ }).join), '\t' => same-str($c, $s.comb.map({ $_ eq "\t" ?? 'x' !! $_ }).join)) };

done-laws;
