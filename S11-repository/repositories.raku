# Laws behind roast/S11-repository/cur-candidates.t, curli-install.t and cur-current-distribution.t, with repositories in a directory of their own
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.add("laws-S11-repositories-$*PID"); $dir.mkdir;
sub json($v) { $v ~~ Associative ?? '{' ~ $v.sort.map({ "\"{.key}\": " ~ json(.value) }).join(', ') ~ '}' !! $v ~~ Positional ?? '[' ~ $v.map({ json($_) }).join(', ') ~ ']' !! "\"$v\"" }
# A distribution on the disk: one module, which tells its file and its resources, and what META6.json says of it.
sub make-dist($where, $name, $module, *%more) { my $d = $dir.add($where); $d.add('lib').mkdir;
    my %meta = perl => '6.c', :$name, provides => { $module => "lib/$module.rakumod" }, |%more; $d.add('META6.json').spurt(json(%meta));
    $d.add("lib/$module.rakumod").spurt("unit module $module; our sub tag \{ '{%more<ver> // ''} {%more<auth> // ''} {%more<api> // ''}' \}; our sub distribution \{ \$?DISTRIBUTION \}; sub resources is export \{ \%?RESOURCES \}"); %meta }
sub spec($name, *%m) { CompUnit::DependencySpecification.new(:short-name($name), |%m) }
sub query($name, %m) { spec($name, |%m.map({ .key eq 'auth' ?? (auth-matcher => .value) !! .key eq 'api' ?? (api-matcher => .value) !! (version-matcher => .value) }).Hash) }

# Six distributions of one name; what is asked of a repository, and the ones that answer to it.
my @dists = ({ ver => '1', auth => 'foo', api => '1' }, { ver => '1', auth => 'bar', api => '2' }, { ver => '2', auth => 'foo', api => '1' }, { ver => '2.1', auth => 'foo', api => '2' }, { ver => '1', auth => 'bar', api => '1' }).map(*.item).List;
for @dists.kv -> $i, $m { make-dist("d$i", 'RepX', 'RepX', |$m) }
my @queries = (Any, '1', '2').map(-> $ver { |(Any, 'foo', 'bar').map(-> $auth { |(Any, '1', '2', '3').map(-> $api { my %q; %q<ver> = $ver if $ver.defined; %q<auth> = $auth if $auth.defined; %q<api> = $api if $api.defined; $(%q) }) }) }).eager.List;
# A version asked for also takes those that begin with it: 2 takes 2.1.
sub answers($m, $q) { so $q.keys.map({ $m{$_} eq $q{$_} || $_ eq 'ver' && $m{$_}.starts-with("$q{$_}.") }).all }
sub kind($c) { "{$c.meta<ver>} {$c.meta<auth>} {$c.meta<api>}" }
sub shown($m) { "{$m<ver>} {$m<auth>} {$m<api>}" }

law 'a FileSystem repository gives its distribution exactly when all that is asked for is true of it', (^@dists X @queries).map(*.List).List, -> $i, $q { my $cur = CompUnit::Repository::FileSystem.new(prefix => $dir.add("d$i").absolute); my @c = $cur.candidates(query('RepX', $q));
    ('how many' => equal(@c.elems, answers(@dists[$i], $q) ?? 1 !! 0), 'which' => (!@c || same-str(kind(@c.head), shown(@dists[$i]))), 'another name' => $cur.candidates(query('RepY', $q)).elems == 0) };

# An Installation repository, with a list of what is in it.
my $n = 0;
sub new-inst() { CompUnit::Repository::Installation.new(prefix => $dir.add("inst{++$n}").absolute) }
sub inside($cur, @in) { my @bad = @queries.grep(-> $q { $cur.candidates(query('RepX', $q)).map({ kind($_) }).sort.List !eqv @in.grep({ answers(@dists[$_], $q) }).map({ shown(@dists[$_]) }).sort.List }); (equal($cur.installed.grep(*.defined).elems, +@in), alike(@bad.List, ())) }
sub dist($i) { $i %% 2 ?? Distribution::Path.new($dir.add("d$i")) !! Distribution::Hash.new({ perl => '6.c', name => 'RepX', provides => { RepX => 'lib/RepX.rakumod' }, |@dists[$i] }, :prefix($dir.add("d$i"))) }
law 'an Installation repository holds what was installed and not yet uninstalled', ((0, 1, 'u0', 'u1'), (2, 3, 4, 'u3', 0, 'u4'), (1, 'u1', 1), (0, 1, 2, 3, 4, 'u2', 'u0')), -> $steps { my $cur = new-inst; my @in; my $precompile = $steps.elems == 4; my ($none, $no-bad) = inside($cur, @in); my @parts = 'none' => $none, 'no candidates' => $no-bad;
    for $steps.list -> $s { if $s ~~ Int { my $ok = so $cur.install(dist($s), :$precompile); $ok ||= !$precompile; @in.push($s); @parts.push("install $s says so" => $ok) } else { my $i = $s.substr(1).Int; my $ok = so $cur.uninstall($cur.candidates(query('RepX', @dists[$i])).head); @in = @in.grep(* != $i); @parts.push("$s says so" => $ok) }
        my ($count, $bad) = inside($cur, @in); @parts.push("count after $s" => $count); @parts.push("candidates after $s" => $bad) }
    @parts.List };
law 'two distributions that differ in one thing are two, and neither is eqv the other', (0, 2, 4), -> $i { my $cur = new-inst; $cur.install(dist($i), :!precompile); $cur.install(dist(3), :!precompile); my ($a, $b) = $cur.candidates(query('RepX', @dists[$i])).head, $cur.candidates(query('RepX', @dists[3])).head; $a.defined && $b.defined && !($a eqv $b) && same-str(~$b.meta<ver>, '2.1') };
law 'the same distribution cannot be installed twice', (0, 1, 3), -> $i { my $cur = new-inst; $cur.install(dist($i), :!precompile); my $e = exception-of { $cur.install(dist($i), :!precompile) }; ('error' => $e.defined, 'message' => $e.defined && $e.message.contains('already installed'), 'one' => equal($cur.installed.grep(*.defined).elems, 1)) };

# Loading from an Installation.
sub known($name) { my $x = ::($name); my $no = $x ~~ Failure; $x.so if $no; !$no }
law 'need loads the version asked for; its names are seen once they are merged', [1], -> $ { my $cur = new-inst;
    my $f = $dir.add('flat'); $f.mkdir; $f.add('RepFoo.rakumod').spurt('class RepFoo { method m { 1 } }');
    my ($d1, $d2) = (['1', v1.2.3], ['2', v2.3.4]).map(-> ($api, $ver) { Distribution::Hash.new({ :name<RepFoo>, :$api, :$ver, :provides{ RepFoo => 'RepFoo.rakumod' } }, :prefix($f)) });
    my @parts = 'nothing loaded' => equal($cur.loaded.elems, 0), 'short-id' => same-str($cur.short-id, 'inst'), 'id' => so($cur.id), 'Installable' => $cur ~~ CompUnit::Repository::Installable, 'Locally' => $cur ~~ CompUnit::Repository::Locally;
    $cur.install($d1); $cur.install($d2); my @*MODULES;
    @parts.push: 'still nothing' => equal($cur.loaded.elems, 0); @parts.push: 'unknown' => !known('RepFoo');
    my $cu = $cur.need(spec('RepFoo', :api-matcher<1>));
    @parts.push: 'type' => $cu.WHAT === CompUnit, 'name' => same-str($cu.short-name, 'RepFoo'), 'version' => $cu.version eqv v1.2.3, 'loaded' => equal($cur.loaded.elems, 1), 'the same' => $cur.loaded[0] === $cu, 'not merged' => !known('RepFoo');
    GLOBALish.WHO.merge-symbols($cu.handle.globalish-package); @parts.push: 'merged' => known('RepFoo'); @parts.List };

# Resources and scripts.
my %with = make-dist('res', 'RepR::Old', 'RepR', auth => 'foo', resources => ['config.txt', 'libraries/foo']); my $lib-name = $*VM.platform-library-name('foo'.IO).basename;
$dir.add('res/resources/libraries').mkdir; $dir.add('res/resources/config.txt').spurt('resource'); $dir.add("res/resources/libraries/$lib-name").spurt('a library'); $dir.add('res/bin').mkdir; my $script = 'use RepR; sub MAIN($name-path) { print resources(){$name-path} }'; $dir.add('res/bin/rep-script').spurt($script);
sub printed(*@args) { my $p = run $*EXECUTABLE, |@args, :out, :err; my $o = $p.out.slurp(:close); $p.err.slurp(:close); ($p.exitcode, $o) }
law 'a distribution in files gives its modules, its resources and its scripts, from its root and from lib', ('res', 'res/lib'), -> $where { my $prefix = $dir.add($where); my $d = CompUnit::Repository::FileSystem.new(:$prefix).candidates('RepR').head; my %f = $d.meta<files>.hash; my &text = { $d.content($_).open(:bin).slurp.decode };
    ('config.txt' => so(%f<resources/config.txt>), 'library' => same-str(%f<resources/libraries/foo>.IO.basename, $lib-name), 'script' => so(%f<bin/rep-script>), 'text of config.txt' => same-str(text('resources/config.txt'), 'resource'), 'text of library' => same-str(text('resources/libraries/foo'), 'a library'), 'text of module' => text('lib/RepR.rakumod').contains('resources is export'), 'text of script' => same-str(text('bin/rep-script'), $script)) };
law '%?RESOURCES gives the paths of the resources, and nothing for others', ('res', 'res/lib'), -> $where { my ($status, $out) = printed('-I', $dir.add($where).Str, '-e', 'use RepR; say (resources(){$_} // "none").Str for <config.txt libraries/foo doesnt-exist>').list; my @l = $out.lines; my $none = printed('-I', $dir.add($where).Str, '-e', $script, 'doesnt-exist')[1];
    ('status' => equal($status, 0), 'config.txt' => @l[0].ends-with('config.txt'), 'library' => @l[1].ends-with($lib-name), 'printed' => same-str($none, '')) };
law 'a distribution in files can be installed, with its script and resources', [1], -> $ { my $repo = CompUnit::RepositoryRegistry.repository-for-spec('inst#' ~ $dir.add('my-repo').absolute); my $s = spec('RepR'); my $d = CompUnit::Repository::FileSystem.new(prefix => $dir.add('res')).candidates('RepR').head;
    my @p = 'no candidates' => equal($repo.candidates($s).elems, 0), 'does not resolve' => !$repo.resolve($s); @p.push: 'install' => so($repo.install($d)), 'candidate' => equal($repo.candidates($s).elems, 1), 'resolves' => so($repo.resolve($s)), 'script' => equal($repo.files('bin/rep-script').elems, 1);
    my ($status, $out) = printed('-I', $repo.path-spec, '-e', 'CompUnit::RepositoryRegistry.run-script("rep-script")', 'config.txt').list; @p.push: 'status' => equal($status, 0), 'path' => $out.ends-with('.txt') && $out.IO.slurp eq 'resource'; @p.List };

# $?DISTRIBUTION.
make-dist('one', 'RepOne', 'RepOne', auth => 'foo@bar.baz'); make-dist('two', 'RepTwo', 'RepTwo');
law '$?DISTRIBUTION is the distribution of the module it is in, and is not defined in a program', ('lib', '', 'inst'), -> $how { my @I;
    if $how eq 'inst' { my $repo = CompUnit::Repository::Installation.new(prefix => $dir.add('cur-inst').absolute); $repo.install(Distribution::Path.new($dir.add($_)), :!precompile) for <one two>; @I = '-I', $repo.path-spec } else { @I = <one two>.map({ |('-I', $dir.add($_).add($how).Str) }) }
    my ($status, $out) = printed(|@I, '-M', 'RepOne', '-M', 'RepTwo', '-e', 'say $?DISTRIBUTION.defined; say RepOne::distribution().meta<provides><RepOne>.defined; say RepTwo::distribution().meta<provides><RepTwo>.defined; say RepTwo::distribution().meta<provides><RepOne>.defined').list;
    ('status' => equal($status, 0), 'output' => same-str($out, "False\nTrue\nTrue\nFalse\n")) };

sub clear($d) { for $d.dir { .d ?? clear($_) !! (try { .unlink } // (.chmod(0o600), .unlink)) }; $d.rmdir }
clear($dir);
done-laws;
