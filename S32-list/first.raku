# Laws behind roast/S32-list/first.t, first-k.t, first-kv.t, first-p.t, first-v.t,
# first-end.t, first-end-k.t, first-end-kv.t, first-end-p.t and first-end-v.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(250));
my @lk    = pairs-of(@lists, (-5 .. 5).list);

# Nil when there is nothing, as first gives.
sub head-or-nil($seq) { my @l = $seq.List; @l ?? @l[0] !! Nil }
sub tail-or-nil($seq) { my @l = $seq.List; @l ?? @l[*-1] !! Nil }

law 'first is the head of grep',                 @lk, -> @a, $k { @a.first(* > $k) === head-or-nil(@a.grep(* > $k)) };
law 'first :end is the tail of grep',            @lk, -> @a, $k { @a.first(* > $k, :end) === tail-or-nil(@a.grep(* > $k)) };
law 'first gives Nil when nothing passes',       @lists, -> @a {
    ('first' => @a.first(* > 99) === Nil, ':end' => @a.first(* > 99, :end) === Nil, ':k' => @a.first(* > 99, :k) === Nil,
     ':kv' => @a.first(* > 99, :kv) === Nil, ':p' => @a.first(* > 99, :p) === Nil, ':end :k' => @a.first(* > 99, :end, :k) === Nil) };
law 'first with no test is the first element',   @lists, -> @a {
    ('first' => @a.first === (@a ?? @a[0] !! Nil), 'end' => @a.first(:end) === (@a ?? @a[*-1] !! Nil),
     'True' => @a.first({ True }) === (@a ?? @a[0] !! Nil)) };
law 'first :end is first of the reversed list',  @lk, -> @a, $k { @a.first(* > $k, :end) === @a.reverse.first(* > $k) };
law 'first :v is first',                         @lk, -> @a, $k { @a.first(* > $k, :v) === @a.first(* > $k) && @a.first(* > $k, :end, :v) === @a.first(* > $k, :end) };
law 'first :k is the smallest place that passes', @lk, -> @a, $k {
    ('k' => @a.first(* > $k, :k) === head-or-nil(@a.grep(* > $k, :k)), 'min' => @a.first(* > $k, :k) === ((^@a).grep({ @a[$_] > $k }).min min Inf).&{ $_ == Inf ?? Nil !! $_ },
     'value' => (@a.first(* > $k, :k) // -1).&{ $_ < 0 || @a[$_] === @a.first(* > $k) }) };
law 'first :end :k is the largest place that passes', @lk, -> @a, $k {
    ('k' => @a.first(* > $k, :end, :k) === tail-or-nil(@a.grep(* > $k, :k)),
     'from the other end' => (@a.first(* > $k, :end, :k) // -1).&{ $_ < 0 || $_ == @a.end - @a.reverse.first(* > $k, :k) },
     'not before first' => (@a.first(* > $k, :k) // 0) <= (@a.first(* > $k, :end, :k) // 0)) };
law 'first :p is the first pair that passes',    @lk, -> @a, $k {
    ('p' => alike(@a.first(* > $k, :p), head-or-nil(@a.grep(* > $k, :p))), 'end' => alike(@a.first(* > $k, :end, :p), tail-or-nil(@a.grep(* > $k, :p))),
     'parts' => (@a.first(* > $k, :p) // (0 => 0)).&{ !@a.first(* > $k).defined || (.key === @a.first(* > $k, :k) && .value === @a.first(* > $k)) }) };
law 'first :kv is the place and the value',      @lk, -> @a, $k {
    my $kv := @a.first(* > $k, :kv); my $ekv := @a.first(* > $k, :end, :kv);
    ('kv' => ($kv === Nil ?? @a.first(* > $k) === Nil !! alike($kv.List, (@a.first(* > $k, :k), @a.first(* > $k)))),
     'end' => ($ekv === Nil ?? @a.first(* > $k) === Nil !! alike($ekv.List, (@a.first(* > $k, :end, :k), @a.first(* > $k, :end))))) };
law 'the sub and the method agree',              @lk, -> @a, $k {
    ('first' => first(* > $k, @a) === @a.first(* > $k), ':end' => first(* > $k, @a, :end) === @a.first(* > $k, :end),
     ':k' => first(* > $k, @a, :k) === @a.first(* > $k, :k), ':end :k' => first(* > $k, @a, :end, :k) === @a.first(* > $k, :end, :k),
     ':p' => alike(first(* > $k, @a, :p), @a.first(* > $k, :p)), ':kv' => alike(first(* > $k, @a, :kv), @a.first(* > $k, :kv)),
     'of a slip' => first(* > $k, |@a) === @a.first(* > $k)) };
law 'first smartmatches a value, a type, a junction', @lk, -> @a, $k {
    ('value' => @a.first($k) === (@a.grep(* == $k) ?? $k !! Nil), 'value :k' => @a.first($k, :k) === head-or-nil((^@a).grep({ @a[$_] == $k })),
     'type' => @a.first(Int) === (@a ?? @a[0] !! Nil), 'no such type' => @a.first(Str) === Nil,
     'junction' => @a.first($k | $k + 1) === head-or-nil(@a.grep({ $_ == $k || $_ == $k + 1 })),
     'range :end' => @a.first($k .. 5, :end) === tail-or-nil(@a.grep(* >= $k))) };
law 'what first finds passes, and nothing before it does', @lk, -> @a, $k {
    my $i = @a.first(* > $k, :k); $i.defined ?? (@a[$i] > $k && so @a.head($i).all <= $k) !! so @a.all <= $k };
law 'what first :end finds passes, and nothing after it does', @lk, -> @a, $k {
    my $i = @a.first(* > $k, :end, :k); $i.defined ?? (@a[$i] > $k && so @a.skip($i + 1).all <= $k) !! so @a.all <= $k };
law 'first stops at what it finds',              @lk, -> @a, $k {
    my $seen = 0; @a.first({ $seen++; $_ > $k }); equal($seen, (@a.first(* > $k, :k) // @a.end) + 1) };
law 'first :end starts from the end',            @lk, -> @a, $k {
    my $seen = 0; @a.first({ $seen++; $_ > $k }, :end); equal($seen, @a.elems - (@a.first(* > $k, :end, :k) // 0)) };
law 'first of a range and of one value',         pairs-of((-9 .. 9).list, (-9 .. 9).list), -> $a, $b {
    ('range' => ($a .. $b).first(* %% 4) === head-or-nil(($a .. $b).grep(* %% 4)), 'range :end' => ($a .. $b).first(* %% 4, :end) === tail-or-nil(($a .. $b).grep(* %% 4)),
     'one value' => $a.first(* > $b) === ($a > $b ?? $a !! Nil)) };
law 'a false adverb is no adverb',               @lk, -> @a, $k {
    @a.first(* > $k, :!k) === @a.first(* > $k) && @a.first(* > $k, :!end) === @a.first(* > $k) && @a.first(* > $k, :!p) === @a.first(* > $k) };

done-laws;
