use Test::More;
use Test::Lib;
use FindBin qw( $Bin );
use Path::Tiny qw( path );
use Scalar::Util qw( refaddr blessed );

use Beam::Wire;

my $SHARE_DIR = path( $Bin, '..', 'share' );

subtest 'inner container reaches an outer service' => sub {
    my $wire = Beam::Wire->new(
        file => $SHARE_DIR->child( 'outer_ref_outer.yml' ),
    );

    # no workaround: no qualified "outer/…" name, no manual injection
    my $target = $wire->get( 'inner/metric-target' );
    isa_ok $target, 'BeamWireTest::Target', 'service built through the outer reference';
    isa_ok $target->when, 'BeamWireTest::Clock', 'the outer service was injected';

    my $again = $wire->get( 'inner/metric-target' );
    is refaddr $target, refaddr $again, 'the inner container caches the outer service';
};

subtest 'set() returns the container so calls chain' => sub {
    my $wire = Beam::Wire->new(
        file => $SHARE_DIR->child( 'outer_ref_outer.yml' ),
    );

    my $inner = $wire->get( 'inner' );
    is refaddr( $inner->set( something => 'x' ) ), refaddr $inner,
        'set() returns the container it was called on';

    # the one-liner from issue #96
    my $target = $inner->set( outer => $wire )->get( 'metric-target' );
    isa_ok $target, 'BeamWireTest::Target', 'chained set()->get() builds the service';
};

subtest 'a local name wins over the outer one' => sub {
    my $wire = Beam::Wire->new(
        file => $SHARE_DIR->child( 'outer_ref_shadow.yml' ),
    );

    my $target = $wire->get( 'inner/metric-target' );
    isa_ok $target->when, 'BeamWireTest::LocalClock',
        'the service defined in the inner container is used, not the outer one';
};

subtest 'no parent link leaks to unrelated services' => sub {
    my $wire = Beam::Wire->new(
        file => $SHARE_DIR->child( 'file.yml' ),
    );
    is $wire->parent, undef, 'a top-level container has no parent';
    my $foo = $wire->get( 'foo' );
    ok blessed( $foo ) && $foo->isa( 'My::RefTest' ),
        'the service is an ordinary object';
    ok !( blessed( $foo ) && $foo->isa( 'Beam::Wire' ) ),
        'a plain object service is not given a parent';
};

done_testing;
