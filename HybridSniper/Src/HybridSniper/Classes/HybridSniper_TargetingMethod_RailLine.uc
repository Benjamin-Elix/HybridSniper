// Rail Lance-siktet: linja vises og går mye lenger enn soldatens synsvidde
class HybridSniper_TargetingMethod_RailLine extends X2TargetingMethod_Line config(HybridSniper);

var config float RAIL_LINE_TILES;

function Init(AvailableAction InAction, int NewTargetIndex)
{
	super.Init(InAction, NewTargetIndex);
	if (LineActor != none && RAIL_LINE_TILES > 0)
		LineActor.InitLineMesh(RAIL_LINE_TILES);
}

function Update(float DeltaTime)
{
	local vector Dir;
	super.Update(DeltaTime);
	if (!bGoodTarget || RAIL_LINE_TILES <= 0)
		return;
	Dir = NewTargetLocation - FiringLocation;
	if (VSize(Dir) < 1.0)
		return;
	AimingLocation = FiringLocation + Normal(Dir) * (RAIL_LINE_TILES * class'XComWorldData'.const.WORLD_StepSize);
	AimingLocation = ClampTargetLocation(FiringLocation, AimingLocation, WorldData.Volume);
}
