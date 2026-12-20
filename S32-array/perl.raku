# Laws behind roast/S32-array/perl.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = flat int-lists, [0, 1].item, [1, 2].item;   # the last two are Roast's
my @strs = lists-of(strings(:n(40)), :n(80));
my @mixed = lists-of((flat (-3 .. 3), 'a', 'b c', 1.5, -0.25, 2e0, True, False, Any, Int, 'x' => 1), :n(100));
my @nested = pairs-of(@ints, @mixed, :n(100));

law '.raku of an array of integers is [ ... ] of them', @ints, -> $l { my @a = @$l; same-str(@a.raku, '[' ~ @a.join(', ') ~ ']') };
law '.raku.EVAL gives back an array of integers',      @ints, -> $l { my @a = @$l; my $back = EVAL @a.raku;
    ('eqv' => alike($back, @a), 'type' => $back.WHAT === Array, 'of' => $back.of =:= Mu) };
law '.raku.EVAL gives back an array of strings',       @strs, -> $l { my @a = @$l; alike(EVAL(@a.raku), @a) };
law '.raku.EVAL gives back an array of mixed values',  @mixed, -> $l { my @a = @$l; alike(EVAL(@a.raku), @a) };
law '.raku.EVAL gives back arrays in arrays',          @nested, -> $x, $y { my @a = [@$x], 1, [[@$y], 'z'], (@$x).List; alike(EVAL(@a.raku), @a) };
law '.raku.EVAL gives back an array in a scalar',      @mixed, -> $l { my $a = [@$l]; my $back = EVAL $a.raku; alike($back, $a) };
law '.raku of a typed array names the type',           @ints, -> $l { my Int @a = @$l; same-str(@a.raku, 'Array[Int].new(' ~ @a.join(', ') ~ ')') };
law '.raku.EVAL gives back a typed array',             @ints, -> $l { my Int @a = @$l; my $back = EVAL @a.raku;
    ('eqv' => alike($back, @a), 'of' => $back.of =:= Int) };
law '.raku.EVAL gives back a typed array of strings',  @strs, -> $l { my Str @a = @$l; my $back = EVAL @a.raku; alike($back, @a) && $back.of =:= Str };
law '.raku.EVAL gives back a List',                    @mixed, -> $l { my $list = $l.List; my $back = EVAL $list.raku; alike($back, $list) && $back.WHAT === List };
law '.raku of the result is the same text again',      @mixed, -> $l { my @a = @$l; same-str(EVAL(@a.raku).raku, @a.raku) };
law 'an array that holds itself comes back holding itself', (1 .. 5).list, -> $depth { my @a; @a = 42, @a;
    my $back = EVAL @a.raku; my $at = $back; $at = $at[1] for ^$depth; $at[0] === 42 };
law 'a lazy array is written as [...]',                (1 .. 5).list, -> $from { my @a = $from .. *; same-str(@a.raku, '[...]') };

done-laws;
