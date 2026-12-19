# Laws behind the part of roast/S11-repository/cur-candidates.t and curli-install.t that needs no files: the Distribution they are built on
# Not covered: cur-current-distribution.t, and the rest of the two files above (they install modules into a store, or read them from files)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @metas = (^60).map({ my $name = one-of(<Foo Bar JSON>) ~ '::' ~ one-of(<Fast Tiny>) ~ rnd(9);
    ($name, "{rnd(5)}.{rnd(9)}", one-of(<zef:me github:you>), ~rnd(3)) }).List;
sub dist($name, $ver, $auth, $api) { Distribution::Hash.new({ :$name, :$ver, :$auth, :$api, :provides{ $name => "lib/$name.rakumod" } }, :prefix($*TMPDIR.add("no-such-directory-$*PID"))) }

law 'a Distribution::Hash gives back the metadata it was made from', @metas, -> $name, $ver, $auth, $api { my $d = dist($name, $ver, $auth, $api);
    ('role' => $d ~~ Distribution, 'name' => same-str($d.meta<name>, $name), 'ver' => same-str(~$d.meta<ver>, $ver), 'auth' => same-str($d.meta<auth>, $auth), 'api' => same-str(~$d.meta<api>, $api), 'provides' => alike($d.meta<provides>.keys.List, ($name,))) };
law 'making one touches no file', @metas.head(10).List, -> $name, $ver, $auth, $api { my $d = dist($name, $ver, $auth, $api); !$*TMPDIR.add("no-such-directory-$*PID").e };

done-laws;
