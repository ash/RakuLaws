# Laws behind roast/S32-hash/push.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Lists of pairs whose keys repeat: what push is for.
my @keys = <a b c d>;
my @pushes = flat [].item, [a => 1].item, [a => 1, a => 2].item,
    (^200).map({ [ (^rnd(9)).map({ Pair.new(one-of(@keys), rnd(21) - 10) }) ].item });
my @two = pairs-of(@pushes, @pushes);

# What a hash holds after these pairs were pushed onto an empty one: under each key its
# value, or an Array of its values in the order pushed when there were several.
sub pushed(@pairs) { my %m; for @pairs { my $k = .key; my @v = @pairs.grep({ .key eq $k }).map(*.value); %m{$k} = @v == 1 ?? @v[0] !! @v }; %m }

law 'push gathers the values of a key, in order', @pushes, -> $ps { my %h; %h.push(@$ps); alike(%h, pushed($ps)) };
law 'a key pushed once holds the value, a key pushed more holds an Array', @pushes, -> $ps { my %h; %h.push(@$ps);
    so all(%h.kv.map(-> $k, $v { my $n = $ps.grep({ .key eq $k }).elems; $n == 1 ?? $v !~~ Positional !! $v ~~ Array && $v.elems == $n })) };
law 'pushing pairs one at a time is pushing them together', @pushes, -> $ps { my %a; my %b; %a.push(@$ps); %b.push($_) for @$ps; alike(%a, %b) };
law 'pushing two lists is pushing them joined',   @two, -> $ps, $qs { my %a; my %b; %a.push(@$ps); %a.push(@$qs); %b.push(|@$ps, |@$qs); alike(%a, %b) && alike(%a, pushed([|@$ps, |@$qs])) };
law 'push takes keys and values in turn, as it takes pairs', @pushes, -> $ps { my %a; my %b; %a.push(|$ps.map({ |(.key, .value) })); %b.push(@$ps); alike(%a, %b) };
law 'push onto a hash keeps what was there',      @two, -> $ps, $qs { my %start = pushed($ps); my %h = pushed($ps); %h.push(@$qs);
    so all(%start.keys.map({ my @old = %start{$_}.list; alike(%h{$_}.list[^@old].List, @old.List) })) && (%h.keys ⊇ %start.keys) };
law 'the number of values pushed is kept',        @two, -> $ps, $qs { my %h; %h.push(@$ps); %h.push(@$qs);
    equal(%h.values.map(*.elems).sum, $ps.elems + $qs.elems) && equal(+%h, (flat @$ps, @$qs).map(*.key).unique.elems) };
law 'push returns the hash',                      @pushes, -> $ps { my %h; my $r = %h.push(@$ps); my $s = %h.append(@$ps); $r === %h && $s === %h && $r.WHAT === Hash };
law 'push with nothing changes nothing',          @pushes, -> $ps { my %h = pushed($ps); %h.push(()); %h.append(()); alike(%h, pushed($ps)) };
law 'a key that is not a string is pushed under its string', pairs-of((-5 .. 5), (1 .. 3)), -> $k, $v { my %a; my %b; %a.push($k, $v); %b.push($k => $v);
    alike(%a, %( ~$k => $v )) && alike(%b, %a) };

# append flattens what push keeps whole.
law 'append of plain values is push',             @pushes, -> $ps { my %a; my %b; %a.append(@$ps); %b.push(@$ps); alike(%a, %b) };
law 'push adds a list value as one element, append adds its elements', pairs-of(@pushes, (0 .. 3)), -> $ps, $n {
    my %p = a => [1, 2]; my %a = a => [1, 2]; my @extra = (^$n).map(* + 10);
    %p.push(%( a => @extra )); %a.append(%( a => @extra ));
    ('push' => alike(%p, %( a => [1, 2, @extra] )), 'append' => alike(%a, %( a => [1, 2, |@extra] ))) };
law 'append of a hash appends value by value',    @two, -> $ps, $qs { my %h = pushed($ps); my %add = $qs.unique(:as(*.key)); my %start = pushed($ps); %h.append(%add);
    so all(%h.keys.map({ alike(%h{$_}.list.List, (flat (%start{$_}:exists ?? %start{$_}.list !! ()), (%add{$_}:exists ?? %add{$_} !! ())).List) })) };
law 'the pairs pushed are not changed',           @pushes, -> $ps { my @p = @$ps; my %h; %h.push(@p); %h.append(@p); alike(@p, [@$ps]) };

done-laws;
